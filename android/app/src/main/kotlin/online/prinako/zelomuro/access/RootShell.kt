// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.access

import android.content.Context
import java.io.File
import java.util.concurrent.TimeUnit
import online.prinako.zelomuro.probe.ProbeLaunch

/**
 * Root (`su`) backend. Uses the memory-safe Rust privilege-drop executable
 * `libzelomuro_shell.so` (`zelomuro-shell-launcher`) so the monitoring daemon always runs
 * as ADB shell (`uid 2000`, SELinux `u:r:shell:s0`) rather than root.
 */
class RootShell(private val context: Context) : ShellRunner {
    override val method: AccessMethod = AccessMethod.ROOT

    private val shellLauncherPath: String
        get() = File(context.applicationInfo.nativeLibraryDir, "libzelomuro_shell.so").absolutePath

    override fun isAvailable(): Boolean {
        val res = execute("id -u", 5_000L)
        return res.ok && res.output.trim() == "0"
    }

    override fun execute(command: String, timeoutMs: Long): CommandResult {
        return runCatching {
            val proc = ProcessBuilder("su", "-c", command)
                .redirectErrorStream(true)
                .start()
            val finished = proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)
            if (!finished) {
                proc.destroyForcibly()
                return CommandResult(false, -1, "su command timed out", "root")
            }
            val output = proc.inputStream.bufferedReader().use { it.readText() }
            CommandResult(proc.exitValue() == 0, proc.exitValue(), output, "root")
        }.getOrElse {
            CommandResult(false, -1, it.message ?: "su unavailable", "root")
        }
    }

    override fun executeAsShell(
        command: String,
        preparePkg: String?,
        timeoutMs: Long,
    ): CommandResult {
        val launcher = shellLauncherPath
        if (!File(launcher).exists()) {
            return CommandResult(false, -1, "libzelomuro_shell.so missing", "root")
        }
        val wrapped = if (preparePkg != null) {
            "${ProbeLaunch.quote(launcher)} --prepare ${ProbeLaunch.quote(preparePkg)} ${ProbeLaunch.quote(command)}"
        } else {
            "${ProbeLaunch.quote(launcher)} ${ProbeLaunch.quote(command)}"
        }
        return execute(wrapped, timeoutMs).copy(executionIdentity = "shell")
    }
}
