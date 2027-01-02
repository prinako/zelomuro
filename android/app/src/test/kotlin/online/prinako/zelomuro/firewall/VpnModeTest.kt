package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class VpnModeTest {
    @Test
    fun recordsAndClearsDnsObservationsWhenEnabled() {
        val buf = DnsLogBuffer(capacity = 2)
        buf.record(DnsObservation(1L, 1001, "a", "one.test", 1, 0, emptyList()))
        assertTrue(buf.snapshot().isEmpty()) // disabled by default

        buf.enabled = true
        buf.record(DnsObservation(1L, 1001, "a", "one.test", 1, 0, emptyList()))
        buf.record(DnsObservation(2L, 1001, "a", "two.test", 1, 0, emptyList()))
        buf.record(DnsObservation(3L, 1001, "a", "three.test", 1, 0, listOf("1.2.3.4")))
        val snap = buf.snapshot()
        assertEquals(2, snap.size)
        assertEquals("three.test", snap[0].domain)
        assertEquals("two.test", snap[1].domain)

        buf.clear()
        assertTrue(buf.snapshot().isEmpty())
    }
}
