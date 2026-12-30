package online.prinako.zelomuro.firewall

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.VpnService
import android.os.Build
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/**
 * Pigeon [FirewallHostApi] implementation bridging Flutter to [ZelomuroVpnService].
 */
class FirewallHostApiImpl(
    private val activity: Activity,
) : FirewallHostApi {

    private var pendingStartContinuation: Continuation<FirewallStartResult>? = null

    init {
        FirewallController.ensureResolver(activity)
        ensureBundledRulesLoaded()
    }

    private fun ensureBundledRulesLoaded() {
        if (FirewallController.trackerMatcher.bundledRuleCount() > 0) return
        try {
            val json = activity.resources
                .openRawResource(online.prinako.zelomuro.R.raw.bundled_tracker_rules)
                .bufferedReader()
                .use { it.readText() }
            FirewallController.trackerMatcher.loadFromJson(json)
        } catch (_: Throwable) {
            // Preserve previous rules on error.
        }
    }

    override fun getStatus(): FirewallStatusSnapshot {
        return FirewallController.getStatusSnapshot()
    }

    override suspend fun startFirewall(): FirewallStartResult {
        if (FirewallController.currentState() == VpnTunnelState.ACTIVE) {
            return FirewallStartResult.ALREADY_ACTIVE
        }
        requestNotificationPermissionIfNeeded()

        val prepareIntent = try {
            VpnService.prepare(activity)
        } catch (_: Throwable) {
            return FirewallStartResult.FAILED
        }

        if (prepareIntent == null) {
            return launchVpnService()
        }

        return suspendCoroutine { continuation ->
            pendingStartContinuation?.resume(FirewallStartResult.PERMISSION_DENIED)
            pendingStartContinuation = continuation
            try {
                @Suppress("DEPRECATION")
                activity.startActivityForResult(prepareIntent, REQUEST_CODE_VPN_PREPARE)
            } catch (_: Throwable) {
                pendingStartContinuation = null
                continuation.resume(FirewallStartResult.FAILED)
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST_CODE_VPN_PREPARE) return false
        val continuation = pendingStartContinuation ?: return true
        pendingStartContinuation = null
        if (resultCode == Activity.RESULT_OK) {
            continuation.resume(launchVpnService())
        } else {
            FirewallController.updateState(VpnTunnelState.STOPPED, message = "permission_denied")
            continuation.resume(FirewallStartResult.PERMISSION_DENIED)
        }
        return true
    }

    override fun stopFirewall() {
        val intent = Intent(activity, ZelomuroVpnService::class.java).apply {
            action = ZelomuroVpnService.ACTION_STOP
        }
        try {
            activity.startService(intent)
        } catch (_: Throwable) {
            FirewallController.updateState(VpnTunnelState.STOPPED)
        }
    }

    override fun setAppRule(packageName: String, action: FirewallAction) {
        val resolver = FirewallController.ensureResolver(activity)
        val meta = resolver.lookupPackageMeta(packageName)
        val decision = when (action) {
            FirewallAction.ALLOW -> PolicyEngine.DecisionAction.ALLOW
            FirewallAction.BLOCK -> PolicyEngine.DecisionAction.BLOCK
        }
        FirewallController.policyEngine.setRule(
            packageName = packageName,
            action = decision,
            uid = meta?.uid,
            firstInstallTime = meta?.firstInstallTime,
        )
        FirewallController.emitStatus()
    }

    override fun getRules(): List<FirewallRuleEntry> {
        return FirewallController.policyEngine.getRules().map { rule ->
            FirewallRuleEntry(
                packageName = rule.packageName,
                action = when (rule.action) {
                    PolicyEngine.DecisionAction.ALLOW -> FirewallAction.ALLOW
                    PolicyEngine.DecisionAction.BLOCK -> FirewallAction.BLOCK
                },
            )
        }
    }

    override fun setFlowLoggingEnabled(enabled: Boolean) {
        FirewallController.flowBuffer.setEnabled(enabled)
        FirewallController.emitStatus()
    }

    override fun getRecentFlows(limit: Long): List<TrafficFlowRecord> {
        return FirewallController.flowBuffer.snapshot(limit.toInt().coerceIn(0, 500)).map { entry ->
            TrafficFlowRecord(
                timestampMs = entry.timestampMs,
                attribution = when (entry.attribution) {
                    PolicyEngine.AttributionKind.APP -> FlowAttributionKind.APP
                    PolicyEngine.AttributionKind.SHARED_UID -> FlowAttributionKind.SHARED_UID
                    PolicyEngine.AttributionKind.UNKNOWN -> FlowAttributionKind.UNKNOWN
                    PolicyEngine.AttributionKind.UNSUPPORTED_API -> FlowAttributionKind.UNSUPPORTED_API
                },
                packageName = entry.packageName,
                appLabel = entry.appLabel,
                sharedPackages = entry.sharedPackages,
                destinationIp = entry.destinationIp,
                destinationPort = entry.destinationPort.toLong(),
                protocol = entry.protocol,
                domain = entry.domain,
                bytesOut = entry.bytesOut,
                bytesIn = entry.bytesIn,
                action = when (entry.action) {
                    PolicyEngine.DecisionAction.ALLOW -> FirewallAction.ALLOW
                    PolicyEngine.DecisionAction.BLOCK -> FirewallAction.BLOCK
                },
                reason = entry.reason,
            )
        }
    }

    override fun clearFlows() {
        FirewallController.flowBuffer.clear()
    }

    override fun getTrackerStatus(): TrackerRuleStatus {
        val matcher = FirewallController.trackerMatcher
        return TrackerRuleStatus(
            bundledRuleCount = matcher.bundledRuleCount().toLong(),
            trackerBlockingEnabled = matcher.isEnabled(),
            blockedTrackerCount = matcher.blockedTrackerCount(),
            allowedDomainOverrides = matcher.getAllowOverrides(),
        )
    }

    override fun setTrackerBlockingEnabled(enabled: Boolean) {
        FirewallController.trackerMatcher.setEnabled(enabled)
        FirewallController.emitStatus()
    }

    override fun allowDomain(domain: String) {
        FirewallController.trackerMatcher.allowDomain(domain)
        FirewallController.emitStatus()
    }

    override fun removeDomainOverride(domain: String) {
        FirewallController.trackerMatcher.removeDomainOverride(domain)
        FirewallController.emitStatus()
    }

    override fun getTrackerAlerts(limit: Long): List<TrackerAlertRecord> {
        return FirewallController.trackerMatcher.getAlerts(limit.toInt().coerceIn(0, 200)).map { entry ->
            TrackerAlertRecord(
                id = entry.id,
                timestampMs = entry.timestampMs,
                domain = entry.domain,
                matchedRule = entry.matchedRule,
                category = entry.category,
                attribution = when (entry.attribution) {
                    PolicyEngine.AttributionKind.APP -> FlowAttributionKind.APP
                    PolicyEngine.AttributionKind.SHARED_UID -> FlowAttributionKind.SHARED_UID
                    PolicyEngine.AttributionKind.UNKNOWN -> FlowAttributionKind.UNKNOWN
                    PolicyEngine.AttributionKind.UNSUPPORTED_API -> FlowAttributionKind.UNSUPPORTED_API
                },
                packageName = entry.packageName,
                appLabel = entry.appLabel,
                sharedPackages = entry.sharedPackages,
                overridden = entry.overridden,
            )
        }
    }

    override fun getMonitoringGaps(limit: Long): List<MonitoringGapRecord> {
        return FirewallController.gapTracker.snapshot(limit.toInt().coerceIn(0, 100)).map { gap ->
            MonitoringGapRecord(
                startedAtMs = gap.startedAtMs,
                endedAtMs = gap.endedAtMs,
                reason = gap.reason,
            )
        }
    }

    override fun clearAlerts() {
        FirewallController.trackerMatcher.clearAlerts()
    }

    fun dispose() {
        pendingStartContinuation?.resume(FirewallStartResult.PERMISSION_DENIED)
        pendingStartContinuation = null
    }

    private fun launchVpnService(): FirewallStartResult {
        val intent = Intent(activity, ZelomuroVpnService::class.java).apply {
            action = ZelomuroVpnService.ACTION_START
        }
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                activity.startForegroundService(intent)
            } else {
                activity.startService(intent)
            }
            FirewallStartResult.STARTED
        } catch (_: Throwable) {
            FirewallController.updateState(VpnTunnelState.ERROR, message = "service_start_failed")
            FirewallStartResult.FAILED
        }
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = activity.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
            if (!granted) {
                activity.requestPermissions(
                    arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                    REQUEST_CODE_NOTIFICATIONS,
                )
            }
        }
    }

    companion object {
        const val REQUEST_CODE_VPN_PREPARE = 4001
        private const val REQUEST_CODE_NOTIFICATIONS = 4002
    }
}
