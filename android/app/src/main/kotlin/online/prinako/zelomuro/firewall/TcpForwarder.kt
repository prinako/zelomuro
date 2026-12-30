package online.prinako.zelomuro.firewall

import android.net.VpnService
import java.io.Closeable
import java.net.InetAddress
import java.net.InetSocketAddress
import java.nio.ByteBuffer
import java.nio.channels.SelectionKey
import java.nio.channels.Selector
import java.nio.channels.SocketChannel
import java.util.ArrayDeque
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/**
 * Lightweight non-blocking NIO TCP proxy over [VpnService.protect]ed sockets.
 *
 * Bridges TUN TCP segments to real upstream TCP streams without TLS interception
 * or payload storage. Uses selector-thread-only key operations, bounded
 * `OP_WRITE` backpressure queues, session caps, and idle timeouts.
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
        val pendingWrites: ArrayDeque<ByteBuffer> = ArrayDeque(),
        var pendingBytes: Int = 0,
        var clientFinPending: Boolean = false,
    )

    private val running = AtomicBoolean(true)
    private val selector: Selector = Selector.open()
    private val pendingSelectorOps = ConcurrentLinkedQueue<() -> Unit>()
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

        var shouldCloseRst = false
        var shouldCloseClean = false
        var enableWriteInterest = false

        synchronized(session) {
            if (session.state == TcpState.CLOSED) return
            if (session.state == TcpState.SYN_ACK_SENT && packet.isAck) {
                session.state = TcpState.ESTABLISHED
            }

            if (packet.payloadLength > 0) {
                val len = packet.payloadLength
                if (session.pendingBytes + len > MAX_PENDING_WRITE_BYTES) {
                    shouldCloseRst = true
                } else {
                    val copy = raw.copyOfRange(packet.payloadOffset, packet.payloadOffset + len)
                    session.pendingWrites.addLast(ByteBuffer.wrap(copy))
                    session.pendingBytes += len
                    session.clientNextSeq = (packet.tcpSeq + len) and 0xFFFFFFFFL
                    if (session.state != TcpState.CONNECTING) {
                        sendControlPacket(session, PacketParser.TCP_FLAG_ACK)
                        enableWriteInterest = true
                    }
                }
            }

            if (!shouldCloseRst && packet.isFin) {
                session.clientNextSeq = (packet.tcpSeq + packet.payloadLength + 1) and 0xFFFFFFFFL
                sendControlPacket(session, PacketParser.TCP_FLAG_ACK)
                if (session.pendingWrites.isNotEmpty()) {
                    session.clientFinPending = true
                } else {
                    if (session.state != TcpState.FIN_SENT) {
                        session.state = TcpState.FIN_SENT
                        sendControlPacket(
                            session,
                            PacketParser.TCP_FLAG_FIN or PacketParser.TCP_FLAG_ACK,
                        )
                        session.mySeq = (session.mySeq + 1) and 0xFFFFFFFFL
                    }
                    shouldCloseClean = true
                }
            }
        }

        if (shouldCloseRst) {
            closeSession(key, sendRst = true)
            return
        }
        if (shouldCloseClean) {
            closeSession(key, sendRst = false)
            return
        }
        if (enableWriteInterest) {
            enqueueSelectorOp {
                if (session.state == TcpState.CLOSED || !session.channel.isOpen) return@enqueueSelectorOp
                val existingKey = session.channel.keyFor(selector)
                if (existingKey != null && existingKey.isValid && session.state != TcpState.CONNECTING) {
                    val ops = existingKey.interestOps()
                    if ((ops and SelectionKey.OP_WRITE) == 0) {
                        existingKey.interestOps(ops or SelectionKey.OP_WRITE)
                    }
                }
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
                enqueueSelectorOp {
                    if (session.state != TcpState.CLOSED && session.channel.isOpen) {
                        onConnected(session, existingKey = null)
                    }
                }
            } else {
                enqueueSelectorOp {
                    if (session.state != TcpState.CLOSED && session.channel.isOpen) {
                        session.channel.register(selector, SelectionKey.OP_CONNECT, session)
                    }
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

    private fun enqueueSelectorOp(op: () -> Unit) {
        if (!running.get()) return
        pendingSelectorOps.add(op)
        try {
            selector.wakeup()
        } catch (_: Throwable) {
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
                        val session = selKey.attachment() as? TcpSession ?: continue
                        if (selKey.isConnectable) {
                            handleConnectable(selKey, session)
                        } else {
                            if (selKey.isValid && selKey.isWritable) {
                                handleWritable(selKey, session)
                            }
                            if (selKey.isValid && selKey.isReadable) {
                                handleReadable(session)
                            }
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
                onConnected(session, selKey)
            }
        } catch (_: Throwable) {
            closeSession(session.key, sendRst = true)
        }
    }

    private fun onConnected(session: TcpSession, existingKey: SelectionKey?) {
        val wantWrite: Boolean
        synchronized(session) {
            if (session.state == TcpState.CLOSED) return
            session.state = TcpState.SYN_ACK_SENT
            session.lastActiveMs = System.currentTimeMillis()
            sendControlPacket(session, PacketParser.TCP_FLAG_SYN or PacketParser.TCP_FLAG_ACK)
            session.mySeq = (session.mySeq + 1) and 0xFFFFFFFFL
            wantWrite = session.pendingWrites.isNotEmpty()
        }
        val ops = if (wantWrite) {
            SelectionKey.OP_READ or SelectionKey.OP_WRITE
        } else {
            SelectionKey.OP_READ
        }
        if (existingKey != null && existingKey.isValid) {
            existingKey.interestOps(ops)
        } else if (session.channel.keyFor(selector) == null && session.channel.isOpen) {
            session.channel.register(selector, ops, session)
        }
    }

    private fun handleWritable(selKey: SelectionKey, session: TcpSession) {
        var shouldCloseRst = false
        var shouldCloseClean = false
        var queueEmpty = false

        synchronized(session) {
            if (session.state == TcpState.CLOSED || !session.channel.isConnected) return
            try {
                while (session.pendingWrites.isNotEmpty()) {
                    val buf = session.pendingWrites.peekFirst() ?: break
                    val before = buf.remaining()
                    val written = session.channel.write(buf)
                    if (written > 0) {
                        session.pendingBytes = (session.pendingBytes - (before - buf.remaining()))
                            .coerceAtLeast(0)
                        session.lastActiveMs = System.currentTimeMillis()
                    }
                    if (buf.hasRemaining()) {
                        break
                    }
                    session.pendingWrites.removeFirst()
                }
                queueEmpty = session.pendingWrites.isEmpty()
                if (queueEmpty && session.clientFinPending) {
                    if (session.state != TcpState.FIN_SENT) {
                        session.state = TcpState.FIN_SENT
                        sendControlPacket(
                            session,
                            PacketParser.TCP_FLAG_FIN or PacketParser.TCP_FLAG_ACK,
                        )
                        session.mySeq = (session.mySeq + 1) and 0xFFFFFFFFL
                    }
                    shouldCloseClean = true
                }
            } catch (_: Throwable) {
                shouldCloseRst = true
            }
        }

        if (shouldCloseRst) {
            closeSession(session.key, sendRst = true)
            return
        }
        if (shouldCloseClean) {
            closeSession(session.key, sendRst = false)
            return
        }
        if (queueEmpty && selKey.isValid) {
            selKey.interestOps(selKey.interestOps() and SelectionKey.OP_WRITE.inv())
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
            removed.pendingWrites.clear()
            removed.pendingBytes = 0
            removed.state = TcpState.CLOSED
            try {
                removed.channel.close()
            } catch (_: Throwable) {
            }
        }
    }

    override fun close() {
        if (!running.compareAndSet(true, false)) return
        pendingSelectorOps.clear()
        sessions.keys.toList().forEach { closeSession(it, sendRst = false) }
        try {
            selector.wakeup()
            selector.close()
        } catch (_: Throwable) {
        }
        selectorThread.join(500)
    }

    companion object {
        private const val MAX_PENDING_WRITE_BYTES = 64 * 1024
    }
}
