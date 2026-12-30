package online.prinako.zelomuro.firewall

/**
 * Pure-Kotlin read-only DNS question QNAME extractor (UDP/53).
 *
 * Enforces strict bounds checks and compression-pointer loop guards.
 * Never persists raw packet payloads.
 */
object DnsNameParser {
    private const val DNS_HEADER_LENGTH = 12
    private const val MAX_JUMPS = 16
    private const val MAX_DOMAIN_LENGTH = 253

    fun extractQueryDomain(buffer: ByteArray, offset: Int, length: Int): String? {
        if (length < DNS_HEADER_LENGTH + 5) return null
        val end = offset + length
        if (offset < 0 || end > buffer.size) return null

        val qdCount = ((buffer[offset + 4].toInt() and 0xFF) shl 8) or
            (buffer[offset + 5].toInt() and 0xFF)
        if (qdCount < 1) return null

        val sb = StringBuilder()
        var pos = offset + DNS_HEADER_LENGTH
        var jumps = 0

        while (pos < end) {
            val len = buffer[pos].toInt() and 0xFF
            if (len == 0) {
                return if (sb.isEmpty()) null else sb.toString().lowercase()
            }
            if ((len and 0xC0) == 0xC0) {
                if (pos + 1 >= end) return null
                jumps += 1
                if (jumps > MAX_JUMPS) return null
                val pointer = ((len and 0x3F) shl 8) or (buffer[pos + 1].toInt() and 0xFF)
                val target = offset + pointer
                if (target < offset || target >= end) return null
                pos = target
                continue
            }
            if ((len and 0xC0) != 0) {
                return null
            }
            pos += 1
            if (pos + len > end) return null
            if (sb.isNotEmpty()) {
                if (sb.length + 1 > MAX_DOMAIN_LENGTH) return null
                sb.append('.')
            }
            if (sb.length + len > MAX_DOMAIN_LENGTH) return null
            for (i in 0 until len) {
                val c = buffer[pos + i].toInt() and 0xFF
                if (c < 0x20 || c > 0x7E) return null
                sb.append(c.toChar())
            }
            pos += len
        }
        return null
    }

    /**
     * Synthesizes a minimal DNS REFUSED response (QR=1, RA=1, RCODE=5) mirroring
     * the original query header/question so blocked tracker lookups fail fast.
     */
    fun buildDnsRefusedResponse(buffer: ByteArray, offset: Int, length: Int): ByteArray? {
        if (length < DNS_HEADER_LENGTH) return null
        if (offset < 0 || offset + length > buffer.size) return null

        val response = buffer.copyOfRange(offset, offset + length)
        // Byte 2: set QR=1 (response), preserve OPCODE & RD.
        response[2] = ((response[2].toInt() and 0x79) or 0x80).toByte()
        // Byte 3: set RA=1, RCODE=5 (REFUSED).
        response[3] = 0x85.toByte()
        // Zero answer, authority, and additional record counts.
        for (i in 6..11) {
            response[i] = 0
        }
        return response
    }
}
