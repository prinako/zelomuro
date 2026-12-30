package online.prinako.zelomuro.firewall

import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.os.Build
import android.os.Process
import android.system.OsConstants
import java.net.InetSocketAddress
import java.util.concurrent.ConcurrentHashMap

/**
 * Resolves outbound TCP/UDP flow ownership using supported Android APIs.
 *
 * Uses [ConnectivityManager.getConnectionOwnerUid] on API 29+. Never guesses
 * an app from a destination IP address.
 */
class UidResolver(context: Context) {
    private val connectivityManager =
        context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val packageManager: PackageManager = context.packageManager

    data class PackageMeta(
        val packageName: String,
        val label: String,
        val uid: Int,
        val firstInstallTime: Long,
    )

    data class Attribution(
        val kind: PolicyEngine.AttributionKind,
        val uid: Int?,
        val packageName: String?,
        val appLabel: String?,
        val firstInstallTime: Long?,
        val sharedPackages: List<String> = emptyList(),
    )

    private val packageMetaCache = ConcurrentHashMap<String, PackageMeta>()

    fun resolve(packet: PacketParser.ParsedPacket): Attribution {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return Attribution(
                kind = PolicyEngine.AttributionKind.UNSUPPORTED_API,
                uid = null,
                packageName = null,
                appLabel = null,
                firstInstallTime = null,
            )
        }
        val osProto = when (packet.protocol) {
            PacketParser.PROTO_TCP -> OsConstants.IPPROTO_TCP
            PacketParser.PROTO_UDP -> OsConstants.IPPROTO_UDP
            else -> return unknownAttribution()
        }
        val uid = try {
            connectivityManager.getConnectionOwnerUid(
                osProto,
                InetSocketAddress(packet.srcAddress, packet.srcPort),
                InetSocketAddress(packet.dstAddress, packet.dstPort),
            )
        } catch (_: SecurityException) {
            return unknownAttribution()
        } catch (_: IllegalArgumentException) {
            return unknownAttribution()
        }
        if (uid == Process.INVALID_UID || uid < 0) {
            return unknownAttribution()
        }
        val packages = try {
            packageManager.getPackagesForUid(uid)
        } catch (_: Throwable) {
            null
        }
        if (packages.isNullOrEmpty()) {
            return Attribution(
                kind = PolicyEngine.AttributionKind.UNKNOWN,
                uid = uid,
                packageName = null,
                appLabel = null,
                firstInstallTime = null,
            )
        }
        if (packages.size > 1) {
            return Attribution(
                kind = PolicyEngine.AttributionKind.SHARED_UID,
                uid = uid,
                packageName = null,
                appLabel = null,
                firstInstallTime = null,
                sharedPackages = packages.sorted(),
            )
        }
        val pkgName = packages[0]
        val meta = lookupPackageMeta(pkgName)
        return Attribution(
            kind = PolicyEngine.AttributionKind.APP,
            uid = uid,
            packageName = pkgName,
            appLabel = meta?.label ?: pkgName,
            firstInstallTime = meta?.firstInstallTime,
        )
    }

    fun lookupPackageMeta(packageName: String): PackageMeta? {
        packageMetaCache[packageName]?.let { return it }
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            val appInfo = info.applicationInfo ?: return null
            val label = try {
                packageManager.getApplicationLabel(appInfo).toString()
            } catch (_: Throwable) {
                packageName
            }
            PackageMeta(
                packageName = packageName,
                label = label,
                uid = appInfo.uid,
                firstInstallTime = info.firstInstallTime,
            ).also { packageMetaCache[packageName] = it }
        } catch (_: PackageManager.NameNotFoundException) {
            null
        }
    }

    fun invalidatePackage(packageName: String) {
        packageMetaCache.remove(packageName)
    }

    fun clearCache() {
        packageMetaCache.clear()
    }

    private fun unknownAttribution() = Attribution(
        kind = PolicyEngine.AttributionKind.UNKNOWN,
        uid = null,
        packageName = null,
        appLabel = null,
        firstInstallTime = null,
    )
}
