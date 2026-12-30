package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class FirewallStateSerializerTest {
    @Test
    fun roundTripsBoundRulesFlagsAndOverrides() {
        val original = FirewallStateSerializer.PersistedFirewallState(
            rules = listOf(
                PolicyEngine.BoundRule(
                    packageName = "example.chat",
                    action = PolicyEngine.DecisionAction.BLOCK,
                    uid = 10123,
                    firstInstallTime = 1_700_000_000_000L,
                ),
                PolicyEngine.BoundRule(
                    packageName = "example.nullmeta",
                    action = PolicyEngine.DecisionAction.BLOCK,
                    uid = null,
                    firstInstallTime = null,
                ),
            ),
            trackerBlockingEnabled = false,
            flowLoggingEnabled = true,
            allowedDomainOverrides = listOf("api.tracker.example", "cdn.metrics.example"),
        )

        val encoded = FirewallStateSerializer.serialize(original)
        val decoded = FirewallStateSerializer.deserialize(encoded)
        assertNotNull(decoded)
        assertEquals(2, decoded!!.rules.size)
        assertEquals("example.chat", decoded.rules[0].packageName)
        assertEquals(PolicyEngine.DecisionAction.BLOCK, decoded.rules[0].action)
        assertEquals(10123, decoded.rules[0].uid)
        assertEquals(1_700_000_000_000L, decoded.rules[0].firstInstallTime)
        assertNull(decoded.rules[1].uid)
        assertNull(decoded.rules[1].firstInstallTime)
        assertFalse(decoded.trackerBlockingEnabled)
        assertTrue(decoded.flowLoggingEnabled)
        assertEquals(listOf("api.tracker.example", "cdn.metrics.example"), decoded.allowedDomainOverrides)
    }

    @Test
    fun rejectsMalformedOrUnsupportedSchema() {
        assertNull(FirewallStateSerializer.deserialize(""))
        assertNull(FirewallStateSerializer.deserialize("{ broken"))
        assertNull(
            FirewallStateSerializer.deserialize(
                """{"schemaVersion":2,"trackerBlockingEnabled":true,"flowLoggingEnabled":false,"allowedDomainOverrides":[],"rules":[]}""",
            ),
        )
        assertNull(
            FirewallStateSerializer.deserialize(
                """{"schemaVersion":1,"trackerBlockingEnabled":true,"flowLoggingEnabled":false,"allowedDomainOverrides":[],"rules":[{"packageName":"a.b","action":"INVALID","uid":null,"firstInstallTime":null}]}""",
            ),
        )
    }
}
