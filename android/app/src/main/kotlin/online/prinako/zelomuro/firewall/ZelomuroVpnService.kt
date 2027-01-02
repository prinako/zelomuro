package online.prinako.zelomuro.firewall

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import android.system.StructPollfd
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicBoolean
import online.prinako.zelomuro.MainActivity

/**
 * Local-only Android [VpnService] implementing Zelomuro's encrypted-persisted
 * firewall.
 *
 * - Hydrates policies from the shared encrypted vault in [onCreate] so restarts,
 *   process deaths, and Always-On VPN boots preserve user rules before any
 *   packet is filtered.
 * - Never substitutes a third-party DNS service.
 * - Never mirrors traffic or forwards to a developer VPN.
 * - Excludes only Zelomuro itself; all other apps are filtered inside the tunnel.
 * - Uses `Os.poll` with timeout so idle TUN operation does not busy-spin and
 *   shutdown completes promptly.
 * - Never reports [VpnTunnelState.ACTIVE] unless the TUN interface is established.
 */
class ZelomuroVpnService : VpnService() {

    private var vpnInterface: ParcelFileDescriptor? = null
    private var tunOutput: FileOutputStream? = null
    private val tunWriteLock = Any()

    private var udpForwarder: UdpForwarder? = null
    private var tcpForwarder: TcpForwarder? = null
    private var tunThread: Thread? = null
    private var tickerThread: Thread? = null

    private val running = AtomicBoolean(false)
    private val starting = AtomicBoolean(false)
    private lateinit var connectivityManager: ConnectivityManager
    private lateinit var uidResolver: UidResolver
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var packageReceiver: BroadcastReceiver? = null

    override fun onCreate() {
        super.onCreate()
        connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        uidResolver = FirewallController.ensureResolver(this)
        FirewallController.hydrateFromVault(this)
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return when (intent?.action) {
            ACTION_STOP -> {
                stopTunnel(VpnTunnelState.STOPPED, message = null)
                stopSelf()
                START_NOT_STICKY
            }
            ACTION_START, null -> {
                startForegroundCompat(buildNotification())
                if (!running.get() && starting.compareAndSet(false, true)) {
                    try {
                        startTunnel()
                    } finally {
                        starting.set(false)
                    }
                }
                START_NOT_STICKY
            }
            else -> START_NOT_STICKY
        }
    }

    override fun onRevoke() {
        stopTunnel(VpnTunnelState.REVOKED, message = "vpn_revoked")
        stopSelf()
        super.onRevoke()
    }

    override fun onDestroy() {
        if (running.get()) {
            stopTunnel(VpnTunnelState.STOPPED, message = null)
        }
        super.onDestroy()
    }

    private fun startTunnel() {
        FirewallController.updateState(VpnTunnelState.STARTING)
        FirewallController.policyEngine.resetCounters()
        FirewallController.updateNetwork(readCurrentTransport())

        val mode = FirewallController.vpnMode
        val builder = Builder()
            .setSession("Zelomuro")
            .setMtu(TUN_MTU)
            .addAddress(TUN_IPV4, 30)

        val dnsServers = readSystemDnsServers()
        if (mode == VpnMode.DNS_ONLY) {
            // Route only a private virtual DNS sink IP so non-DNS traffic stays direct.
            builder.addDnsServer(DNS_ONLY_SINK_IPV4)
            builder.addRoute(DNS_ONLY_SINK_IPV4, 32)
            for (bypassPkg in FirewallController.dnsLogBuffer.bypassPackages) {
                try {
                    builder.addDisallowedApplication(bypassPkg)
                } catch (_: Throwable) {
                }
            }
        } else {
            builder
                .addRoute("0.0.0.0", 0)
                .addAddress(TUN_IPV6, 128)
                .addRoute("::", 0)
        }

        try {
            builder.addDisallowedApplication(packageName)
        } catch (_: Throwable) {
            FirewallController.updateState(
                VpnTunnelState.ERROR,
                message = "disallowed_self_failed",
                resetStartTime = true,
            )
            stopForegroundCompat()
            stopSelf()
            return
        }

        // Preserve system DNS servers from the active network; never substitute 3rd-party DNS.
        val activeNetwork = connectivityManager.activeNetwork
        if (activeNetwork != null) {
            try {
                builder.setUnderlyingNetworks(arrayOf(activeNetwork))
            } catch (_: Throwable) {
            }
        }
        if (mode == VpnMode.FULL_FIREWALL) {
            for (dns in dnsServers) {
                try {
                    builder.addDnsServer(dns)
                } catch (_: IllegalArgumentException) {
                }
            }
        }

        val established = try {
            builder.establish()
        } catch (_: Throwable) {
            null
        }

        if (established == null) {
            FirewallController.updateState(
                VpnTunnelState.ERROR,
                message = "establish_failed",
                resetStartTime = true,
            )
            stopForegroundCompat()
            stopSelf()
            return
        }

        vpnInterface = established
        tunOutput = FileOutputStream(established.fileDescriptor)
        running.set(true)

        val writeToTun: (ByteArray) -> Unit = { packet ->
            val out = tunOutput
            if (running.get() && out != null) {
                synchronized(tunWriteLock) {
                    try {
                        out.write(packet)
                    } catch (_: Throwable) {
                        // TUN closed during teardown.
                    }
                }
            }
        }

        udpForwarder = UdpForwarder(this, FirewallController.policyEngine, writeToTun)
        tcpForwarder = TcpForwarder(this, FirewallController.policyEngine, writeToTun)

        registerNetworkCallback()
        registerPackageReceiver()

        tunThread = Thread({ runTunLoop(established) }, "zelomuro-tun-loop").apply {
            isDaemon = true
            start()
        }
        tickerThread = Thread(::runStatusTicker, "zelomuro-status-tick").apply {
            isDaemon = true
            start()
        }

        FirewallController.updateState(VpnTunnelState.ACTIVE)
    }

    private fun runTunLoop(pfd: ParcelFileDescriptor) {
        val input = FileInputStream(pfd.fileDescriptor)
        val buffer = ByteArray(MAX_PACKET_SIZE)
        val pollFd = StructPollfd().apply {
            fd = pfd.fileDescriptor
            events = OsConstants.POLLIN.toShort()
        }
        val pollFds = arrayOf(pollFd)

        try {
            while (running.get()) {
                pollFd.revents = 0
                val ready = try {
                    Os.poll(pollFds, TUN_POLL_TIMEOUT_MS)
                } catch (e: ErrnoException) {
                    if (e.errno == OsConstants.EINTR) continue
                    break
                } catch (_: Throwable) {
                    break
                }
                if (!running.get()) break
                if (ready == 0) continue

                val revents = pollFd.revents.toInt()
                if ((revents and (OsConstants.POLLERR or OsConstants.POLLHUP or OsConstants.POLLNVAL)) != 0) {
                    break
                }
                if ((revents and OsConstants.POLLIN) == 0) continue

                val read = try {
                    input.read(buffer)
                } catch (_: Throwable) {
                    break
                }
                if (read < 0) break
                if (read == 0) continue

                val packet = PacketParser.parse(buffer, read) ?: continue
                handleOutboundPacket(packet, buffer)
            }
        } finally {
            try {
                input.close()
            } catch (_: Throwable) {
            }
            if (running.get()) {
                stopTunnel(VpnTunnelState.STOPPED, message = "tun_closed")
                stopSelf()
            }
        }
    }

    private fun handleOutboundPacket(packet: PacketParser.ParsedPacket, raw: ByteArray) {
        val attribution = uidResolver.resolve(packet)
        val isUnidentified = attribution.kind == PolicyEngine.AttributionKind.UNKNOWN ||
            attribution.kind == PolicyEngine.AttributionKind.UNSUPPORTED_API
        val decision = FirewallController.policyEngine.evaluate(
            attributionKind = attribution.kind,
            packageName = attribution.packageName,
            uid = attribution.uid,
            firstInstallTime = attribution.firstInstallTime,
            sharedPackages = attribution.sharedPackages,
        )

        val observableDomain = if (
            packet.protocol == PacketParser.PROTO_UDP &&
            packet.dstPort == DNS_PORT &&
            packet.payloadLength > 0
        ) {
            val dnsSlice = raw.copyOfRange(packet.payloadOffset, packet.payloadOffset + packet.payloadLength)
            online.prinako.zelomuro.nativebridge.ZelomuroNative.safeDnsQuestionName(dnsSlice)
                ?: DnsNameParser.extractQueryDomain(raw, packet.payloadOffset, packet.payloadLength)
        } else {
            null
        }

        if (observableDomain != null && FirewallController.dnsLogBuffer.enabled) {
            FirewallController.dnsLogBuffer.record(
                DnsObservation(
                    timestampMs = System.currentTimeMillis(),
                    uid = attribution.uid ?: -1,
                    packageName = attribution.packageName,
                    domain = observableDomain,
                    qtype = 1,
                    rcode = 0,
                    answers = emptyList(),
                ),
            )
        }

        val isBlocked = decision.action == PolicyEngine.DecisionAction.BLOCK
        if (isBlocked) {
            FirewallController.policyEngine.recordBlocked(
                bytesBlocked = packet.totalLength.toLong(),
                unidentified = isUnidentified,
            )
            if (packet.protocol == PacketParser.PROTO_TCP && !packet.isRst) {
                writeTunDirect(PacketParser.buildTcpRst(packet))
            }
            recordFlow(packet, attribution, observableDomain, decision)
            return
        }

        // Check offline tracker list on unencrypted UDP/53 DNS queries.
        if (observableDomain != null) {
            val matchedRule = FirewallController.trackerMatcher.matchDomain(observableDomain)
            if (matchedRule != null) {
                val trackerDecision = PolicyEngine.Decision(
                    action = PolicyEngine.DecisionAction.BLOCK,
                    reason = "tracker_rule_block",
                )
                FirewallController.policyEngine.recordBlocked(
                    bytesBlocked = packet.totalLength.toLong(),
                    unidentified = isUnidentified,
                )
                FirewallController.trackerMatcher.recordBlockedAlert(
                    timestampMs = System.currentTimeMillis(),
                    rawDomain = observableDomain,
                    rule = matchedRule,
                    attribution = attribution.kind,
                    packageName = attribution.packageName,
                    appLabel = attribution.appLabel,
                    sharedPackages = attribution.sharedPackages,
                )
                val dnsSlice = raw.copyOfRange(packet.payloadOffset, packet.payloadOffset + packet.payloadLength)
                val refused = online.prinako.zelomuro.nativebridge.ZelomuroNative.safeBuildDnsRefused(dnsSlice)
                    ?: DnsNameParser.buildDnsRefusedResponse(
                        raw,
                        packet.payloadOffset,
                        packet.payloadLength,
                    )
                if (refused != null) {
                    val replyPacket = PacketParser.buildUdpPacket(
                        srcAddress = packet.dstAddress,
                        dstAddress = packet.srcAddress,
                        srcPort = packet.dstPort,
                        dstPort = packet.srcPort,
                        payload = refused,
                    )
                    writeTunDirect(replyPacket)
                }
                recordFlow(packet, attribution, observableDomain, trackerDecision)
                return
            }
        }

        FirewallController.policyEngine.recordAllowed(
            bytesOut = packet.totalLength.toLong(),
            unidentified = isUnidentified,
        )
        when (packet.protocol) {
            PacketParser.PROTO_UDP -> {
                udpForwarder?.forward(packet, raw)
                recordFlow(packet, attribution, observableDomain, decision)
            }
            PacketParser.PROTO_TCP -> {
                val isNewOrControl = packet.isSyn || packet.isFin || packet.isRst ||
                    tcpForwarder?.hasSession(packet) != true
                tcpForwarder?.handlePacket(packet, raw)
                if (isNewOrControl) {
                    recordFlow(packet, attribution, observableDomain, decision)
                }
            }
        }
    }

    private fun recordFlow(
        packet: PacketParser.ParsedPacket,
        attribution: UidResolver.Attribution,
        domain: String?,
        decision: PolicyEngine.Decision,
    ) {
        if (!FirewallController.flowBuffer.isEnabled) return
        FirewallController.flowBuffer.record(
            FlowRingBuffer.FlowEntry(
                timestampMs = System.currentTimeMillis(),
                attribution = attribution.kind,
                packageName = attribution.packageName,
                appLabel = attribution.appLabel,
                sharedPackages = attribution.sharedPackages,
                destinationIp = packet.dstAddress.hostAddress ?: "",
                destinationPort = packet.dstPort,
                protocol = packet.protocolName,
                domain = domain,
                bytesOut = packet.totalLength.toLong(),
                bytesIn = 0L,
                action = decision.action,
                reason = decision.reason,
            ),
        )
    }

    private fun writeTunDirect(bytes: ByteArray) {
        val out = tunOutput ?: return
        synchronized(tunWriteLock) {
            try {
                out.write(bytes)
            } catch (_: Throwable) {
            }
        }
    }

    private fun runStatusTicker() {
        while (running.get()) {
            try {
                Thread.sleep(1_500L)
                if (running.get()) {
                    FirewallController.emitStatusIfChanged()
                }
            } catch (_: InterruptedException) {
                break
            }
        }
    }

    private fun stopTunnel(endState: VpnTunnelState, message: String?) {
        if (!running.getAndSet(false) && vpnInterface == null) {
            FirewallController.updateState(endState, message = message, resetStartTime = true)
            stopForegroundCompat()
            return
        }
        FirewallController.updateState(VpnTunnelState.STOPPING)

        unregisterNetworkCallback()
        unregisterPackageReceiver()

        tickerThread?.interrupt()
        tickerThread = null

        udpForwarder?.close()
        udpForwarder = null

        tcpForwarder?.close()
        tcpForwarder = null

        try {
            tunOutput?.close()
        } catch (_: Throwable) {
        }
        tunOutput = null

        try {
            vpnInterface?.close()
        } catch (_: Throwable) {
        }
        vpnInterface = null

        tunThread?.join(500)
        tunThread = null

        FirewallController.updateNetwork(NetworkTransport.NONE)
        FirewallController.updateState(endState, message = message, resetStartTime = true)
        stopForegroundCompat()
    }

    private fun readSystemDnsServers(): List<String> {
        val activeNetwork = connectivityManager.activeNetwork ?: return emptyList()
        val props = connectivityManager.getLinkProperties(activeNetwork) ?: return emptyList()
        return props.dnsServers.mapNotNull { it.hostAddress }.filter { it.isNotBlank() }
    }

    private fun readCurrentTransport(): NetworkTransport {
        val network = connectivityManager.activeNetwork ?: return NetworkTransport.NONE
        val caps = connectivityManager.getNetworkCapabilities(network) ?: return NetworkTransport.NONE
        return when {
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> NetworkTransport.WIFI
            caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> NetworkTransport.CELLULAR
            else -> NetworkTransport.OTHER
        }
    }

    private fun registerNetworkCallback() {
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                try {
                    setUnderlyingNetworks(arrayOf(network))
                } catch (_: Throwable) {
                }
                FirewallController.updateNetwork(readCurrentTransport())
            }

            override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) {
                val transport = when {
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> NetworkTransport.WIFI
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> NetworkTransport.CELLULAR
                    else -> NetworkTransport.OTHER
                }
                FirewallController.updateNetwork(transport)
            }

            override fun onLost(network: Network) {
                val current = connectivityManager.activeNetwork
                try {
                    setUnderlyingNetworks(if (current != null) arrayOf(current) else null)
                } catch (_: Throwable) {
                }
                FirewallController.updateNetwork(readCurrentTransport())
            }
        }
        networkCallback = cb
        try {
            connectivityManager.registerDefaultNetworkCallback(cb)
        } catch (_: Throwable) {
        }
    }

    private fun unregisterNetworkCallback() {
        val cb = networkCallback ?: return
        networkCallback = null
        try {
            connectivityManager.unregisterNetworkCallback(cb)
        } catch (_: Throwable) {
        }
    }

    private fun registerPackageReceiver() {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val pkg = intent?.data?.schemeSpecificPart ?: return
                val replacing = intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)
                uidResolver.invalidatePackage(pkg)

                when (intent.action) {
                    Intent.ACTION_PACKAGE_REMOVED -> {
                        // Preserve rules during legitimate app updates (EXTRA_REPLACING == true).
                        if (!replacing && FirewallController.policyEngine.onPackageUninstalled(pkg)) {
                            FirewallController.persistToVault(this@ZelomuroVpnService)
                        }
                    }
                    Intent.ACTION_PACKAGE_REPLACED, Intent.ACTION_PACKAGE_ADDED -> {
                        if (intent.action == Intent.ACTION_PACKAGE_ADDED && replacing) {
                            return
                        }
                        val meta = uidResolver.lookupPackageMeta(pkg)
                        val removed = FirewallController.policyEngine.onPackageUpdated(
                            packageName = pkg,
                            uid = meta?.uid,
                            firstInstallTime = meta?.firstInstallTime,
                        )
                        if (removed) {
                            FirewallController.persistToVault(this@ZelomuroVpnService)
                        }
                    }
                }
            }
        }
        packageReceiver = receiver
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_REMOVED)
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REPLACED)
            addDataScheme("package")
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(receiver, filter)
        }
    }

    private fun unregisterPackageReceiver() {
        val receiver = packageReceiver ?: return
        packageReceiver = null
        try {
            unregisterReceiver(receiver)
        } catch (_: Throwable) {
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Local firewall status",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Shows when Zelomuro's local VPN firewall is active and provides a stop button."
                setShowBadge(false)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        val stopIntent = Intent(this, ZelomuroVpnService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentTitle("Zelomuro local firewall")
            .setContentText("Filtering traffic on this device")
            .setVisibility(Notification.VISIBILITY_SECRET)
            .setOngoing(true)
            .setContentIntent(openPending)
            .addAction(
                Notification.Action.Builder(
                    null,
                    "Stop",
                    stopPending,
                ).build(),
            )
            .build()
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun stopForegroundCompat() {
        stopForeground(STOP_FOREGROUND_REMOVE)
    }

    companion object {
        const val ACTION_START = "online.prinako.zelomuro.firewall.START"
        const val ACTION_STOP = "online.prinako.zelomuro.firewall.STOP"

        private const val CHANNEL_ID = "zelomuro_vpn"
        private const val NOTIFICATION_ID = 2001
        private const val TUN_MTU = 1500
        private const val MAX_PACKET_SIZE = 32_767
        private const val TUN_POLL_TIMEOUT_MS = 300
        private const val DNS_PORT = 53
        private const val TUN_IPV4 = "10.215.173.1"
        private const val DNS_ONLY_SINK_IPV4 = "10.215.173.2"
        private const val TUN_IPV6 = "fd00:1:fd00:1:fd00:1:fd00:1"
    }
}
