package online.prinako.zelomuro.firewall

import java.net.InetAddress

/**
 * Pure-Kotlin IPv4/IPv6 + TCP/UDP header parser and packet builder.
 * Contains zero Android framework imports so it is fully unit-testable on the JVM.
 */
object PacketParser {
    const val PROTO_TCP = 6
    const val PROTO_UDP = 17

    const val TCP_FLAG_FIN = 0x01
    const val TCP_FLAG_SYN = 0x02
    const val TCP_FLAG_RST = 0x04
    const val TCP_FLAG_PSH = 0x08
    const val TCP_FLAG_ACK = 0x10

    data class ParsedPacket(
        val version: Int,
        val protocol: Int,
        val ipHeaderLength: Int,
        val transportHeaderLength: Int,
        val totalLength: Int,
        val srcAddress: InetAddress,
        val dstAddress: InetAddress,
        val srcPort: Int,
        val dstPort: Int,
        val tcpSeq: Long = 0L,
        val tcpAck: Long = 0L,
        val tcpFlags: Int = 0,
        val tcpWindow: Int = 0,
        val payloadOffset: Int,
        val payloadLength: Int,
    ) {
        val isSyn: Boolean get() = protocol == PROTO_TCP && (tcpFlags and TCP_FLAG_SYN) != 0 && (tcpFlags and TCP_FLAG_ACK) == 0
        val isAck: Boolean get() = protocol == PROTO_TCP && (tcpFlags and TCP_FLAG_ACK) != 0
        val isFin: Boolean get() = protocol == PROTO_TCP && (tcpFlags and TCP_FLAG_FIN) != 0
        val isRst: Boolean get() = protocol == PROTO_TCP && (tcpFlags and TCP_FLAG_RST) != 0
        val protocolName: String
            get() = when (protocol) {
                PROTO_TCP -> "TCP"
                PROTO_UDP -> "UDP"
                else -> "IP/$protocol"
            }
    }

    fun parse(buffer: ByteArray, length: Int = buffer.size): ParsedPacket? {
        if (length < 20 || length > buffer.size) return null
        val version = (buffer[0].toInt() ushr 4) and 0x0F
        return when (version) {
            4 -> parseIpv4(buffer, length)
            6 -> parseIpv6(buffer, length)
            else -> null
        }
    }

    private fun parseIpv4(buffer: ByteArray, length: Int): ParsedPacket? {
        val ihl = (buffer[0].toInt() and 0x0F) * 4
        if (ihl < 20 || length < ihl) return null
        val declaredTotal = readU16(buffer, 2)
        val totalLength = if (declaredTotal in ihl..length) declaredTotal else length
        val protocol = buffer[9].toInt() and 0xFF
        // Ignore non-initial IPv4 fragments.
        val fragOffset = readU16(buffer, 6) and 0x1FFF
        if (fragOffset != 0) return null

        val src = InetAddress.getByAddress(buffer.copyOfRange(12, 16))
        val dst = InetAddress.getByAddress(buffer.copyOfRange(16, 20))
        return parseTransport(buffer, 4, protocol, ihl, totalLength, src, dst)
    }

    private fun parseIpv6(buffer: ByteArray, length: Int): ParsedPacket? {
        if (length < 40) return null
        val payloadLen = readU16(buffer, 4)
        val totalLength = (40 + payloadLen).coerceAtMost(length)
        var nextHeader = buffer[6].toInt() and 0xFF
        var offset = 40
        var hops = 0
        // Walk basic extension headers if present (hop-by-hop=0, routing=43, dst=60).
        while (hops < 4 && (nextHeader == 0 || nextHeader == 43 || nextHeader == 60)) {
            if (offset + 2 > totalLength) return null
            val extLen = ((buffer[offset + 1].toInt() and 0xFF) + 1) * 8
            if (offset + extLen > totalLength) return null
            nextHeader = buffer[offset].toInt() and 0xFF
            offset += extLen
            hops += 1
        }
        val src = InetAddress.getByAddress(buffer.copyOfRange(8, 24))
        val dst = InetAddress.getByAddress(buffer.copyOfRange(24, 40))
        return parseTransport(buffer, 6, nextHeader, offset, totalLength, src, dst)
    }

    private fun parseTransport(
        buffer: ByteArray,
        version: Int,
        protocol: Int,
        ipHeaderLen: Int,
        totalLength: Int,
        src: InetAddress,
        dst: InetAddress,
    ): ParsedPacket? {
        return when (protocol) {
            PROTO_UDP -> {
                if (totalLength < ipHeaderLen + 8) return null
                val srcPort = readU16(buffer, ipHeaderLen)
                val dstPort = readU16(buffer, ipHeaderLen + 2)
                val udpLen = readU16(buffer, ipHeaderLen + 4)
                val effectiveUdpLen = if (udpLen >= 8 && ipHeaderLen + udpLen <= totalLength) {
                    udpLen
                } else {
                    totalLength - ipHeaderLen
                }
                ParsedPacket(
                    version = version,
                    protocol = PROTO_UDP,
                    ipHeaderLength = ipHeaderLen,
                    transportHeaderLength = 8,
                    totalLength = ipHeaderLen + effectiveUdpLen,
                    srcAddress = src,
                    dstAddress = dst,
                    srcPort = srcPort,
                    dstPort = dstPort,
                    payloadOffset = ipHeaderLen + 8,
                    payloadLength = (effectiveUdpLen - 8).coerceAtLeast(0),
                )
            }
            PROTO_TCP -> {
                if (totalLength < ipHeaderLen + 20) return null
                val srcPort = readU16(buffer, ipHeaderLen)
                val dstPort = readU16(buffer, ipHeaderLen + 2)
                val seq = readU32(buffer, ipHeaderLen + 4)
                val ack = readU32(buffer, ipHeaderLen + 8)
                val dataOffset = ((buffer[ipHeaderLen + 12].toInt() ushr 4) and 0x0F) * 4
                if (dataOffset < 20 || totalLength < ipHeaderLen + dataOffset) return null
                val flags = buffer[ipHeaderLen + 13].toInt() and 0xFF
                val window = readU16(buffer, ipHeaderLen + 14)
                val payloadOffset = ipHeaderLen + dataOffset
                ParsedPacket(
                    version = version,
                    protocol = PROTO_TCP,
                    ipHeaderLength = ipHeaderLen,
                    transportHeaderLength = dataOffset,
                    totalLength = totalLength,
                    srcAddress = src,
                    dstAddress = dst,
                    srcPort = srcPort,
                    dstPort = dstPort,
                    tcpSeq = seq,
                    tcpAck = ack,
                    tcpFlags = flags,
                    tcpWindow = window,
                    payloadOffset = payloadOffset,
                    payloadLength = (totalLength - payloadOffset).coerceAtLeast(0),
                )
            }
            else -> null
        }
    }

    /**
     * Synthesizes a TCP RST (or RST+ACK) packet to send back to the TUN interface
     * in response to an incoming outbound TCP packet (e.g., when blocked by policy).
     */
    fun buildTcpRst(request: ParsedPacket): ByteArray {
        val hasAck = (request.tcpFlags and TCP_FLAG_ACK) != 0
        val seq = if (hasAck) request.tcpAck else 0L
        val ack = if (hasAck) {
            0L
        } else {
            val consumed = request.payloadLength +
                (if ((request.tcpFlags and TCP_FLAG_SYN) != 0) 1 else 0) +
                (if ((request.tcpFlags and TCP_FLAG_FIN) != 0) 1 else 0)
            (request.tcpSeq + consumed.coerceAtLeast(1)) and 0xFFFFFFFFL
        }
        val flags = if (hasAck) TCP_FLAG_RST else (TCP_FLAG_RST or TCP_FLAG_ACK)
        return buildTcpPacket(
            srcAddress = request.dstAddress,
            dstAddress = request.srcAddress,
            srcPort = request.dstPort,
            dstPort = request.srcPort,
            seq = seq,
            ack = ack,
            flags = flags,
            window = 0,
            payload = EMPTY_BYTES,
            payloadLength = 0,
        )
    }

    fun buildUdpPacket(
        srcAddress: InetAddress,
        dstAddress: InetAddress,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray,
        payloadLength: Int = payload.size,
    ): ByteArray {
        val isV4 = srcAddress.address.size == 4
        val ipHeaderLen = if (isV4) 20 else 40
        val udpLen = 8 + payloadLength
        val totalLen = ipHeaderLen + udpLen
        val out = ByteArray(totalLen)

        if (isV4) {
            writeIpv4Header(out, totalLen, PROTO_UDP, srcAddress.address, dstAddress.address)
        } else {
            writeIpv6Header(out, udpLen, PROTO_UDP, srcAddress.address, dstAddress.address)
        }

        writeU16(out, ipHeaderLen, srcPort)
        writeU16(out, ipHeaderLen + 2, dstPort)
        writeU16(out, ipHeaderLen + 4, udpLen)
        writeU16(out, ipHeaderLen + 6, 0)
        if (payloadLength > 0) {
            System.arraycopy(payload, 0, out, ipHeaderLen + 8, payloadLength)
        }

        val csum = transportChecksum(
            srcAddress.address,
            dstAddress.address,
            PROTO_UDP,
            out,
            ipHeaderLen,
            udpLen,
        )
        // RFC 768: checksum 0 for UDP means "no checksum" in IPv4; transmit as 0xFFFF.
        writeU16(out, ipHeaderLen + 6, if (csum == 0) 0xFFFF else csum)
        return out
    }

    fun buildTcpPacket(
        srcAddress: InetAddress,
        dstAddress: InetAddress,
        srcPort: Int,
        dstPort: Int,
        seq: Long,
        ack: Long,
        flags: Int,
        window: Int = 65535,
        payload: ByteArray = EMPTY_BYTES,
        payloadLength: Int = payload.size,
    ): ByteArray {
        val isV4 = srcAddress.address.size == 4
        val ipHeaderLen = if (isV4) 20 else 40
        val tcpHeaderLen = 20
        val tcpLen = tcpHeaderLen + payloadLength
        val totalLen = ipHeaderLen + tcpLen
        val out = ByteArray(totalLen)

        if (isV4) {
            writeIpv4Header(out, totalLen, PROTO_TCP, srcAddress.address, dstAddress.address)
        } else {
            writeIpv6Header(out, tcpLen, PROTO_TCP, srcAddress.address, dstAddress.address)
        }

        writeU16(out, ipHeaderLen, srcPort)
        writeU16(out, ipHeaderLen + 2, dstPort)
        writeU32(out, ipHeaderLen + 4, seq)
        writeU32(out, ipHeaderLen + 8, ack)
        out[ipHeaderLen + 12] = 0x50.toByte() // 5 * 4 = 20-byte header
        out[ipHeaderLen + 13] = (flags and 0xFF).toByte()
        writeU16(out, ipHeaderLen + 14, window)
        writeU16(out, ipHeaderLen + 16, 0)
        writeU16(out, ipHeaderLen + 18, 0)
        if (payloadLength > 0) {
            System.arraycopy(payload, 0, out, ipHeaderLen + tcpHeaderLen, payloadLength)
        }

        val csum = transportChecksum(
            srcAddress.address,
            dstAddress.address,
            PROTO_TCP,
            out,
            ipHeaderLen,
            tcpLen,
        )
        writeU16(out, ipHeaderLen + 16, csum)
        return out
    }

    private fun writeIpv4Header(
        out: ByteArray,
        totalLen: Int,
        protocol: Int,
        src: ByteArray,
        dst: ByteArray,
    ) {
        out[0] = 0x45.toByte() // IPv4, IHL=5 (20 bytes)
        out[1] = 0
        writeU16(out, 2, totalLen)
        writeU16(out, 4, 0)
        writeU16(out, 6, 0x4000) // Don't fragment
        out[8] = 64.toByte() // TTL
        out[9] = protocol.toByte()
        writeU16(out, 10, 0)
        System.arraycopy(src, 0, out, 12, 4)
        System.arraycopy(dst, 0, out, 16, 4)
        writeU16(out, 10, internetChecksum(out, 0, 20))
    }

    private fun writeIpv6Header(
        out: ByteArray,
        payloadLen: Int,
        nextHeader: Int,
        src: ByteArray,
        dst: ByteArray,
    ) {
        out[0] = 0x60.toByte() // IPv6
        out[1] = 0
        out[2] = 0
        out[3] = 0
        writeU16(out, 4, payloadLen)
        out[6] = nextHeader.toByte()
        out[7] = 64.toByte() // Hop limit
        System.arraycopy(src, 0, out, 8, 16)
        System.arraycopy(dst, 0, out, 24, 16)
    }

    fun internetChecksum(data: ByteArray, offset: Int, length: Int): Int {
        var sum = 0L
        var i = offset
        val end = offset + length
        while (i + 1 < end) {
            sum += readU16(data, i)
            i += 2
        }
        if (i < end) {
            sum += (data[i].toInt() and 0xFF) shl 8
        }
        return foldChecksum(sum)
    }

    fun transportChecksum(
        src: ByteArray,
        dst: ByteArray,
        protocol: Int,
        segment: ByteArray,
        offset: Int,
        length: Int,
    ): Int {
        var sum = 0L
        var i = 0
        while (i + 1 < src.size) {
            sum += readU16(src, i)
            i += 2
        }
        i = 0
        while (i + 1 < dst.size) {
            sum += readU16(dst, i)
            i += 2
        }
        if (src.size == 4) {
            sum += protocol and 0xFF
            sum += length and 0xFFFF
        } else {
            sum += (length ushr 16) and 0xFFFF
            sum += length and 0xFFFF
            sum += protocol and 0xFF
        }

        var pos = offset
        val end = offset + length
        while (pos + 1 < end) {
            sum += readU16(segment, pos)
            pos += 2
        }
        if (pos < end) {
            sum += (segment[pos].toInt() and 0xFF) shl 8
        }
        return foldChecksum(sum)
    }

    private fun foldChecksum(initialSum: Long): Int {
        var sum = initialSum
        while ((sum ushr 16) != 0L) {
            sum = (sum and 0xFFFFL) + (sum ushr 16)
        }
        return sum.inv().toInt() and 0xFFFF
    }

    fun readU16(buf: ByteArray, offset: Int): Int {
        return ((buf[offset].toInt() and 0xFF) shl 8) or (buf[offset + 1].toInt() and 0xFF)
    }

    fun readU32(buf: ByteArray, offset: Int): Long {
        return ((buf[offset].toLong() and 0xFFL) shl 24) or
            ((buf[offset + 1].toLong() and 0xFFL) shl 16) or
            ((buf[offset + 2].toLong() and 0xFFL) shl 8) or
            (buf[offset + 3].toLong() and 0xFFL)
    }

    fun writeU16(buf: ByteArray, offset: Int, value: Int) {
        buf[offset] = ((value ushr 8) and 0xFF).toByte()
        buf[offset + 1] = (value and 0xFF).toByte()
    }

    fun writeU32(buf: ByteArray, offset: Int, value: Long) {
        buf[offset] = ((value ushr 24) and 0xFFL).toByte()
        buf[offset + 1] = ((value ushr 16) and 0xFFL).toByte()
        buf[offset + 2] = ((value ushr 8) and 0xFFL).toByte()
        buf[offset + 3] = (value and 0xFFL).toByte()
    }

    private val EMPTY_BYTES = ByteArray(0)
}
