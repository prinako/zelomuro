package online.prinako.zelomuro.inventory

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.provider.Settings
import java.io.ByteArrayOutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/**
 * Local-only implementation of [InventoryHostApi] backed by Android [PackageManager].
 *
 * Uses no network access and persists nothing to disk. Heavy package queries run
 * on a dedicated single-thread executor so the UI thread stays responsive.
 */
class InventoryHostApiImpl(
    private val context: Context,
) : InventoryHostApi {

    private val packageManager: PackageManager = context.packageManager
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()

    override suspend fun loadInventory(): PlatformInventory = suspendCoroutine { continuation ->
        executor.execute {
            try {
                val packages = getInstalledPackagesWithPermissions()
                val apps = packages.mapNotNull { info -> mapPackage(info) }
                    .sortedBy { it.label.lowercase() }
                continuation.resume(
                    PlatformInventory(
                        sdkInt = Build.VERSION.SDK_INT.toLong(),
                        apps = apps,
                    ),
                )
            } catch (error: Throwable) {
                continuation.resumeWithException(error)
            }
        }
    }

    override fun loadAppIcon(packageName: String, sizePx: Long): ByteArray? {
        val targetSize = sizePx.toInt().coerceIn(24, 256)
        return try {
            val drawable = packageManager.getApplicationIcon(packageName)
            drawableToPngBytes(drawable, targetSize)
        } catch (_: PackageManager.NameNotFoundException) {
            null
        } catch (_: OutOfMemoryError) {
            null
        } catch (_: IllegalArgumentException) {
            null
        }
    }

    override fun openAppSettings(packageName: String): LaunchResult {
        if (!isPackageVisible(packageName)) {
            return LaunchResult.PACKAGE_NOT_FOUND
        }
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.fromParts("package", packageName, null)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(intent)
    }

    override fun openPrivacySettings(): LaunchResult {
        val privacyIntent = Intent(Settings.ACTION_PRIVACY_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        val result = startIntentSafely(privacyIntent)
        if (result == LaunchResult.OPENED) {
            return result
        }
        val fallbackIntent = Intent(Settings.ACTION_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(fallbackIntent)
    }

    override fun openPrivacyPolicy(): LaunchResult {
        // Triggered strictly by an explicit user tap in PrivacyScreen.
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(PRIVACY_POLICY_URL)).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(intent)
    }

    fun dispose() {
        executor.shutdown()
    }

    private fun getInstalledPackagesWithPermissions(): List<PackageInfo> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val flags = PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong())
            packageManager.getInstalledPackages(flags)
        } else {
            @Suppress("DEPRECATION")
            packageManager.getInstalledPackages(PackageManager.GET_PERMISSIONS)
        }
    }

    private fun isPackageVisible(packageName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun mapPackage(info: PackageInfo): PlatformApp? {
        val appInfo = info.applicationInfo ?: return null
        val label = try {
            packageManager.getApplicationLabel(appInfo).toString()
        } catch (_: Throwable) {
            info.packageName
        }
        val isSystem = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }

        val names = info.requestedPermissions
        val flags = info.requestedPermissionsFlags
        val permissions = if (names != null) {
            names.mapIndexed { index, name ->
                val granted = flags != null &&
                    index < flags.size &&
                    (flags[index] and PackageInfo.REQUESTED_PERMISSION_GRANTED) != 0
                PlatformPermission(name = name, granted = granted)
            }
        } else {
            emptyList()
        }

        return PlatformApp(
            packageName = info.packageName,
            label = label,
            versionName = info.versionName,
            versionCode = versionCode,
            isSystem = isSystem,
            targetSdk = appInfo.targetSdkVersion.toLong(),
            firstInstallTime = info.firstInstallTime,
            lastUpdateTime = info.lastUpdateTime,
            permissions = permissions,
        )
    }

    private fun startIntentSafely(intent: Intent): LaunchResult {
        return try {
            context.startActivity(intent)
            LaunchResult.OPENED
        } catch (_: ActivityNotFoundException) {
            LaunchResult.UNAVAILABLE
        } catch (_: SecurityException) {
            LaunchResult.UNAVAILABLE
        }
    }

    private fun drawableToPngBytes(drawable: Drawable, sizePx: Int): ByteArray? {
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, sizePx, sizePx, true)
        } else {
            Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888).also { target ->
                val canvas = Canvas(target)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
            }
        }
        return ByteArrayOutputStream().use { stream ->
            if (!bitmap.compress(Bitmap.CompressFormat.PNG, 90, stream)) {
                return@use null
            }
            stream.toByteArray()
        }
    }

    companion object {
        const val PRIVACY_POLICY_URL = "https://prinako.github.io/zelomuro/privacy.html"
    }
}
