package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class MonitoringGapTrackerTest {
    @Test
    fun recordsAndClosesGapsInReverseChronologicalOrder() {
        val tracker = MonitoringGapTracker(capacity = 5)
        tracker.startGap(1000L, "vpn_stopped")
        assertNull(tracker.snapshot().first().endedAtMs)

        tracker.closeOpenGap(2500L)
        assertEquals(2500L, tracker.snapshot().first().endedAtMs)

        tracker.startGap(4000L, "vpn_revoked")
        assertEquals(listOf("vpn_revoked", "vpn_stopped"), tracker.snapshot().map { it.reason })
    }

    @Test
    fun respectsCapacityLimit() {
        val tracker = MonitoringGapTracker(capacity = 2)
        tracker.startGap(1L, "r1")
        tracker.closeOpenGap(2L)
        tracker.startGap(3L, "r2")
        tracker.closeOpenGap(4L)
        tracker.startGap(5L, "r3")

        assertEquals(listOf("r3", "r2"), tracker.snapshot().map { it.reason })
    }
}
