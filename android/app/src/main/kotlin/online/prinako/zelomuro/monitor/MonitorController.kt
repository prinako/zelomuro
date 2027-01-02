// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.monitor

import android.content.Context
import android.os.Build
import java.io.File
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.Executors
import online.prinako.zelomuro.access.AccessMethod
import online.prinako.zelomuro.access.CommandResult
import online.prinako.zelomuro.access.NetworkAdbManager
import online.prinako.zelomuro.access.RootShell
import online.prinako.zelomuro.access.ShellRunner
import online.prinako.zelomuro.access.ShizukuShell
import online.prinako.zelomuro.access.WirelessAdbManager
import online.prinako.zelomuro.nativebridge.ZelomuroNative
import online.prinako.zelomuro.probe.ProbeClient
import online.prinako.zelomuro.probe.ProbeLaunch
import online.prinako.zelomuro.probe.ProbeProtocol
import online.prinako.zelomuro.storage.VaultStore
import org.json.JSONObject

/**
 * Process-wide orchestrator for Jiumi-style Enhanced Mode:
 * - Connects to the selected [AccessMethod] (`WIRELESS`, `NETWORK`, `SHIZUKU`, `ROOT`)
 * - Launches/monitors the UID-2000 shell probe via [ProbeClient]
 * - Hydrates, queries, exports, and wipes the AES-256-GCM encrypted Rust analytics DB
 * - Tracks monitoring whitelist exclusions and auto-refreeze packages
 */
object MonitorController {
    const val MONITOR_DB_FILENAME = "zelomuro_monitor.db.enc"

    private val executor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "zelomuro-monitor").apply { isDaemon = true }
    }

    @Volatile
    var activeMethod: AccessMethod = AccessMethod.WIRELESS

    @Volatile
    var monitoringState: String = "stopped" // stopped | starting | running | interrupted

    @Volatile
    var sessionStartMs: Long? = null

    @Volatile
    var sessionToken: String? = null

    @Volatile
    var allowPreinstalledUninstall: Boolean = false

    @Volatile
    var autoRefreezeEnabled: Boolean = false

    @Volatile
    var expertModeEnabled: Boolean = false

    @Volatile
    var showSummaryInNotification: Boolean = false

    @Volatile
    var attentionAlertsEnabled: Boolean = true

    val whitelistPackages = CopyOnWriteArraySet<String>()
    val frozenPackages = CopyOnWriteArraySet<String>()

    @Volatile
    private var probeClient: ProbeClient? = null

    @Volatile
    private var wirelessAdb: WirelessAdbManager? = null

    @Volatile
    private var networkAdb: NetworkAdbManager? = null

    @Volatile
    private var shizukuShell: ShizukuShell? = null

    @Volatile
    private var rootShell: RootShell? = null

    @Volatile
    private var initialized = false

    fun initialize(context: Context) {
        if (initialized) return
        synchronized(this) {
            if (initialized) return
            val appCtx = context.applicationContext
            wirelessAdb = WirelessAdbManager(appCtx)
            networkAdb = NetworkAdbManager(appCtx)
            shizukuShell = ShizukuShell(appCtx)
            rootShell = RootShell(appCtx)
            probeClient = ProbeClient(appCtx) { sessionToken }.also { it.register() }

            loadRulesIntoRust(appCtx)
            openEncryptedAnalytics(appCtx)
            initialized = true
        }
    }

    fun getRunner(method: AccessMethod = activeMethod): ShellRunner? = when (method) {
        AccessMethod.WIRELESS -> wirelessAdb
        AccessMethod.NETWORK -> networkAdb
        AccessMethod.SHIZUKU -> shizukuShell
        AccessMethod.ROOT -> rootShell
    }

    fun getWirelessManager(): WirelessAdbManager? = wirelessAdb
    fun getNetworkManager(): NetworkAdbManager? = networkAdb
    fun getShizukuShell(): ShizukuShell? = shizukuShell
    fun getProbeClient(): ProbeClient? = probeClient

    fun isEnhancedModeSupported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R

    fun executionIdentity(): String {
        val method = activeMethod
        return if (method == AccessMethod.ROOT) "root" else "shell"
    }

    fun startMonitoring(context: Context): CommandResult {
        initialize(context)
        if (!isEnhancedModeSupported()) {
            return CommandResult(false, -1, "Enhanced monitoring requires Android 11+ (API 30+)", "none")
        }
        val runner = getRunner(activeMethod)
            ?: return CommandResult(false, -1, "Connection backend unavailable", "none")

        monitoringState = "starting"
        val token = ProbeProtocol.generateSessionToken()
        sessionToken = token
        val pkgInfo = runCatching { context.packageManager.getPackageInfo(context.packageName, 0) }.getOrNull()
        val config = JSONObject()
            .put("ownerUid", context.applicationInfo.uid)
            .put("token", token)
            .put("updatedAt", pkgInfo?.lastUpdateTime ?: -1L)
            .put("exclusions", whitelistPackages.toList())
            .toString()

        val cmd = ProbeLaunch.startCommand(
            apkPath = context.applicationInfo.sourceDir,
            packageName = context.packageName,
            configJson = config,
            stopWhenDeveloperOff = activeMethod == AccessMethod.WIRELESS || activeMethod == AccessMethod.NETWORK,
        )
        val res = runner.executeAsShell(cmd, preparePkg = context.packageName, timeoutMs = 20_000L)
        if (res.ok) {
            monitoringState = "running"
            sessionStartMs = System.currentTimeMillis()
        } else {
            monitoringState = "interrupted"
        }
        return res
    }

    fun stopMonitoring(context: Context): CommandResult {
        initialize(context)
        val svc = probeClient?.service
        if (svc != null) {
            runCatching { svc.shutdown() }
        } else {
            val runner = getRunner(activeMethod)
            runner?.executeAsShell(ProbeLaunch.stopCommand(context.packageName), timeoutMs = 10_000L)
        }
        monitoringState = "stopped"
        sessionStartMs = null
        saveEncryptedAnalytics(context)
        return CommandResult(true, 0, "stopped", executionIdentity())
    }

    fun loadRulesIntoRust(context: Context) {
        if (!ZelomuroNative.isLoaded) return
        runCatching {
            val acc = context.assets.open("rules/access_categories.json").bufferedReader().use { it.readText() }
            val att = context.assets.open("rules/attention.json").bufferedReader().use { it.readText() }
            ZelomuroNative.analyticsLoadRules(acc, att)
        }
    }

    private fun monitorDbFile(context: Context): File =
        File(context.filesDir, "zelomuro_vault/$MONITOR_DB_FILENAME")

    private fun openEncryptedAnalytics(context: Context) {
        if (!ZelomuroNative.isLoaded) return
        val key = VaultStore.get(context).exportDekCopy() ?: return
        try {
            ZelomuroNative.analyticsOpenEncrypted(monitorDbFile(context).absolutePath, key)
        } finally {
            key.fill(0)
        }
    }

    fun saveEncryptedAnalytics(context: Context) {
        if (!ZelomuroNative.isLoaded) return
        val key = VaultStore.get(context).exportDekCopy() ?: return
        try {
            ZelomuroNative.analyticsSaveEncrypted(monitorDbFile(context).absolutePath, key)
        } finally {
            key.fill(0)
        }
    }

    fun overviewReportJson(rangeId: Int): String {
        if (!ZelomuroNative.isLoaded) return emptyOverviewJson(rangeId)
        return ZelomuroNative.analyticsOverviewJson(rangeId, System.currentTimeMillis())
            ?: emptyOverviewJson(rangeId)
    }

    fun exportZip(outputPath: String, fromMs: Long, toMs: Long, filterUid: Int): Int {
        if (!ZelomuroNative.isLoaded) return -1
        return ZelomuroNative.analyticsExportZip(outputPath, fromMs, toMs, filterUid)
    }

    fun wipeAll(context: Context) {
        whitelistPackages.clear()
        frozenPackages.clear()
        sessionToken = null
        sessionStartMs = null
        monitoringState = "stopped"
        if (ZelomuroNative.isLoaded) {
            ZelomuroNative.analyticsWipe(monitorDbFile(context).absolutePath)
        } else {
            val f = monitorDbFile(context)
            if (f.exists()) f.delete()
        }
    }

    fun runAsync(block: () -> Unit) {
        executor.execute(block)
    }

    private fun emptyOverviewJson(rangeId: Int): String = JSONObject()
        .put("range", rangeId)
        .put("from_ms", System.currentTimeMillis() - 3_600_000L)
        .put("to_ms", System.currentTimeMillis())
        .put("total_accesses", 0)
        .put("background_accesses", 0)
        .put("average_per_bucket", 0.0)
        .put("peak_bucket", 0)
        .put("trends", org.json.JSONArray())
        .put("heatmap", org.json.JSONArray())
        .put("top_apps", org.json.JSONArray())
        .put("by_group", org.json.JSONArray())
        .put("attention", org.json.JSONArray())
        .toString()
}
