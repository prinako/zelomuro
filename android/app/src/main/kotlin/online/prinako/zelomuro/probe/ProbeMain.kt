// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.probe

import android.content.Intent
import android.os.Bundle
import android.os.Looper
import android.os.Process
import java.io.File
import java.io.RandomAccessFile
import java.nio.channels.FileLock
import java.util.concurrent.atomic.AtomicBoolean
import org.json.JSONObject

/**
 * Entrypoint for the detached UID-2000 monitor process launched via `app_process`.
 *
 * Arguments: `<packageName> <protocolVersion> <apkPath>`
 */
object ProbeMain {
    private val stopping = AtomicBoolean(false)

    @JvmStatic
    fun main(args: Array<String>) {
        if (args.size < 3) {
            kotlin.system.exitProcess(1)
        }
        val ownPackage = args[0]
        val protocol = args[1].toIntOrNull() ?: kotlin.system.exitProcess(1)
        val apkPath = args[2]
        if (protocol != ProbeProtocol.VERSION) {
            kotlin.system.exitProcess(0)
        }

        val dataDir = File(ProbeProtocol.dataDirectory(ownPackage))
        if (!dataDir.exists()) dataDir.mkdirs()

        val lockFile = File(dataDir, "probe.lock")
        val lock: FileLock = runCatching {
            RandomAccessFile(lockFile, "rw").channel.tryLock()
        }.getOrNull() ?: kotlin.system.exitProcess(0) // duplicate instance exits cleanly

        val config = runCatching {
            val f = File(dataDir, "config.json")
            if (f.exists()) JSONObject(f.readText()) else JSONObject()
        }.getOrDefault(JSONObject())

        val ownerUid = config.optInt("ownerUid", Process.myUid())
        val token = config.optString("token", "")
        val updatedAt = config.optLong("updatedAt", -1L)

        Looper.prepareMainLooper()

        val service = ProbeService(
            ownerUid = ownerUid,
            ownPackage = ownPackage,
            dataDir = dataDir,
            onShutdown = {
                stopping.set(true)
                Looper.myLooper()?.quitSafely()
            },
        )

        val collectors = ProbeCollectors(dataDir, stopping)
        collectors.start()

        broadcastReady(ownPackage, service, apkPath, updatedAt, token)

        // Heartbeat & APK-change self-exit loop
        val watcherThread = Thread({
            while (!stopping.get()) {
                try {
                    Thread.sleep(5_000L)
                } catch (_: InterruptedException) {
                    break
                }
                if (!File(apkPath).exists()) {
                    stopping.set(true)
                    Looper.myLooper()?.quitSafely()
                    break
                }
                val reoffer = File(dataDir, "reoffer")
                if (reoffer.exists()) {
                    reoffer.delete()
                    broadcastReady(ownPackage, service, apkPath, updatedAt, token)
                }
            }
        }, "probe-heartbeat").apply { isDaemon = true; start() }

        Looper.loop()
        collectors.stop()
        watcherThread.interrupt()
        runCatching { lock.release() }
        kotlin.system.exitProcess(0)
    }

    private fun broadcastReady(
        ownPackage: String,
        service: ProbeService,
        apkPath: String,
        updatedAt: Long,
        token: String,
    ) {
        runCatching {
            val intent = Intent(ProbeProtocol.ACTION_READY)
                .setPackage(ownPackage)
                .addFlags(Intent.FLAG_RECEIVER_REGISTERED_ONLY or Intent.FLAG_RECEIVER_REPLACE_PENDING)
                .putExtra(ProbeProtocol.EXTRA_UID, Process.myUid())
                .putExtra(ProbeProtocol.EXTRA_PROTOCOL, ProbeProtocol.VERSION)
                .putExtra(ProbeProtocol.EXTRA_SOURCE, apkPath)
                .putExtra(ProbeProtocol.EXTRA_UPDATED_AT, updatedAt)
                .putExtra(ProbeProtocol.EXTRA_TOKEN, token)
            val extras = Bundle().apply {
                putBinder(ProbeProtocol.EXTRA_BINDER, service.asBinder())
            }
            intent.putExtras(extras)

            val activityManagerClass = Class.forName("android.app.ActivityManager")
            val getService = activityManagerClass.getMethod("getService")
            val am = getService.invoke(null)
            val broadcastIntent = am.javaClass.methods.firstOrNull {
                it.name == "broadcastIntentWithFeature" || it.name == "broadcastIntent"
            }
            if (broadcastIntent != null && broadcastIntent.parameterCount == 13) {
                broadcastIntent.invoke(
                    am,
                    null,
                    null,
                    intent,
                    null,
                    null,
                    0,
                    null,
                    null,
                    arrayOf(ProbeProtocol.SENDER_PERMISSION),
                    -1,
                    null,
                    false,
                    false,
                    0,
                )
            }
        }
    }
}
