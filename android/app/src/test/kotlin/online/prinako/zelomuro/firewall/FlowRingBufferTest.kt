package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Test

class FlowRingBufferTest {
    private fun entry(port: Int) = FlowRingBuffer.FlowEntry(
        timestampMs = port.toLong(),
        attribution = PolicyEngine.AttributionKind.APP,
        packageName = "example.app",
        appLabel = "Example",
        sharedPackages = emptyList(),
        destinationIp = "198.51.100.1",
        destinationPort = port,
        protocol = "TCP",
        domain = null,
        bytesOut = 60L,
        bytesIn = 0L,
        action = PolicyEngine.DecisionAction.ALLOW,
        reason = "default_allow",
    )

    @Test
    fun disabledByDefaultAndStoresNothing() {
        val buffer = FlowRingBuffer(capacity = 5)
        buffer.record(entry(443))
        assertEquals(0, buffer.size())
    }

    @Test
    fun evictsOldestWhenOverCapacityAndClears() {
        val buffer = FlowRingBuffer(capacity = 3)
        buffer.setEnabled(true)
        buffer.record(entry(1))
        buffer.record(entry(2))
        buffer.record(entry(3))
        buffer.record(entry(4))

        val snap = buffer.snapshot()
        assertEquals(listOf(4, 3, 2), snap.map { it.destinationPort })

        buffer.clear()
        assertEquals(0, buffer.size())
    }
}
