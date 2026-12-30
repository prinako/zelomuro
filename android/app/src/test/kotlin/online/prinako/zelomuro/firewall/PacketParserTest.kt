package online.prinako.zelomuro.firewall

import java.net.InetAddress
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PacketParserTest {
    @Test
    fun parsesAndBuildsIpv4UdpPacket() {
        val src = InetAddress.getByName("10.215.173.2")
        val dst = InetAddress.getByName("198.51.100.10")
        val payload = byteArrayOf(1, 2, 3, 4)

        val built = PacketParser.buildUdpPacket(src, dst, 54321, 53, payload)
        val parsed = PacketParser.parse(built)

        assertNotNull(parsed)
        parsed!!
        assertEquals(4, parsed.version)
        assertEquals(PacketParser.PROTO_UDP, parsed.protocol)
        assertEquals(src, parsed.srcAddress)
        assertEquals(dst, parsed.dstAddress)
        assertEquals(54321, parsed.srcPort)
        assertEquals(53, parsed.dstPort)
        assertEquals(4, parsed.payloadLength)
        // IPv4 header checksum validates to 0 when summed over header.
        assertEquals(0, PacketParser.internetChecksum(built, 0, 20))
    }

    @Test
    fun parsesAndBuildsIpv6TcpPacketAndRst() {
        val src = InetAddress.getByName("fd00:1:fd00:1:fd00:1:fd00:1")
        val dst = InetAddress.getByName("2001:db8::42")

        val syn = PacketParser.buildTcpPacket(
            srcAddress = src,
            dstAddress = dst,
            srcPort = 40000,
            dstPort = 443,
            seq = 1000L,
            ack = 0L,
            flags = PacketParser.TCP_FLAG_SYN,
        )
        val parsedSyn = PacketParser.parse(syn)
        assertNotNull(parsedSyn)
        parsedSyn!!
        assertEquals(6, parsedSyn.version)
        assertTrue(parsedSyn.isSyn)

        val rstBytes = PacketParser.buildTcpRst(parsedSyn)
        val parsedRst = PacketParser.parse(rstBytes)
        assertNotNull(parsedRst)
        parsedRst!!
        assertEquals(dst, parsedRst.srcAddress)
        assertEquals(src, parsedRst.dstAddress)
        assertEquals(443, parsedRst.srcPort)
        assertEquals(40000, parsedRst.dstPort)
        assertTrue(parsedRst.isRst)
        assertTrue(parsedRst.isAck)
        assertEquals(1001L, parsedRst.tcpAck)
    }

    @Test
    fun rejectsTruncatedAndUnknownVersionPackets() {
        assertNull(PacketParser.parse(ByteArray(10)))
        val badVersion = ByteArray(40)
        badVersion[0] = 0x35.toByte()
        assertNull(PacketParser.parse(badVersion))
        val truncatedIpv4 = ByteArray(24)
        truncatedIpv4[0] = 0x45.toByte()
        truncatedIpv4[9] = PacketParser.PROTO_TCP.toByte()
        assertNull(PacketParser.parse(truncatedIpv4))
    }
}
