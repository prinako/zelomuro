package online.prinako.zelomuro.firewall

import android.net.VpnService
import java.io.Closeable
import java.net.InetAddress
import java.net.InetSocketAddress
import java.nio.ByteBuffer
import java.nio.channels.SelectionKey
import java.nio.channels.Selector
import java.nio.channels.SocketChannel
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/**
 * Lightweight non-blocking NIO TCP proxy over [VpnService.protect]ed sockets.
 *
 * Bridges TUN TCP segments to real upstream TCP streams without TLS interception
 * or payload storage. Enforces session caps and idle timeouts.
 */
class TcpForwarder(
    private val vpnService: VpnService,
    private val policyEngine: PolicyEngine,
    private val writeToTun: (ByteArray) -> Unit,
    private val maxSessions: Int = 128,
    private val idleTimeoutMs: Long = 60_000L,
) : Closeable {

    private data class SessionKey(
        val srcAddress: InetAddress,
        val srcPort: Int,
        val dstAddress: InetAddress,
        val dstPort: Int,
    )

    private enum class TcpState {
        CONNECTING,
        SYN_ACK_SENT,
        ESTABLISHED,
        FIN_SENT,
        CLOSED,
    }

    private class TcpSession(
        val key: SessionKey,
        val channel: SocketChannel,
        var state: TcpState,
        var mySeq: Long,
        var clientNextSeq: Long,
        @Volatile var lastActiveMs: Long,
    )

    private val running = AtomicBoolean(true)
    private val selector: Selector = Selector.open()
    private val sessions = ConcurrentHashMap<SessionKey, TcpSession>()
    private val isnSeed = AtomicLong(100_000L)
    private val readBuffer: ByteBuffer = ByteBuffer.allocate(16 * 1024)

    private val selectorThread = Thread(::runSelectorLoop, "zelomuro-tcp-fwd").apply {
        isDaemon = true
        start()
    }

    fun hasSession(packet: PacketParser.ParsedPacket): Boolean {
        val key = SessionKey(packet.srcAddress, packet.srcPort, packet.dstAddress, packet.dstPort)
        return sessions.containsKey(key)
    }

    fun handlePacket(packet: PacketParser.ParsedPacket, raw: ByteArray) {
        if (!running.get()) return
        val key = SessionKey(packet.srcAddress, packet.srcPort, packet.dstAddress, packet.dstPort)
        val now = System.currentTimeMillis()

        if (packet.isRst) {
            closeSession(key, sendRst = false)
            return
        }

        if (packet.isSyn) {
            val existing = sessions[key]
            if (existing != null) {
                existing.lastActiveMs = now
                return
            }
            if (sessions.size >= maxSessions) {
                evictOldestSession()
            }
            openSession(key, packet, now)
            return
        }

        val session = sessions[key] ?: run {
            if (!packet.isRst) {
                writeToTun(PacketParser.buildTcpRst(packet))
            }
            return
        }
        session.lastActiveMs = now

        synchronized(session) {
            if (session.state == TcpState.SYN_ACK_SENT && packet.isAck) {
                session.state = TcpState.ESTABLISHED
            }

            if (packet.payloadLength > 0 && session.channel.isConnected) {
                val payload = ByteBuffer.wrap(raw, packet.payloadOffset, packet.payloadLength)
                try {
                    while (payload.hasRemaining()) {
                        session.channel.write(payload)
                    }
                    session.clientNextSeq = (packet.tcpSeq + packet.payloadLength) and 0xFFFFFFFFL
                    sendControlPacket(session, PacketParser.TCP_FLAG_ACK)
                } catch (_: Throwable) {
                    closeSession(key, sendRst = true)
                    return
                }
            }

            if (packet.isFin) {
                session.clientNextSeq = (packet.tcpSeq + packet.payloadLength + 1) and 0xFFFFFFFFL
                sendControlPacket(session, PacketParser.TCP_FLAG_ACK)
                if (session.state != TcpState.FIN_SENT) {
                    session.state = TcpState.FIN_SENT
                    sendControlPacket(session, PacketParser.TCP_FLAG_FIN or PacketParser.TCP_FLAG_ACK)
                    session.mySeq = (session.mySeq + 1) and 0xFFFFFFFFL
                }
                closeSession(key, sendRst = false)
            }
        }
    }

    private fun openSession(key: SessionKey, syn: PacketParser.ParsedPacket, now: Long) {
        var channel: SocketChannel? = null
        try {
            channel = SocketChannel.open()
            channel.configureBlocking(false)
            if (!vpnService.protect(channel.socket())) {
                channel.close()
                writeToTun(PacketParser.buildTcpRst(syn))
                return
            }
            val initialSeq = isnSeed.addAndGet(64_000L) and 0xFFFFFFFFL
            val session = TcpSession(
                key = key,
                channel = channel,
                state = TcpState.CONNECTING,
                mySeq = initialSeq,
                clientNextSeq = (syn.tcpSeq + 1) and 0xFFFFFFFFL,
                lastActiveMs = now,
            )
            sessions[key] = session

            val connected = channel.connect(InetSocketAddress(key.dstAddress, key.dstPort))
            if (connected) {
                onConnected(session)
            } else {
                synchronized(selector) {
                    selector.wakeup()
                    channel.register(selector, SelectionKey.OP_CONNECT, session)
                }
            }
        } catch (_: Throwable) {
            try {
                channel?.close()
            } catch (_: Throwable) {
            }
            sessions.remove(key)
            writeToTun(PacketParser.buildTcpRst(syn))
        }
    }

    private fun runSelectorLoop() {
        while (running.get()) {
            try {
                val ready = selector.select(2_000L)
                if (!running.get()) break
                if (ready > 0) {
                    val iter = selector.selectedKeys().iterator()
                    while (iter.hasNext()) {
                        val selKey = iter.next()
                        iter.remove()
                        if (!selKey.isValid) continue
                        val session = selKey.attachment() as? TcpSession ?: continue
                        if (selKey.isConnectable) {
                            handleConnectable(selKey, session)
                        } else if (selKey.isReadable) {
                            handleReadable(session)
                        }
                    }
                }
                cleanupIdleSessions()
            } catch (_: Throwable) {
                if (!running.get()) break
            }
        }
    }

    private fun handleConnectable(selKey: SelectionKey, session: TcpSession) {
        try {
            if (session.channel.finishConnect()) {
                selKey.interestOps(SelectionKey.OP_READ)
                onConnected(session)
            }
        } catch (_: Throwable) {
            closeSession(session.key, sendRst = true)
        }
    }

    private fun onConnected(session: TcpSession) {
        synchronized(session) {
            session.state = TcpState.SYN_ACK_SENT
            session.lastActiveMs = System.currentTimeMillis()
            sendControlPacket(session, PacketParser.TCP_FLAG_SYN or PacketParser.TCP_FLAG_ACK)
            session.mySeq = (session.mySeq + 1) and 0xFFFFFFFFL
        }
        if (session.channel.keyFor(selector) == null) {
            synchronized(selector) {
                selector.wakeup()
                session.channel.register(selector, SelectionKey.OP_READ, session)
            }
        }
    }

    private fun handleReadable(session: TcpSession) {
        if (session.state == TcpState.CLOSED) return
        readBuffer.clear()
        val read = try {
            session.channel.read(readBuffer)
        } catch (_: Throwable) {
            closeSession(session.key, sendRst = true)
            return
        }
        if (read == -1) {
            synchronized(session) {
                if (session.state != TcpState.FIN_SENT && session.state != TcpState.CLOSED) {
                    session.state = TcpState.FIN_SENT
                    sendControlPacket(session, PacketParser.TCP_FLAG_FIN or PacketParser.TCP_FLAG_ACK)
                    session.mySeq = (session.mySeq + 1) and 0xFFFFFFFFL
                }
            }
            closeSession(session.key, sendRst = false)
            return
        }
        if (read == 0) return

        session.lastActiveMs = System.currentTimeMillis()
        readBuffer.flip()
        val mtuPayload = 1360
        while (readBuffer.hasRemaining()) {
            val chunkSize = readBuffer.remaining().coerceAtMost(mtuPayload)
            val chunk = ByteArray(chunkSize)
            readBuffer.get(chunk)
            synchronized(session) {
                val pkt = PacketParser.buildTcpPacket(
                    srcAddress = session.key.dstAddress,
                    dstAddress = session.key.srcAddress,
                    srcPort = session.key.dstPort,
                    dstPort = session.key.srcPort,
                    seq = session.mySeq,
                    ack = session.clientNextSeq,
                    flags = PacketParser.TCP_FLAG_PSH or PacketParser.TCP_FLAG_ACK,
                    payload = chunk,
                    payloadLength = chunkSize,
                )
                session.mySeq = (session.mySeq + chunkSize) and 0xFFFFFFFFL
                policyEngine.recordBytesIn(pkt.size.toLong())
                writeToTun(pkt)
            }
        }
    }

    private fun sendControlPacket(session: TcpSession, flags: Int) {
        val pkt = PacketParser.buildTcpPacket(
            srcAddress = session.key.dstAddress,
            dstAddress = session.key.srcAddress,
            srcPort = session.key.dstPort,
            dstPort = session.key.srcPort,
            seq = session.mySeq,
            ack = session.clientNextSeq,
            flags = flags,
        )
        writeToTun(pkt)
    }

    private fun cleanupIdleSessions() {
        val cutoff = System.currentTimeMillis() - idleTimeoutMs
        val expired = sessions.entries.filter { it.value.lastActiveMs < cutoff }.map { it.key }
        expired.forEach { closeSession(it, sendRst = false) }
    }

    private fun evictOldestSession() {
        val oldest = sessions.entries.minByOrNull { it.value.lastActiveMs }?.key ?: return
        closeSession(oldest, sendRst = false)
    }

    private fun closeSession(key: SessionKey, sendRst: Boolean) {
        val removed = sessions.remove(key) ?: return
        synchronized(removed) {
            if (sendRst) {
                try {
                    sendControlPacket(removed, PacketParser.TCP_FLAG_RST or PacketParser.TCP_FLAG_ACK)
                } catch (_: Throwable) {
                }
            }
            removed.state = TcpState.CLOSED
            try {
                removed.channel.close()
            } catch (_: Throwable) {
            }
        }
    }

    override fun close() {
        if (!running.compareAndSet(true, false)) return
        sessions.keys.toList().forEach { closeSession(it, sendRst = false) }
        try {
            selector.wakeup()
            selector.close()
        } catch (_: Throwable) {
        }
        selectorThread.join(500)
    }
}
