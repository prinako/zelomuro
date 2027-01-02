// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.probe

import java.security.MessageDigest
import java.security.SecureRandom

/** Contract shared by the Zelomuro app and its shell-identity monitor (`uid 2000`). */
object ProbeProtocol {
    const val VERSION = 1
    const val SHELL_UID = 2000
    const val MAIN_CLASS = "online.prinako.zelomuro.probe.ProbeMain"
    const val PROCESS_NAME = "zelomuro_probe"
    const val ACTION_READY = "online.prinako.zelomuro.action.PROBE_READY"
    const val SENDER_PERMISSION = "android.permission.DUMP"
    const val EXTRA_BINDER = "probe_binder"
    const val EXTRA_UID = "probe_uid"
    const val EXTRA_PROTOCOL = "probe_protocol"
    const val EXTRA_SOURCE = "probe_source"
    const val EXTRA_UPDATED_AT = "probe_updated_at"
    const val EXTRA_TOKEN = "probe_token"
    const val MAX_PERMISSION_PACKAGES = 100

    fun dataDirectory(packageName: String): String = "/data/local/tmp/$packageName"

    fun generateSessionToken(): String {
        val bytes = ByteArray(32)
        SecureRandom().nextBytes(bytes)
        return bytes.joinToString("") { "%02x".format(it) }
    }

    fun constantTimeEquals(expected: String?, actual: String?): Boolean {
        if (expected.isNullOrEmpty() || actual.isNullOrEmpty()) return false
        return MessageDigest.isEqual(
            expected.toByteArray(Charsets.UTF_8),
            actual.toByteArray(Charsets.UTF_8),
        )
    }
}

enum class PackageChangeFailure {
    PERMISSION_DENIED,
    NOT_APPLIED,
    UNVERIFIED,
    POLICY_BLOCKED,
    VENDOR_BLOCKED,
    RESET_ONLY,
    ;

    companion object {
        private val permissionDenial = Regex(
            """^(?:Error:\s*)?(?:(?:java\.lang\.)?Security\s*Exception|Permission Denial|Permission denied)(?::|\.|$)""",
            RegexOption.IGNORE_CASE,
        )
        private const val ROOT_ONLY_REMOVAL = "Failure [only root can delete system app for a particular user]"
        private val policyFailures = setOf(
            "Failure [DELETE_FAILED_DEVICE_POLICY_MANAGER]",
            "Failure [DELETE_FAILED_USER_RESTRICTED]",
            "Failure [DELETE_FAILED_OWNER_BLOCKED]",
        )

        fun fromCommandOutput(output: String): PackageChangeFailure? {
            if (output.lineSequence().any { it.trim() in policyFailures }) return POLICY_BLOCKED
            return PERMISSION_DENIED.takeIf {
                output.lineSequence().any { line ->
                    val message = line.trim()
                    message.equals(ROOT_ONLY_REMOVAL, ignoreCase = true) ||
                        permissionDenial.containsMatchIn(message)
                }
            }
        }

        fun uninstall(succeeded: Boolean, output: String, installed: Boolean?): PackageChangeFailure? = when {
            installed == false && succeeded && output.lineSequence().any { it.trim() == "Success" } &&
                fromCommandOutput(output) == null -> null
            installed != true || output == "pm timed out" -> UNVERIFIED
            else -> fromCommandOutput(output) ?: NOT_APPLIED
        }
    }
}
