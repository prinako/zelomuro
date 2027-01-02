// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.access

import android.content.ComponentName
import android.content.Context
import android.content.ServiceConnection
import android.content.pm.PackageManager
import android.os.IBinder
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import online.prinako.zelomuro.BuildConfig
import online.prinako.zelomuro.probe.ProbeLaunch
import rikka.shizuku.Shizuku

/**
 * Shizuku backend. Uses a short-lived non-daemon [ShizukuShellService]; when Shizuku runs
 * as root (`uid 0`), probe launches are wrapped with `libzelomuro_shell.so` so the monitor
 * runs as shell (`uid 2000`).
 */
class ShizukuShell(private val context: Context) : ShellRunner {
    override val method: AccessMethod = AccessMethod.SHIZUKU

    override fun isAvailable(): Boolean = runCatching {
        Shizuku.pingBinder() &&
            Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
    }.getOrDefault(false)

    fun isBinderAlive(): Boolean = runCatching { Shizuku.pingBinder() }.getOrDefault(false)

    fun hasPermission(): Boolean = runCatching {
        Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
    }.getOrDefault(false)

    fun requestPermission(requestCode: Int = REQUEST_CODE_SHIZUKU) {
        if (isBinderAlive() && !hasPermission()) {
            runCatching { Shizuku.requestPermission(requestCode) }
        }
    }

    override fun execute(command: String, timeoutMs: Long): CommandResult {
        if (!isAvailable()) {
            return CommandResult(false, -1, "Shizuku not running or permission denied", "none")
        }
        val latch = CountDownLatch(1)
        var binderService: IShizukuShellService? = null
        val args = Shizuku.UserServiceArgs(
            ComponentName(context.packageName, ShizukuShellService::class.java.name),
        )
            .daemon(false)
            .processNameSuffix("shizuku_shell")
            .debuggable(BuildConfig.DEBUG)
            .version(1)

        val conn = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
                binderService = IShizukuShellService.Stub.asInterface(service)
                latch.countDown()
            }

            override fun onServiceDisconnected(name: ComponentName?) {
                binderService = null
            }
        }

        return try {
            Shizuku.bindUserService(args, conn)
            if (!latch.await(10, TimeUnit.SECONDS)) {
                return CommandResult(false, -1, "Shizuku UserService bind timed out", "none")
            }
            val svc = binderService ?: return CommandResult(false, -1, "Shizuku service null", "none")
            val uid = svc.uid
            val res = svc.execute(command, timeoutMs)
            val id = if (uid == 0) "root" else "shell"
            CommandResult(res.status == 0 && res.exitCode == 0, res.exitCode, res.output ?: "", id)
        } catch (t: Throwable) {
            CommandResult(false, -1, t.message ?: "Shizuku execution error", "none")
        } finally {
            runCatching { Shizuku.unbindUserService(args, conn, true) }
        }
    }

    override fun executeAsShell(
        command: String,
        preparePkg: String?,
        timeoutMs: Long,
    ): CommandResult {
        val launcher = File(context.applicationInfo.nativeLibraryDir, "libzelomuro_shell.so").absolutePath
        val shizukuUid = runCatching { Shizuku.getUid() }.getOrDefault(2000)
        return if (shizukuUid == 0 && File(launcher).exists()) {
            val wrapped = if (preparePkg != null) {
                "${ProbeLaunch.quote(launcher)} --prepare ${ProbeLaunch.quote(preparePkg)} ${ProbeLaunch.quote(command)}"
            } else {
                "${ProbeLaunch.quote(launcher)} ${ProbeLaunch.quote(command)}"
            }
            execute(wrapped, timeoutMs).copy(executionIdentity = "shell")
        } else {
            execute(command, timeoutMs).copy(executionIdentity = "shell")
        }
    }

    companion object {
        const val REQUEST_CODE_SHIZUKU = 4101
    }
}
