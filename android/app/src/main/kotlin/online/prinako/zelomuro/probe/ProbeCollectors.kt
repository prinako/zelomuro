// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.probe

import java.io.File
import java.io.FileWriter
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import online.prinako.zelomuro.nativebridge.ZelomuroNative
import org.json.JSONArray
import org.json.JSONObject

/**
 * Daemon collectors inside the UID-2000 shell probe process.
 * Delegates all heavy parsing (`/proc/net`, `am_proc_start`, `dumpsys media_projection`)
 * to Rust (`zelomuro-probe-engine` via [ZelomuroNative]) and writes sequenced JSONL events
 * to `<dataDir>/events-1.jsonl` for [ProbeService.readEvents].
 */
internal class ProbeCollectors(
    private val dataDir: File,
    private val stopping: AtomicBoolean,
) {
    private val seq = AtomicLong(1L)
    private val spoolLock = Any()
    private val spoolFile = File(dataDir, "events-1.jsonl")
    private val threads = mutableListOf<Thread>()

    fun start() {
        threads += startDaemon("probe-proc-net") { pollProcNetLoop() }
        threads += startDaemon("probe-media-proj") { pollMediaProjectionLoop() }
        threads += startDaemon("probe-event-log") { watchEventLogLoop() }
    }

    fun stop() {
        threads.forEach { it.interrupt() }
        threads.forEach { runCatching { it.join(1_000L) } }
        threads.clear()
    }

    private fun startDaemon(name: String, block: () -> Unit): Thread =
        Thread(block, name).apply {
            isDaemon = true
            start()
        }

    private fun appendEvent(kind: String, payload: JSONObject) {
        synchronized(spoolLock) {
            runCatching {
                val obj = JSONObject(payload.toString())
                    .put("seq", seq.getAndIncrement())
                    .put("kind", kind)
                FileWriter(spoolFile, true).use { w ->
                    w.write(obj.toString())
                    w.write("\n")
                }
            }
        }
    }

    private fun pollProcNetLoop() {
        val tables = listOf(
            "/proc/net/tcp" to "tcp",
            "/proc/net/tcp6" to "tcp",
            "/proc/net/udp" to "udp",
            "/proc/net/udp6" to "udp",
        )
        while (!stopping.get()) {
            val now = System.currentTimeMillis()
            for ((path, proto) in tables) {
                if (stopping.get()) return
                val f = File(path)
                if (!f.exists() || !f.canRead()) continue
                val text = runCatching { f.readText() }.getOrNull() ?: continue
                if (!ZelomuroNative.isLoaded) continue
                val json = ZelomuroNative.parseProcNetJson(text, proto) ?: continue
                val arr = runCatching { JSONArray(json) }.getOrNull() ?: continue
                for (i in 0 until arr.length()) {
                    val sock = arr.optJSONObject(i) ?: continue
                    sock.put("t", now)
                    appendEvent("connection", sock)
                }
            }
            sleepSafely(5_000L)
        }
    }

    private fun pollMediaProjectionLoop() {
        while (!stopping.get()) {
            if (ZelomuroNative.isLoaded) {
                val out = runCatching {
                    val proc = ProcessBuilder("dumpsys", "-t", "1", "media_projection")
                        .redirectErrorStream(true)
                        .start()
                    val done = proc.waitFor(3_000L, TimeUnit.MILLISECONDS)
                    if (!done) {
                        proc.destroyForcibly()
                        ""
                    } else {
                        proc.inputStream.bufferedReader().use { it.readText() }
                    }
                }.getOrDefault("")
                if (out.isNotEmpty()) {
                    val pkgsJson = ZelomuroNative.parseMediaProjectionJson(out) ?: "[]"
                    val pkgs = runCatching { JSONArray(pkgsJson) }.getOrNull()
                    if (pkgs != null && pkgs.length() > 0) {
                        appendEvent(
                            "screen_capture",
                            JSONObject()
                                .put("t", System.currentTimeMillis())
                                .put("packages", pkgs),
                        )
                    }
                }
            }
            sleepSafely(5_000L)
        }
    }

    private fun watchEventLogLoop() {
        val cmd = listOf("logcat", "-b", "events", "-v", "epoch", "-T", "1", "am_proc_start:I", "*:S")
        while (!stopping.get()) {
            runCatching {
                val proc = ProcessBuilder(cmd).redirectErrorStream(true).start()
                try {
                    proc.inputStream.bufferedReader().useLines { lines ->
                        for (line in lines) {
                            if (stopping.get()) break
                            if (!ZelomuroNative.isLoaded) continue
                            val parsed = ZelomuroNative.parseAmProcStartJson(line) ?: continue
                            val obj = runCatching { JSONObject(parsed) }.getOrNull() ?: continue
                            appendEvent("proc_start", obj)
                        }
                    }
                } finally {
                    proc.destroy()
                }
            }
            sleepSafely(15_000L)
        }
    }

    private fun sleepSafely(ms: Long) {
        try {
            Thread.sleep(ms)
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        }
    }
}
