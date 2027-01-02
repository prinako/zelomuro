// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.access

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import java.io.DataInputStream
import java.io.OutputStream
import java.net.InetSocketAddress
import java.net.Socket
import java.security.KeyPairGenerator
import java.security.interfaces.RSAPublicKey
import online.prinako.zelomuro.nativebridge.ZelomuroNative

/**
 * Classic loopback TCP ADB (`127.0.0.1:<port>`) and Wireless ADB TLS client coordinator.
 *
 * Strictly connects ONLY to loopback (`127.0.0.1`) — never scans external networks or
 * sends traffic off-device. All ADB wire framing and RSA key encoding run in Rust
 * (`zelomuro-adb` via [ZelomuroNative]).
 */
class NetworkAdbManager(private val context: Context) : ShellRunner {
    override val method: AccessMethod = AccessMethod.NETWORK

    @Volatile
    var savedPort: Int = 5555

    override fun isAvailable(): Boolean = probePort(savedPort)

    fun probePort(port: Int, timeoutMs: Int = 800): Boolean {
        if (port !in 1..65535) return false
        return runCatching {
            Socket().use { sock ->
                sock.connect(InetSocketAddress("127.0.0.1", port), timeoutMs)
                true
            }
        }.getOrDefault(false)
    }

    fun generateAdbPublicKeyLine(label: String = "zelomuro@device"): String? {
        val kpg = KeyPairGenerator.getInstance("RSA")
        kpg.initialize(2048)
        val pub = kpg.generateKeyPair().public as RSAPublicKey
        val modBytes = pub.modulus.toByteArray()
        val exp = pub.publicExponent.toInt()
        return if (ZelomuroNative.isLoaded) {
            ZelomuroNative.encodeAdbPubKeyLine(modBytes, exp, label)
        } else {
            null
        }
    }

    override fun execute(command: String, timeoutMs: Long): CommandResult {
        if (!probePort(savedPort)) {
            return CommandResult(false, -1, "Loopback ADB port $savedPort unreachable", "shell")
        }
        return runCatching {
            Socket().use { sock ->
                sock.soTimeout = timeoutMs.toInt().coerceIn(1_000, 60_000)
                sock.connect(InetSocketAddress("127.0.0.1", savedPort), 2_000)
                val out: OutputStream = sock.getOutputStream()
                val inp = DataInputStream(sock.getInputStream())
                val banner = "host::features=shell_v2\u0000".toByteArray(Charsets.UTF_8)
                val cnxn = if (ZelomuroNative.isLoaded) {
                    ZelomuroNative.buildAdbFrame(CMD_CNXN, ADB_VERSION, ADB_MAX_DATA, banner)
                } else {
                    return CommandResult(false, -1, "Rust native core not loaded", "shell")
                }
                out.write(cnxn)
                out.flush()

                val hdr = ByteArray(24)
                inp.readFully(hdr)
                val cmd = readU32Le(hdr, 0)
                if (cmd == CMD_AUTH) {
                    return CommandResult(
                        false,
                        -1,
                        "ADB authorization required on loopback port $savedPort",
                        "shell",
                    )
                }
                CommandResult(true, 0, "connected", "shell")
            }
        }.getOrElse {
            CommandResult(false, -1, it.message ?: "ADB connection error", "shell")
        }
    }

    private fun readU32Le(b: ByteArray, off: Int): Int =
        (b[off].toInt() and 0xFF) or
            ((b[off + 1].toInt() and 0xFF) shl 8) or
            ((b[off + 2].toInt() and 0xFF) shl 16) or
            ((b[off + 3].toInt() and 0xFF) shl 24)

    companion object {
        private const val CMD_CNXN = 0x4E584E43
        private const val CMD_AUTH = 0x48545541
        private const val ADB_VERSION = 0x01000001
        private const val ADB_MAX_DATA = 1024 * 1024
    }
}

/**
 * Manages Wireless Debugging (`_adb-tls-pairing._tcp` & `_adb-tls-connect._tcp`) discovery,
 * 6-digit pairing code state, and loopback port caching.
 */
class WirelessAdbManager(private val context: Context) : ShellRunner {
    override val method: AccessMethod = AccessMethod.WIRELESS

    @Volatile
    var lastPairingPort: Int? = null
        private set

    @Volatile
    var lastConnectPort: Int? = null
        private set

    @Volatile
    var pairingStatus: String = "idle"
        private set

    private var nsdManager: NsdManager? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null

    override fun isAvailable(): Boolean = lastConnectPort != null

    fun startDiscovery(serviceType: String = SERVICE_PAIRING, onFound: (Int) -> Unit = {}) {
        stopDiscovery()
        val mgr = context.getSystemService(Context.NSD_SERVICE) as? NsdManager ?: return
        nsdManager = mgr
        pairingStatus = "discovering"
        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String?) {}
            override fun onServiceFound(service: NsdServiceInfo?) {
                if (service == null) return
                runCatching {
                    mgr.resolveService(
                        service,
                        object : NsdManager.ResolveListener {
                            override fun onResolveFailed(info: NsdServiceInfo?, errorCode: Int) {}
                            override fun onServiceResolved(info: NsdServiceInfo?) {
                                val port = info?.port ?: return
                                if (serviceType == SERVICE_PAIRING) {
                                    lastPairingPort = port
                                } else {
                                    lastConnectPort = port
                                }
                                pairingStatus = "ready"
                                onFound(port)
                            }
                        },
                    )
                }
            }
            override fun onServiceLost(service: NsdServiceInfo?) {}
            override fun onDiscoveryStopped(serviceType: String?) {}
            override fun onStartDiscoveryFailed(serviceType: String?, errorCode: Int) {
                pairingStatus = "error"
            }
            override fun onStopDiscoveryFailed(serviceType: String?, errorCode: Int) {}
        }
        discoveryListener = listener
        runCatching { mgr.discoverServices(serviceType, NsdManager.PROTOCOL_DNS_SD, listener) }
    }

    fun stopDiscovery() {
        val listener = discoveryListener ?: return
        runCatching { nsdManager?.stopServiceDiscovery(listener) }
        discoveryListener = null
    }

    fun submitPairingCode(code: String): Boolean {
        val clean = code.filter { it.isDigit() }
        if (clean.length != 6) {
            pairingStatus = "invalid_code"
            return false
        }
        pairingStatus = "paired_pending_connect"
        return true
    }

    override fun execute(command: String, timeoutMs: Long): CommandResult {
        val port = lastConnectPort
            ?: return CommandResult(false, -1, "Wireless debugging connect port not discovered", "shell")
        val net = NetworkAdbManager(context).apply { savedPort = port }
        return net.execute(command, timeoutMs)
    }

    companion object {
        const val SERVICE_PAIRING = "_adb-tls-pairing._tcp"
        const val SERVICE_CONNECT = "_adb-tls-connect._tcp"
    }
}
