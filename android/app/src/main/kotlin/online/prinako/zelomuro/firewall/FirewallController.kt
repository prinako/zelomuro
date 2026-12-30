package online.prinako.zelomuro.firewall

import android.content.Context
import android.os.Handler
import android.os.Looper
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * Process-wide singleton coordinating [ZelomuroVpnService], [PolicyEngine],
 * [FlowRingBuffer], and status callbacks to Flutter via [FirewallFlutterApi].
 */
object FirewallController {
    val policyEngine = PolicyEngine()
    val flowBuffer = FlowRingBuffer(capacity = 500)
    val trackerMatcher = TrackerRuleMatcher(maxAlerts = 200)
    val gapTracker = MonitoringGapTracker(capacity = 100)

    private val mainHandler = Handler(Looper.getMainLooper())
    private val callbackScope = CoroutineScope(Dispatchers.Main)

    @Volatile
    private var state: VpnTunnelState = VpnTunnelState.STOPPED

    @Volatile
    private var activeSinceMs: Long? = null

    @Volatile
    private var activeNetwork: NetworkTransport = NetworkTransport.NONE

    @Volatile
    private var statusMessage: String? = null

    @Volatile
    private var flutterApi: FirewallFlutterApi? = null

    @Volatile
    private var uidResolver: UidResolver? = null

    fun ensureResolver(context: Context): UidResolver {
        return uidResolver ?: synchronized(this) {
            uidResolver ?: UidResolver(context.applicationContext).also { uidResolver = it }
        }
    }

    fun attachFlutterApi(api: FirewallFlutterApi?) {
        flutterApi = api
        if (api != null) {
            emitStatus()
        }
    }

    fun updateState(
        newState: VpnTunnelState,
        message: String? = null,
        resetStartTime: Boolean = false,
    ) {
        state = newState
        statusMessage = message
        if (newState == VpnTunnelState.ACTIVE && activeSinceMs == null) {
            activeSinceMs = System.currentTimeMillis()
            gapTracker.closeOpenGap(activeSinceMs!!)
        } else if (resetStartTime || newState != VpnTunnelState.ACTIVE) {
            if (activeSinceMs != null &&
                (newState == VpnTunnelState.STOPPED || newState == VpnTunnelState.REVOKED)
            ) {
                gapTracker.startGap(
                    System.currentTimeMillis(),
                    if (newState == VpnTunnelState.REVOKED) "vpn_revoked" else "vpn_stopped",
                )
            }
            activeSinceMs = null
        }
        emitStatus()
    }

    fun updateNetwork(transport: NetworkTransport) {
        if (activeNetwork != transport) {
            activeNetwork = transport
            emitStatus()
        }
    }

    fun getStatusSnapshot(): FirewallStatusSnapshot {
        return FirewallStatusSnapshot(
            state = state,
            activeSinceMs = activeSinceMs,
            activeNetwork = activeNetwork,
            bytesIn = policyEngine.bytesIn,
            bytesOut = policyEngine.bytesOut,
            blockedCount = policyEngine.blockedCount,
            allowedCount = policyEngine.allowedCount,
            loggingEnabled = flowBuffer.isEnabled,
            statusMessage = statusMessage,
        )
    }

    fun emitStatus() {
        val api = flutterApi ?: return
        val snapshot = getStatusSnapshot()
        mainHandler.post {
            callbackScope.launch {
                try {
                    api.onStatusChanged(snapshot)
                } catch (_: Throwable) {
                    // Flutter engine may be detaching.
                }
            }
        }
    }

    fun currentState(): VpnTunnelState = state
}
