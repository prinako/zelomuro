package online.prinako.zelomuro.firewall

import android.net.VpnService
import java.io.Closeable
import java.net.InetAddress
import java.net.InetSocketAddress
import java.nio.ByteBuffer
import java.nio.channels.DatagramChannel
import java.nio.channels.SelectionKey
import java.nio.channels.Selector
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Non-blocking NIO UDP forwarder using [VpnService.protect] sockets.
 *
 * Performs selector registration exclusively on the selector thread, uses a
 * 4096-byte buffer so EDNS0 DNS responses are not truncated, and enforces
 * bounded session caps and idle timeouts.
 */
class UdpForwarder(
    private val vpnService: VpnService,
    private val policyEngine: PolicyEngine,
    private val writeToTun: (ByteArray) -> Unit,
    private val maxSessions: Int = 128,
    private val idleTimeoutMs: Long = 30_000L,
) : Closeable {

    private data class SessionKey(
        val srcAddress: InetAddress,
        val srcPort: Int,
        val dstAddress: InetAddress,
        val dstPort: Int,
    )

    private class UdpSession(
        val key: SessionKey,
        val channel: DatagramChannel,
        @Volatile var lastActiveMs: Long,
    )

    private val running = AtomicBoolean(true)
    private val selector: Selector = Selector.open()
    private val pendingSelectorOps = ConcurrentLinkedQueue<() -> Unit>()
    private val sessions = ConcurrentHashMap<SessionKey, UdpSession>()
    private val ioBuffer: ByteBuffer = ByteBuffer.allocate(4096)

    private val readerThread = Thread(::runSelectorLoop, "zelomuro-udp-fwd").apply {
        isDaemon = true
        start()
    }

    fun forward(packet: PacketParser.ParsedPacket, raw: ByteArray) {
        if (!running.get()) return
        val key = SessionKey(packet.srcAddress, packet.srcPort, packet.dstAddress, packet.dstPort)
        val now = System.currentTimeMillis()
        var session = sessions[key]
        if (session == null || !session.channel.isOpen) {
            if (sessions.size >= maxSessions) {
                evictOldestSession()
            }
            session = openSession(key, now) ?: return
            sessions[key] = session
        }
        session.lastActiveMs = now

        if (packet.payloadLength <= 0) return
        try {
            val payload = ByteBuffer.wrap(raw, packet.payloadOffset, packet.payloadLength)
            session.channel.send(payload, InetSocketAddress(packet.dstAddress, packet.dstPort))
        } catch (_: Throwable) {
            closeSession(key)
        }
    }

    private fun openSession(key: SessionKey, now: Long): UdpSession? {
        var channel: DatagramChannel? = null
        return try {
            channel = DatagramChannel.open()
            channel.configureBlocking(false)
            if (!vpnService.protect(channel.socket())) {
                channel.close()
                return null
            }
            channel.connect(InetSocketAddress(key.dstAddress, key.dstPort))
            val session = UdpSession(key, channel, now)
            pendingSelectorOps.add {
                if (running.get() && session.channel.isOpen) {
                    session.channel.register(selector, SelectionKey.OP_READ, session)
                }
            }
            selector.wakeup()
            session
        } catch (_: Throwable) {
            try {
                channel?.close()
            } catch (_: Throwable) {
            }
            null
        }
    }

    private fun drainSelectorOps() {
        while (true) {
            val op = pendingSelectorOps.poll() ?: break
            try {
                op()
            } catch (_: Throwable) {
            }
        }
    }

    private fun runSelectorLoop() {
        while (running.get()) {
            try {
                drainSelectorOps()
                val ready = selector.select(2_000L)
                if (!running.get()) break
                drainSelectorOps()
                if (ready > 0) {
                    val iter = selector.selectedKeys().iterator()
                    while (iter.hasNext()) {
                        val selKey = iter.next()
                        iter.remove()
                        if (!selKey.isValid) continue
                        if (selKey.isReadable) {
                            handleReadable(selKey)
                        }
                    }
                }
                cleanupIdleSessions()
            } catch (_: Throwable) {
                if (!running.get()) break
            }
        }
    }

    private fun handleReadable(selKey: SelectionKey) {
        val session = selKey.attachment() as? UdpSession ?: return
        ioBuffer.clear()
        val read = try {
            session.channel.read(ioBuffer)
        } catch (_: Throwable) {
            closeSession(session.key)
            return
        }
        if (read <= 0) return
        session.lastActiveMs = System.currentTimeMillis()
        val payload = ByteArray(read)
        ioBuffer.flip()
        ioBuffer.get(payload)

        val response = PacketParser.buildUdpPacket(
            srcAddress = session.key.dstAddress,
            dstAddress = session.key.srcAddress,
            srcPort = session.key.dstPort,
            dstPort = session.key.srcPort,
            payload = payload,
            payloadLength = read,
        )
        policyEngine.recordBytesIn(response.size.toLong())
        writeToTun(response)
    }

    private fun cleanupIdleSessions() {
        val cutoff = System.currentTimeMillis() - idleTimeoutMs
        val expired = sessions.entries.filter { it.value.lastActiveMs < cutoff }.map { it.key }
        expired.forEach(::closeSession)
    }

    private fun evictOldestSession() {
        val oldest = sessions.entries.minByOrNull { it.value.lastActiveMs }?.key ?: return
        closeSession(oldest)
    }

    private fun closeSession(key: SessionKey) {
        val removed = sessions.remove(key) ?: return
        try {
            removed.channel.close()
        } catch (_: Throwable) {
        }
    }

    override fun close() {
        if (!running.compareAndSet(true, false)) return
        pendingSelectorOps.clear()
        sessions.keys.toList().forEach(::closeSession)
        try {
            selector.wakeup()
            selector.close()
        } catch (_: Throwable) {
        }
        readerThread.join(500)
    }
}
