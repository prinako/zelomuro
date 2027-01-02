// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.access

import android.os.Process
import java.util.concurrent.TimeUnit
import kotlin.system.exitProcess

/**
 * Short-lived non-daemon Shizuku UserService executing commands as shell (uid 2000)
 * or root (uid 0) when Shizuku itself was started with root.
 */
class ShizukuShellService : IShizukuShellService.Stub() {
    override fun destroy() {
        exitProcess(0)
    }

    override fun getUid(): Int = Process.myUid()

    override fun execute(command: String?, timeoutMs: Long): ShizukuCommandResult {
        val result = ShizukuCommandResult()
        if (command.isNullOrBlank()) {
            result.status = IShizukuShellService.ERROR_EXECUTE
            result.output = "empty command"
            return result
        }
        val uid = Process.myUid()
        if (uid != 0 && uid != 2000) {
            result.status = IShizukuShellService.ERROR_IDENTITY
            result.output = "unexpected uid $uid"
            return result
        }
        return runCatching {
            val proc = ProcessBuilder("/system/bin/sh", "-c", command)
                .redirectErrorStream(true)
                .start()
            val finished = proc.waitFor(timeoutMs.coerceIn(1_000L, 60_000L), TimeUnit.MILLISECONDS)
            if (!finished) {
                proc.destroyForcibly()
                result.status = IShizukuShellService.ERROR_TIMEOUT
                result.output = "command timed out"
                return result
            }
            result.exitCode = proc.exitValue()
            result.output = proc.inputStream.bufferedReader().use { it.readText() }
            result.status = 0
            result
        }.getOrElse {
            result.status = IShizukuShellService.ERROR_EXECUTE
            result.output = it.message ?: "execute failed"
            result
        }
    }
}
