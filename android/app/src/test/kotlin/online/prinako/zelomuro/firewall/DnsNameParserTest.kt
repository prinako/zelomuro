package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class DnsNameParserTest {
    private fun buildDnsQuery(vararg labels: String): ByteArray {
        val out = mutableListOf<Byte>()
        // 12-byte header with QDCOUNT = 1
        out.addAll(listOf(0, 1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0).map { it.toByte() })
        for (label in labels) {
            out.add(label.length.toByte())
            out.addAll(label.toByteArray(Charsets.US_ASCII).toList())
        }
        out.add(0) // root terminator
        out.addAll(listOf(0, 1, 0, 1).map { it.toByte() }) // QTYPE=A, QCLASS=IN
        return out.toByteArray()
    }

    @Test
    fun extractsStandardMultiLabelDomain() {
        val query = buildDnsQuery("Api", "Weather", "Example")
        assertEquals(
            "api.weather.example",
            DnsNameParser.extractQueryDomain(query, 0, query.size),
        )
    }

    @Test
    fun guardsAgainstCompressionPointerCycles() {
        val cyclic = byteArrayOf(
            0, 1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0,
            0xC0.toByte(), 0x0C, // pointer to self
            0, 1, 0, 1,
        )
        assertNull(DnsNameParser.extractQueryDomain(cyclic, 0, cyclic.size))
    }

    @Test
    fun rejectsMalformedOrShortPackets() {
        assertNull(DnsNameParser.extractQueryDomain(ByteArray(8), 0, 8))
        val badLen = byteArrayOf(
            0, 1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0,
            50, 'a'.code.toByte(), 'b'.code.toByte(), 0, 0, 1, 0, 1,
        )
        assertNull(DnsNameParser.extractQueryDomain(badLen, 0, badLen.size))
    }

    @Test
    fun buildsDnsRefusedResponse() {
        val query = buildDnsQuery("tracker", "example")
        val response = DnsNameParser.buildDnsRefusedResponse(query, 0, query.size)!!
        assertEquals(query.size, response.size)
        // QR bit (0x80) set in byte 2.
        assertEquals(0x80, response[2].toInt() and 0x80)
        // RA=1 and RCODE=5 (REFUSED) in byte 3.
        assertEquals(0x85, response[3].toInt() and 0xFF)
        assertNull(DnsNameParser.buildDnsRefusedResponse(ByteArray(4), 0, 4))
    }
}
