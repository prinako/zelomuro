// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.monitor

import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import java.io.File
import java.security.MessageDigest
import java.util.zip.ZipFile
import org.json.JSONArray
import org.json.JSONObject

/**
 * Inspects installed app profiles (read-only): version, SDKs, install/update times,
 * APK + split sizes, SHA-256 signing certs, same-signer apps, native `.so` libraries,
 * and components filterable by boot/exported/disabled.
 */
object AppProfileInspector {
    fun inspect(context: Context, packageName: String): String {
        val pm = context.packageManager
        val flags = PackageManager.GET_ACTIVITIES or
            PackageManager.GET_SERVICES or
            PackageManager.GET_RECEIVERS or
            PackageManager.GET_PROVIDERS or
            PackageManager.GET_PERMISSIONS or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                PackageManager.GET_SIGNING_CERTIFICATES
            } else {
                @Suppress("DEPRECATION")
                PackageManager.GET_SIGNATURES
            }

        val info = runCatching { pm.getPackageInfo(packageName, flags) }.getOrNull()
            ?: return JSONObject().put("error", "not_found").toString()

        val appInfo = info.applicationInfo
        val apkFile = appInfo?.sourceDir?.let { File(it) }
        val baseSize = apkFile?.takeIf { it.exists() }?.length() ?: 0L
        val splitSizes = appInfo?.splitSourceDirs?.map { File(it).takeIf { f -> f.exists() }?.length() ?: 0L } ?: emptyList()

        val certSha256 = readCertSha256(info)
        val sameSigner = findSameSignerApps(pm, packageName, certSha256)
        val nativeLibs = scanNativeLibs(appInfo?.sourceDir)

        val components = JSONArray()
        info.activities?.forEach { a ->
            components.put(
                JSONObject()
                    .put("type", "activity")
                    .put("name", a.name)
                    .put("exported", a.exported)
                    .put("enabled", a.enabled)
                    .put("boot", false),
            )
        }
        info.services?.forEach { s ->
            components.put(
                JSONObject()
                    .put("type", "service")
                    .put("name", s.name)
                    .put("exported", s.exported)
                    .put("enabled", s.enabled)
                    .put("boot", false),
            )
        }
        info.receivers?.forEach { r ->
            components.put(
                JSONObject()
                    .put("type", "receiver")
                    .put("name", r.name)
                    .put("exported", r.exported)
                    .put("enabled", r.enabled)
                    .put("boot", r.name.contains("Boot", ignoreCase = true)),
            )
        }
        info.providers?.forEach { p ->
            components.put(
                JSONObject()
                    .put("type", "provider")
                    .put("name", p.name)
                    .put("exported", p.exported)
                    .put("enabled", p.enabled)
                    .put("boot", false),
            )
        }

        val installer = runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                pm.getInstallSourceInfo(packageName).installingPackageName
            } else {
                @Suppress("DEPRECATION")
                pm.getInstallerPackageName(packageName)
            }
        }.getOrNull() ?: "unknown"

        val source = when {
            (appInfo?.flags ?: 0) and android.content.pm.ApplicationInfo.FLAG_SYSTEM != 0 -> "preinstalled"
            installer in STORE_INSTALLERS -> "store"
            else -> "sideloaded"
        }

        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }

        return JSONObject()
            .put("packageName", packageName)
            .put("versionName", info.versionName ?: "")
            .put("versionCode", versionCode)
            .put("minSdk", if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) appInfo?.minSdkVersion ?: 0 else 0)
            .put("targetSdk", appInfo?.targetSdkVersion ?: 0)
            .put("firstInstallTime", info.firstInstallTime)
            .put("lastUpdateTime", info.lastUpdateTime)
            .put("installer", installer)
            .put("source", source)
            .put("baseApkBytes", baseSize)
            .put("totalApkBytes", baseSize + splitSizes.sum())
            .put("splitCount", splitSizes.size)
            .put("certSha256", certSha256)
            .put("sameSignerApps", JSONArray(sameSigner))
            .put("nativeLibs", JSONArray(nativeLibs))
            .put("components", components)
            .toString()
    }

    private fun readCertSha256(info: PackageInfo): String {
        val sig = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signing = info.signingInfo ?: return ""
            if (signing.hasMultipleSigners()) signing.apkContentsSigners.firstOrNull()
            else signing.signingCertificateHistory.firstOrNull()
        } else {
            @Suppress("DEPRECATION")
            info.signatures?.firstOrNull()
        } ?: return ""
        val digest = MessageDigest.getInstance("SHA-256").digest(sig.toByteArray())
        return digest.joinToString("") { "%02x".format(it) }
    }

    private fun findSameSignerApps(pm: PackageManager, selfPkg: String, certSha256: String): List<String> {
        if (certSha256.isEmpty()) return emptyList()
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }
        return runCatching {
            pm.getInstalledPackages(flags)
                .filter { it.packageName != selfPkg && readCertSha256(it) == certSha256 }
                .map { it.packageName }
                .sorted()
        }.getOrDefault(emptyList())
    }

    private fun scanNativeLibs(sourceDir: String?): List<String> {
        if (sourceDir.isNullOrBlank()) return emptyList()
        val file = File(sourceDir)
        if (!file.exists()) return emptyList()
        return runCatching {
            ZipFile(file).use { zip ->
                val entries = zip.entries()
                val libs = mutableSetOf<String>()
                while (entries.hasMoreElements()) {
                    val name = entries.nextElement().name
                    if (name.startsWith("lib/") && name.endsWith(".so")) {
                        libs.add(name.substringAfterLast('/'))
                    }
                }
                libs.sorted()
            }
        }.getOrDefault(emptyList())
    }

    private val STORE_INSTALLERS = setOf(
        "com.android.vending",
        "org.fdroid.fdroid",
        "com.amazon.venezia",
        "com.huawei.appmarket",
        "com.sec.android.app.samsungapps",
        "com.xiaomi.market",
    )
}
