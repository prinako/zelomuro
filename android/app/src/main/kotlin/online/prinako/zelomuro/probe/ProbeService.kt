// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.probe

import android.os.Binder
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.os.Process
import android.os.SystemClock
import java.io.File
import java.util.concurrent.TimeUnit
import online.prinako.zelomuro.nativebridge.ZelomuroNative
import org.json.JSONArray
import org.json.JSONObject

/**
 * Shell-identity (`uid 2000`) Binder implementation executed inside `app_process`.
 *
 * Enforces `enforceOwner()` on every call except [protocolVersion]. Heavy parsing of
 * `/proc/net`, `dumpsys appops`, `dumpsys media_projection`, and `am_proc_start` delegates
 * to Rust (`zelomuro-probe-engine` via [ZelomuroNative]).
 */
class ProbeService(
    private val ownerUid: Int,
    private val ownPackage: String,
    private val dataDir: File,
    private val onShutdown: () -> Unit,
) : IProbeService.Stub() {

    private val startElapsedMs = SystemClock.elapsedRealtime()

    @Volatile
    private var configJson: String = "{}"

    @Volatile
    private var attachedToken: IBinder? = null

    private fun enforceOwner() {
        if (Binder.getCallingUid() != ownerUid) {
            throw SecurityException("Caller UID ${Binder.getCallingUid()} is not owning app UID $ownerUid")
        }
    }

    override fun protocolVersion(): Int = ProbeProtocol.VERSION

    override fun attach(token: IBinder?) {
        enforceOwner()
        attachedToken = token
    }

    override fun configure(config: String?) {
        enforceOwner()
        if (!config.isNullOrBlank()) {
            configJson = config
        }
    }

    override fun readEvents(epoch: Long, afterSeq: Long, max: Int): String {
        enforceOwner()
        val limit = max.coerceIn(1, 500)
        val events = JSONArray()
        val files = dataDir.listFiles { f -> f.name.startsWith("events-") && f.name.endsWith(".jsonl") }
            ?.sortedBy { it.name } ?: emptyList()
        var lastSeq = afterSeq
        var firstSeq = 0L
        var more = false

        for (file in files) {
            if (events.length() >= limit) {
                more = true
                break
            }
            runCatching {
                file.bufferedReader().useLines { lines ->
                    for (line in lines) {
                        if (line.isBlank()) continue
                        val obj = runCatching { JSONObject(line) }.getOrNull() ?: continue
                        val seq = obj.optLong("seq", -1L)
                        if (seq <= afterSeq) continue
                        if (firstSeq == 0L) firstSeq = seq
                        if (events.length() >= limit) {
                            more = true
                            break
                        }
                        events.put(obj)
                        if (seq > lastSeq) lastSeq = seq
                    }
                }
            }
        }
        return JSONObject()
            .put("epoch", epoch)
            .put("events", events)
            .put("first", firstSeq)
            .put("last", lastSeq)
            .put("more", more)
            .toString()
    }

    override fun readDiscreteHistory(fromTime: Long, offset: Int, max: Int): String {
        enforceOwner()
        val dump = execShell("dumpsys appops --include-discrete 0", 15_000L).output
        val parsedJson = if (ZelomuroNative.isLoaded) {
            ZelomuroNative.parseAppOpsDiscreteJson(dump) ?: "[]"
        } else {
            "[]"
        }
        val all = runCatching { JSONArray(parsedJson) }.getOrDefault(JSONArray())
        val filtered = JSONArray()
        for (i in 0 until all.length()) {
            val item = all.optJSONObject(i) ?: continue
            if (item.optLong("t", 0L) >= fromTime) {
                filtered.put(item)
            }
        }
        val page = JSONArray()
        val end = (offset + max.coerceIn(1, 200)).coerceAtMost(filtered.length())
        for (i in offset.coerceAtLeast(0) until end) {
            page.put(filtered.getJSONObject(i))
        }
        return JSONObject()
            .put("events", page)
            .put("next", end)
            .put("more", end < filtered.length())
            .toString()
    }

    override fun readHistoricalOps(sinceTime: Long, skip: Int, max: Int): String {
        enforceOwner()
        val dump = execShell("dumpsys appops --history", 15_000L).output
        if (!ZelomuroNative.isLoaded) return "[]"
        return ZelomuroNative.parseAppOpsHistoryJson(dump) ?: "[]"
    }

    override fun footprint(): String {
        enforceOwner()
        val rt = Runtime.getRuntime()
        val usedKb = (rt.totalMemory() - rt.freeMemory()) / 1024L
        return JSONObject()
            .put("pid", Process.myPid())
            .put("uid", Process.myUid())
            .put("heapUsedKb", usedKb)
            .put("uptimeMs", SystemClock.elapsedRealtime() - startElapsedMs)
            .put("rustLoaded", ZelomuroNative.isLoaded)
            .toString()
    }

    override fun diagnostics(): String {
        enforceOwner()
        val context = runCatching { File("/proc/self/attr/current").readText().trim().trimEnd('\u0000') }.getOrDefault("unknown")
        val logFile = File(dataDir, "probe.log")
        val logTail = if (logFile.exists()) {
            runCatching { logFile.readLines().takeLast(50).joinToString("\n") }.getOrDefault("")
        } else {
            ""
        }
        return JSONObject()
            .put("uid", Process.myUid())
            .put("pid", Process.myPid())
            .put("context", context)
            .put("uptimeMs", SystemClock.elapsedRealtime() - startElapsedMs)
            .put("rustLoaded", ZelomuroNative.isLoaded)
            .put("log", logTail)
            .toString()
    }

    override fun finishRecording(): Boolean {
        enforceOwner()
        return false
    }

    override fun shutdown() {
        enforceOwner()
        onShutdown()
    }

    override fun managePackage(
        action: String?,
        packageName: String?,
        backedUpVersion: Long,
        keepData: Boolean,
        resetUpdates: Boolean,
    ): String {
        enforceOwner()
        val pkg = packageName?.takeIf { SAFE_PKG.matches(it) }
            ?: return errorResult("Invalid package name")
        if (pkg == ownPackage && action in setOf("disable", "suspend", "uninstall", "remove")) {
            return errorResult("Refusing to modify Zelomuro itself")
        }

        val cmd = when (action) {
            "disable" -> "pm disable-user --user 0 $pkg"
            "enable" -> "pm enable --user 0 $pkg"
            "suspend" -> "pm suspend --user 0 $pkg"
            "unsuspend" -> "pm unsuspend --user 0 $pkg"
            "uninstall" -> if (keepData) "cmd package uninstall -k --user 0 $pkg" else "pm uninstall --user 0 $pkg"
            "remove" -> "pm uninstall --user 0 $pkg"
            "restore" -> "cmd package install-existing --user 0 $pkg"
            "force_stop" -> "am force-stop $pkg"
            "restrict_bg" -> "am set-standby-bucket --user 0 $pkg restricted"
            "unrestrict_bg" -> "am set-standby-bucket --user 0 $pkg active"
            "battery_exempt_off" -> "cmd deviceidle whitelist -$pkg"
            "battery_exempt_on" -> "cmd deviceidle whitelist +$pkg"
            else -> return errorResult("Unsupported action: $action")
        }
        val res = execShell(cmd, 20_000L)
        val failure = PackageChangeFailure.fromCommandOutput(res.output)
        val obj = JSONObject()
            .put("ok", res.exitCode == 0 && failure == null)
            .put("exitCode", res.exitCode)
            .put("output", res.output)
        if (failure != null) obj.put("failure", failure.name)
        return obj.toString()
    }

    override fun packageApks(packageName: String?, uid: Int): String {
        enforceOwner()
        val pkg = packageName?.takeIf { SAFE_PKG.matches(it) } ?: return "{}"
        val res = execShell("pm path --user 0 $pkg", 10_000L)
        val paths = res.output.lineSequence()
            .mapNotNull { line -> line.trim().removePrefix("package:").takeIf { it.startsWith("/") && line.startsWith("package:") } }
            .toList()
        val arr = JSONArray()
        paths.forEachIndexed { idx, path ->
            val f = File(path)
            arr.put(
                JSONObject()
                    .put("index", idx)
                    .put("name", f.name)
                    .put("size", if (f.exists()) f.length() else 0L),
            )
        }
        return JSONObject()
            .put("pkg", pkg)
            .put("uid", uid)
            .put("apks", arr)
            .toString()
    }

    override fun openPackageApk(packageName: String?, uid: Int, index: Int, token: String?): ParcelFileDescriptor? {
        enforceOwner()
        val pkg = packageName?.takeIf { SAFE_PKG.matches(it) } ?: return null
        val res = execShell("pm path --user 0 $pkg", 10_000L)
        val paths = res.output.lineSequence()
            .mapNotNull { line -> line.trim().removePrefix("package:").takeIf { it.startsWith("/") && line.startsWith("package:") } }
            .toList()
        val target = paths.getOrNull(index) ?: return null
        return runCatching { ParcelFileDescriptor.open(File(target), ParcelFileDescriptor.MODE_READ_ONLY) }.getOrNull()
    }

    override fun listPackages(): String {
        enforceOwner()
        val res = execShell("pm list packages --user 0 -U", 15_000L)
        val arr = JSONArray()
        for (line in res.output.lineSequence()) {
            val trimmed = line.trim()
            if (!trimmed.startsWith("package:")) continue
            val body = trimmed.removePrefix("package:")
            val pkg = body.substringBefore(" uid:").trim()
            val uid = body.substringAfter(" uid:", "-1").trim().toIntOrNull() ?: -1
            if (pkg.isNotEmpty()) {
                arr.put(JSONObject().put("pkg", pkg).put("uid", uid))
            }
        }
        return JSONObject()
            .put("packages", arr)
            .put("packagesComplete", res.exitCode == 0)
            .toString()
    }

    override fun locationProviders(): String {
        enforceOwner()
        val res = execShell("dumpsys location", 10_000L)
        val arr = JSONArray()
        for (line in res.output.lineSequence()) {
            if (line.contains("provider") && line.contains("package=")) {
                val pkg = line.substringAfter("package=").substringBefore(" ").substringBefore(",").trim()
                if (pkg.isNotEmpty()) {
                    arr.put(JSONObject().put("name", "location").put("pkg", pkg))
                }
            }
        }
        return arr.toString()
    }

    override fun appAccess(
        packageName: String?,
        uid: Int,
        action: String?,
        permission: String?,
        expert: Boolean,
    ): String {
        enforceOwner()
        val pkg = packageName?.takeIf { SAFE_PKG.matches(it) } ?: return errorResult("Invalid package")
        val perm = permission?.takeIf { SAFE_PERM.matches(it) }

        val cmd = when (action) {
            "grant" -> perm?.let { "pm grant --user 0 $pkg $it" } ?: return errorResult("Missing permission")
            "revoke" -> perm?.let { "pm revoke --user 0 $pkg $it" } ?: return errorResult("Missing permission")
            "op_allow" -> perm?.let { "appops set --user 0 $pkg $it allow" } ?: return errorResult("Missing op")
            "op_ignore" -> perm?.let { "appops set --user 0 $pkg $it ignore" } ?: return errorResult("Missing op")
            "op_default" -> perm?.let { "appops set --user 0 $pkg $it default" } ?: return errorResult("Missing op")
            "net_block" -> "cmd connectivity set-package-networking-enabled false $pkg"
            "net_allow" -> "cmd connectivity set-package-networking-enabled true $pkg"
            else -> return errorResult("Unsupported appAccess action: $action")
        }
        val res = execShell(cmd, 15_000L)
        val ok = res.exitCode == 0 && PackageChangeFailure.fromCommandOutput(res.output) == null
        if (ok) recordOwnedChange(pkg, uid, action, perm ?: "")
        return JSONObject()
            .put("ok", ok)
            .put("action", action)
            .put("pkg", pkg)
            .put("output", res.output)
            .toString()
    }

    override fun ownedNetworkRules(): String {
        enforceOwner()
        return readLedger().optJSONArray("networkRules")?.toString() ?: "[]"
    }

    override fun packageState(packageName: String?, checkRunning: Boolean): String {
        enforceOwner()
        val pkg = packageName?.takeIf { SAFE_PKG.matches(it) } ?: return "{}"
        val pathRes = execShell("pm path --user 0 $pkg", 8_000L)
        val installed = pathRes.output.contains("package:")
        val obj = JSONObject().put("installed", installed)
        if (checkRunning) {
            val pidRes = execShell("pidof $pkg", 5_000L)
            obj.put("running", pidRes.exitCode == 0 && pidRes.output.trim().isNotEmpty())
        }
        return obj.toString()
    }

    override fun ownedChanges(): String {
        enforceOwner()
        return readLedger().optJSONArray("changes")?.toString() ?: "[]"
    }

    override fun capabilities(ops: String?): String {
        enforceOwner()
        val opList = ops?.split(",")?.map { it.trim() }?.filter { it.isNotEmpty() } ?: emptyList()
        val opsAllow = JSONObject()
        val opsOff = JSONObject()
        for (op in opList) {
            if (!SAFE_PERM.matches(op)) continue
            val res = execShell("appops query-op --user 0 $op allow", 8_000L)
            val arr = JSONArray()
            res.output.lineSequence().map { it.trim() }.filter { SAFE_PKG.matches(it) }.forEach { arr.put(it) }
            opsAllow.put(op, arr)

            val offRes = execShell("appops query-op --user 0 $op ignore", 8_000L)
            val offArr = JSONArray()
            offRes.output.lineSequence().map { it.trim() }.filter { SAFE_PKG.matches(it) }.forEach { offArr.put(it) }
            opsOff.put(op, offArr)
        }
        return JSONObject()
            .put("ops", opsAllow)
            .put("opsOff", opsOff)
            .toString()
    }

    override fun packagePermissions(packages: String?, permissions: String?): String {
        enforceOwner()
        val pkgList = packages?.split(",")?.map { it.trim() }?.filter { SAFE_PKG.matches(it) }
            ?.take(ProbeProtocol.MAX_PERMISSION_PACKAGES) ?: emptyList()
        val out = JSONObject()
        for (pkg in pkgList) {
            val res = execShell("dumpsys package $pkg", 10_000L)
            val granted = JSONArray()
            for (line in res.output.lineSequence()) {
                val trimmed = line.trim()
                if (trimmed.contains("granted=true") && trimmed.contains(":")) {
                    granted.put(trimmed.substringBefore(":").trim())
                }
            }
            out.put(pkg, JSONObject().put("granted", granted))
        }
        return out.toString()
    }

    private fun recordOwnedChange(pkg: String, uid: Int, action: String, target: String) {
        val ledgerFile = File(dataDir, "app-access.json")
        val ledger = readLedger()
        val changes = ledger.optJSONArray("changes") ?: JSONArray()
        changes.put(
            JSONObject()
                .put("pkg", pkg)
                .put("uid", uid)
                .put("action", action)
                .put("target", target)
                .put("t", System.currentTimeMillis()),
        )
        ledger.put("changes", changes)
        if (action == "net_block") {
            val rules = ledger.optJSONArray("networkRules") ?: JSONArray()
            rules.put(pkg)
            ledger.put("networkRules", rules)
        }
        runCatching { ledgerFile.writeText(ledger.toString()) }
    }

    private fun readLedger(): JSONObject {
        val f = File(dataDir, "app-access.json")
        return if (f.exists()) {
            runCatching { JSONObject(f.readText()) }.getOrDefault(JSONObject())
        } else {
            JSONObject()
        }
    }

    private fun errorResult(msg: String): String =
        JSONObject().put("ok", false).put("output", msg).toString()

    private data class ShellOut(val exitCode: Int, val output: String)

    private fun execShell(cmd: String, timeoutMs: Long): ShellOut {
        return runCatching {
            val proc = ProcessBuilder("/system/bin/sh", "-c", cmd)
                .redirectErrorStream(true)
                .start()
            val finished = proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)
            if (!finished) {
                proc.destroyForcibly()
                return ShellOut(-1, "command timed out")
            }
            val text = proc.inputStream.bufferedReader().use { it.readText() }
            ShellOut(proc.exitValue(), text)
        }.getOrElse { ShellOut(-1, it.message ?: "exec failed") }
    }

    companion object {
        private val SAFE_PKG = Regex("^[A-Za-z0-9_.]+$")
        private val SAFE_PERM = Regex("^[A-Za-z0-9_.:]+$")
    }
}
