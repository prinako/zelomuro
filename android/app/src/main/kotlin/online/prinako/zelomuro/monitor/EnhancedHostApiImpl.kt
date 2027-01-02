// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.monitor

import android.app.Activity
import android.content.Intent
import android.net.Uri
import java.io.File
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import online.prinako.zelomuro.access.AccessMethod
import online.prinako.zelomuro.firewall.FirewallController
import online.prinako.zelomuro.firewall.VpnMode
import online.prinako.zelomuro.nativebridge.ZelomuroNative
import org.json.JSONArray
import org.json.JSONObject

/**
 * Pigeon host implementation bridging Flutter's Enhanced Mode screens to
 * [MonitorController], [AppProfileInspector], [AppBackupManager], [FirewallController],
 * and the Rust analytics/export engine ([ZelomuroNative]).
 */
class EnhancedHostApiImpl(
    private val activity: Activity,
) : EnhancedHostApi {

    private var pendingExportContinuation: Continuation<EnhancedActionResult>? = null
    private var pendingExportTempFile: File? = null

    init {
        MonitorController.initialize(activity)
    }

    override fun getEnhancedStatus(): EnhancedStatus {
        val wireless = MonitorController.getWirelessManager()
        val network = MonitorController.getNetworkManager()
        val shizuku = MonitorController.getShizukuShell()
        return EnhancedStatus(
            enhancedSupported = MonitorController.isEnhancedModeSupported(),
            activeMethod = MonitorController.activeMethod.id,
            monitoringState = MonitorController.monitoringState,
            executionIdentity = MonitorController.executionIdentity(),
            vpnMode = FirewallController.vpnMode.name,
            dnsLoggingEnabled = FirewallController.dnsLogBuffer.enabled,
            rustLoaded = ZelomuroNative.isLoaded,
            shizukuAlive = shizuku?.isBinderAlive() ?: false,
            shizukuGranted = shizuku?.hasPermission() ?: false,
            pairingStatus = wireless?.pairingStatus ?: "idle",
            networkAdbPort = (network?.savedPort ?: 5555).toLong(),
            allowPreinstalledUninstall = MonitorController.allowPreinstalledUninstall,
            autoRefreezeEnabled = MonitorController.autoRefreezeEnabled,
            expertModeEnabled = MonitorController.expertModeEnabled,
            showSummaryInNotification = MonitorController.showSummaryInNotification,
            attentionAlertsEnabled = MonitorController.attentionAlertsEnabled,
            sessionStartMs = MonitorController.sessionStartMs,
            lastPairingPort = wireless?.lastPairingPort?.toLong(),
            lastConnectPort = wireless?.lastConnectPort?.toLong(),
        )
    }

    override fun setAccessMethod(method: String) {
        MonitorController.activeMethod = AccessMethod.fromId(method)
    }

    override fun startWirelessPairing(): EnhancedActionResult {
        val wireless = MonitorController.getWirelessManager()
            ?: return EnhancedActionResult(false, "Wireless ADB manager unavailable")
        wireless.startDiscovery()
        return EnhancedActionResult(true, "Discovering wireless debugging service")
    }

    override fun submitPairingCode(code: String): EnhancedActionResult {
        val wireless = MonitorController.getWirelessManager()
            ?: return EnhancedActionResult(false, "Wireless ADB manager unavailable")
        val ok = wireless.submitPairingCode(code)
        return EnhancedActionResult(
            ok = ok,
            message = if (ok) "Pairing code accepted" else "Enter a 6-digit pairing code",
        )
    }

    override fun setNetworkAdbPort(port: Long) {
        val safePort = port.toInt().coerceIn(1, 65535)
        MonitorController.getNetworkManager()?.savedPort = safePort
    }

    override fun requestShizukuPermission() {
        MonitorController.getShizukuShell()?.requestPermission()
    }

    override suspend fun startMonitoring(): EnhancedActionResult = withContext(Dispatchers.IO) {
        val res = MonitorController.startMonitoring(activity)
        if (res.ok) {
            val svcIntent = Intent(activity, MonitorNotificationService::class.java)
            runCatching {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    activity.startForegroundService(svcIntent)
                } else {
                    activity.startService(svcIntent)
                }
            }
        }
        EnhancedActionResult(res.ok, res.output.ifBlank { if (res.ok) "Monitoring started" else "Failed" })
    }

    override suspend fun stopMonitoring(): EnhancedActionResult = withContext(Dispatchers.IO) {
        val res = MonitorController.stopMonitoring(activity)
        runCatching { activity.stopService(Intent(activity, MonitorNotificationService::class.java)) }
        EnhancedActionResult(res.ok, res.output)
    }

    override fun getProbeDiagnostics(): String {
        val svc = MonitorController.getProbeClient()?.service
        if (svc != null) {
            return runCatching { svc.diagnostics() }.getOrElse { "{}" }
        }
        return JSONObject()
            .put("rustLoaded", ZelomuroNative.isLoaded)
            .put("state", MonitorController.monitoringState)
            .put("method", MonitorController.activeMethod.id)
            .put("identity", MonitorController.executionIdentity())
            .put("probeConnected", false)
            .toString()
    }

    override fun getOverviewReportJson(rangeId: Long): String =
        MonitorController.overviewReportJson(rangeId.toInt())

    override fun getWhitelistPackages(): List<String> =
        MonitorController.whitelistPackages.toList().sorted()

    override fun setPackageWhitelisted(packageName: String, excluded: Boolean) {
        if (excluded) {
            MonitorController.whitelistPackages.add(packageName)
        } else {
            MonitorController.whitelistPackages.remove(packageName)
        }
    }

    override fun setNotificationOptions(showSummary: Boolean, attentionAlerts: Boolean) {
        MonitorController.showSummaryInNotification = showSummary
        MonitorController.attentionAlertsEnabled = attentionAlerts
    }

    override fun getDnsLogsJson(): String {
        val arr = JSONArray()
        for (entry in FirewallController.dnsLogBuffer.snapshot()) {
            arr.put(
                JSONObject()
                    .put("timestampMs", entry.timestampMs)
                    .put("uid", entry.uid)
                    .put("packageName", entry.packageName)
                    .put("domain", entry.domain)
                    .put("qtype", entry.qtype)
                    .put("rcode", entry.rcode)
                    .put("answers", JSONArray(entry.answers)),
            )
        }
        return arr.toString()
    }

    override fun clearDnsLogs() {
        FirewallController.dnsLogBuffer.clear()
    }

    override fun setVpnMode(mode: String, dnsLoggingEnabled: Boolean) {
        FirewallController.vpnMode = runCatching { VpnMode.valueOf(mode) }.getOrDefault(VpnMode.FULL_FIREWALL)
        FirewallController.dnsLogBuffer.enabled = dnsLoggingEnabled
    }

    override fun getCapabilitiesOverviewJson(): String {
        val svc = MonitorController.getProbeClient()?.service
        if (svc != null) {
            return runCatching {
                svc.capabilities(
                    "READ_CLIPBOARD,RUN_ANY_IN_BACKGROUND,SCHEDULE_EXACT_ALARM," +
                        "SYSTEM_ALERT_WINDOW,REQUEST_INSTALL_PACKAGES,MANAGE_EXTERNAL_STORAGE," +
                        "GET_USAGE_STATS,WRITE_SETTINGS,USE_FULL_SCREEN_INTENT",
                )
            }.getOrElse { "{}" }
        }
        return "{}"
    }

    override suspend fun toggleAppAccess(
        packageName: String,
        uid: Long,
        action: String,
        permission: String,
        expert: Boolean,
    ): EnhancedActionResult = withContext(Dispatchers.IO) {
        val svc = MonitorController.getProbeClient()?.service
            ?: return@withContext EnhancedActionResult(false, "Shell probe is not connected")
        val raw = runCatching {
            svc.appAccess(packageName, uid.toInt(), action, permission, expert)
        }.getOrElse {
            return@withContext EnhancedActionResult(false, it.message ?: "Probe call failed")
        }
        val ok = runCatching { JSONObject(raw).optBoolean("ok", false) }.getOrDefault(false)
        EnhancedActionResult(ok, if (ok) "Applied" else "Denied by system", raw)
    }

    override fun getOwnedChangesJson(): String {
        val svc = MonitorController.getProbeClient()?.service ?: return "[]"
        return runCatching { svc.ownedChanges() }.getOrElse { "[]" }
    }

    override suspend fun undoAppChanges(packageName: String): EnhancedActionResult =
        withContext(Dispatchers.IO) {
            val svc = MonitorController.getProbeClient()?.service
                ?: return@withContext EnhancedActionResult(false, "Shell probe is not connected")
            val arr = runCatching { JSONArray(svc.ownedChanges()) }.getOrDefault(JSONArray())
            var reverted = 0
            var failed = 0
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optString("pkg") != packageName) continue
                val uid = obj.optInt("uid", -1)
                val target = obj.optString("target", "")
                val reverse = when (obj.optString("action")) {
                    "revoke" -> "grant"
                    "op_ignore" -> "op_default"
                    "net_block" -> "net_allow"
                    else -> continue
                }
                val raw = runCatching { svc.appAccess(packageName, uid, reverse, target, false) }.getOrNull()
                if (raw != null && runCatching { JSONObject(raw).optBoolean("ok", false) }.getOrDefault(false)) {
                    reverted++
                } else {
                    failed++
                }
            }
            EnhancedActionResult(failed == 0, "Reverted $reverted change(s), $failed failed")
        }

    override fun getOwnedNetworkRules(): List<String> {
        val svc = MonitorController.getProbeClient()?.service ?: return emptyList()
        val raw = runCatching { svc.ownedNetworkRules() }.getOrElse { "[]" }
        val arr = runCatching { JSONArray(raw) }.getOrDefault(JSONArray())
        return (0 until arr.length()).mapNotNull { arr.optString(it).takeIf { s -> s.isNotEmpty() } }
    }

    override fun getAppProfileJson(packageName: String): String =
        AppProfileInspector.inspect(activity, packageName)

    override suspend fun managePackage(
        action: String,
        packageName: String,
        keepData: Boolean,
        resetUpdates: Boolean,
    ): EnhancedActionResult = withContext(Dispatchers.IO) {
        val svc = MonitorController.getProbeClient()?.service
            ?: return@withContext EnhancedActionResult(false, "Shell probe is not connected")
        val raw = runCatching {
            svc.managePackage(action, packageName, 0L, keepData, resetUpdates)
        }.getOrElse {
            return@withContext EnhancedActionResult(false, it.message ?: "Probe call failed")
        }
        val ok = runCatching { JSONObject(raw).optBoolean("ok", false) }.getOrDefault(false)
        if (ok && action == "disable") MonitorController.frozenPackages.add(packageName)
        if (ok && action == "enable") MonitorController.frozenPackages.remove(packageName)
        EnhancedActionResult(ok, if (ok) "Action '$action' applied" else "Action refused", raw)
    }

    override fun setAppManagementOptions(
        allowPreinstalledUninstall: Boolean,
        autoRefreeze: Boolean,
        expertMode: Boolean,
    ) {
        MonitorController.allowPreinstalledUninstall = allowPreinstalledUninstall
        MonitorController.autoRefreezeEnabled = autoRefreeze
        MonitorController.expertModeEnabled = expertMode
    }

    override fun listAppBackups(): List<String> = AppBackupManager.listBackups(activity)

    override suspend fun backupApp(packageName: String): EnhancedActionResult =
        withContext(Dispatchers.IO) {
            val ok = AppBackupManager.backupPackage(activity, packageName)
            EnhancedActionResult(ok, if (ok) "Backup saved & verified" else "Backup failed")
        }

    override fun deleteAppBackup(packageName: String): Boolean =
        AppBackupManager.deleteBackup(activity, packageName)

    override suspend fun exportLogsZip(fromMs: Long, toMs: Long, filterUid: Long): EnhancedActionResult {
        val tmp = File(activity.cacheDir, "zelomuro_export_${System.currentTimeMillis()}.zip")
        val count = withContext(Dispatchers.IO) {
            MonitorController.exportZip(tmp.absolutePath, fromMs, toMs, filterUid.toInt())
        }
        if (count < 0 || !tmp.exists()) {
            tmp.delete()
            return EnhancedActionResult(false, "Export engine unavailable or no active store")
        }

        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/zip"
            putExtra(Intent.EXTRA_TITLE, "zelomuro_activity_export.zip")
        }
        return suspendCoroutine { continuation ->
            pendingExportContinuation?.resume(EnhancedActionResult(false, "Cancelled"))
            pendingExportTempFile?.delete()
            pendingExportContinuation = continuation
            pendingExportTempFile = tmp
            try {
                @Suppress("DEPRECATION")
                activity.startActivityForResult(intent, REQUEST_CODE_EXPORT_ZIP)
            } catch (_: Throwable) {
                tmp.delete()
                pendingExportContinuation = null
                pendingExportTempFile = null
                continuation.resume(EnhancedActionResult(false, "Document picker unavailable"))
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE_EXPORT_ZIP) return false
        val continuation = pendingExportContinuation ?: return true
        val tmp = pendingExportTempFile
        pendingExportContinuation = null
        pendingExportTempFile = null

        val uri: Uri? = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null || tmp == null || !tmp.exists()) {
            tmp?.delete()
            continuation.resume(EnhancedActionResult(false, "Export cancelled"))
            return true
        }
        val ok = runCatching {
            activity.contentResolver.openOutputStream(uri)?.use { out ->
                tmp.inputStream().use { inp -> inp.copyTo(out) }
            } != null
        }.getOrDefault(false)
        tmp.delete()
        continuation.resume(EnhancedActionResult(ok, if (ok) "Exported ZIP archive" else "Write failed"))
        return true
    }

    fun dispose() {
        pendingExportTempFile?.delete()
        pendingExportTempFile = null
        pendingExportContinuation?.resume(EnhancedActionResult(false, "Disposed"))
        pendingExportContinuation = null
    }

    companion object {
        const val REQUEST_CODE_EXPORT_ZIP = 4004
    }
}
