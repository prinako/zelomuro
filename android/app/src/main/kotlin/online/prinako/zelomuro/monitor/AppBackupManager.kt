// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.monitor

import android.content.Context
import java.io.File
import java.security.MessageDigest
import org.json.JSONArray
import org.json.JSONObject

/**
 * Manages SHA-256 verified split-APK backups under app-private external files
 * (`backups/<pkg>/`) before uninstalling user apps so they can be reinstalled later.
 */
object AppBackupManager {
    private val SAFE_PKG = Regex("^[A-Za-z0-9_.]+$")

    private fun backupsRoot(context: Context): File =
        File(context.getExternalFilesDir(null) ?: context.filesDir, "backups").apply { mkdirs() }

    fun listBackups(context: Context): List<String> {
        return backupsRoot(context).listFiles()
            ?.filter { it.isDirectory && File(it, "manifest.json").exists() }
            ?.map { it.name }
            ?.sorted() ?: emptyList()
    }

    fun backupPackage(context: Context, packageName: String): Boolean {
        if (!SAFE_PKG.matches(packageName)) return false
        val appInfo = runCatching { context.packageManager.getApplicationInfo(packageName, 0) }.getOrNull()
            ?: return false
        val paths = mutableListOf(appInfo.sourceDir)
        appInfo.splitSourceDirs?.let { paths.addAll(it) }

        val targetDir = File(backupsRoot(context), packageName)
        targetDir.mkdirs()
        val filesJson = JSONArray()

        for ((idx, path) in paths.withIndex()) {
            val src = File(path)
            if (!src.exists() || !src.canRead()) {
                targetDir.deleteRecursively()
                return false
            }
            val destName = if (idx == 0) "base.apk" else "split_$idx.apk"
            val dest = File(targetDir, destName)
            runCatching { src.copyTo(dest, overwrite = true) }.onFailure {
                targetDir.deleteRecursively()
                return false
            }
            val sha = sha256(dest)
            filesJson.put(JSONObject().put("name", destName).put("size", dest.length()).put("sha256", sha))
        }

        val manifest = JSONObject()
            .put("packageName", packageName)
            .put("backedUpAt", System.currentTimeMillis())
            .put("files", filesJson)
        File(targetDir, "manifest.json").writeText(manifest.toString())
        return true
    }

    fun verifyBackup(context: Context, packageName: String): Boolean {
        if (!SAFE_PKG.matches(packageName)) return false
        val targetDir = File(backupsRoot(context), packageName)
        val manifestFile = File(targetDir, "manifest.json")
        if (!manifestFile.exists()) return false
        val manifest = runCatching { JSONObject(manifestFile.readText()) }.getOrNull() ?: return false
        val files = manifest.optJSONArray("files") ?: return false
        for (i in 0 until files.length()) {
            val entry = files.getJSONObject(i)
            val f = File(targetDir, entry.getString("name"))
            if (!f.exists() || f.length() != entry.getLong("size") || sha256(f) != entry.getString("sha256")) {
                return false
            }
        }
        return true
    }

    fun deleteBackup(context: Context, packageName: String): Boolean {
        if (!SAFE_PKG.matches(packageName)) return false
        return File(backupsRoot(context), packageName).deleteRecursively()
    }

    fun wipeAllBackups(context: Context) {
        backupsRoot(context).deleteRecursively()
    }

    private fun sha256(file: File): String {
        val md = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buf = ByteArray(16 * 1024)
            while (true) {
                val n = input.read(buf)
                if (n <= 0) break
                md.update(buf, 0, n)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }
}
