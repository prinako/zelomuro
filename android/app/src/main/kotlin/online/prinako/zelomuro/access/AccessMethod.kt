// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.access

/**
 * The 4 user-authorized connection backends for launching Zelomuro's UID-2000 shell probe
 * and performing optional privileged app/permission management.
 */
enum class AccessMethod(val id: String) {
    WIRELESS("wireless"),
    NETWORK("network"),
    SHIZUKU("shizuku"),
    ROOT("root"),
    ;

    val canUseRoot: Boolean
        get() = this == ROOT

    companion object {
        fun fromId(id: String?): AccessMethod =
            entries.firstOrNull { it.id == id } ?: WIRELESS
    }
}

data class CommandResult(
    val ok: Boolean,
    val exitCode: Int,
    val output: String,
    val executionIdentity: String = "shell",
)

interface ShellRunner {
    val method: AccessMethod
    fun isAvailable(): Boolean
    fun execute(command: String, timeoutMs: Long = 20_000L): CommandResult
    fun executeAsShell(command: String, preparePkg: String? = null, timeoutMs: Long = 20_000L): CommandResult =
        execute(command, timeoutMs)
}
