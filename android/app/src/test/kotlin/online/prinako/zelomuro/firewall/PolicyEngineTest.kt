package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class PolicyEngineTest {
    @Test
    fun blocksMatchingAppAndAllowsAfterReset() {
        val engine = PolicyEngine()
        engine.setRule(
            packageName = "example.chat",
            action = PolicyEngine.DecisionAction.BLOCK,
            uid = 10123,
            firstInstallTime = 1_700_000_000_000L,
        )
        val blocked = engine.evaluate(
            attributionKind = PolicyEngine.AttributionKind.APP,
            packageName = "example.chat",
            uid = 10123,
            firstInstallTime = 1_700_000_000_000L,
        )
        assertEquals(PolicyEngine.DecisionAction.BLOCK, blocked.action)

        engine.setRule("example.chat", PolicyEngine.DecisionAction.ALLOW)
        val allowed = engine.evaluate(
            attributionKind = PolicyEngine.AttributionKind.APP,
            packageName = "example.chat",
            uid = 10123,
            firstInstallTime = 1_700_000_000_000L,
        )
        assertEquals(PolicyEngine.DecisionAction.ALLOW, allowed.action)
    }

    @Test
    fun invalidatesRuleOnUidReuseOrReinstall() {
        val engine = PolicyEngine()
        engine.setRule(
            packageName = "example.reinstalled",
            action = PolicyEngine.DecisionAction.BLOCK,
            uid = 10200,
            firstInstallTime = 100L,
        )
        val afterReinstall = engine.evaluate(
            attributionKind = PolicyEngine.AttributionKind.APP,
            packageName = "example.reinstalled",
            uid = 10200,
            firstInstallTime = 200L,
        )
        assertEquals(PolicyEngine.DecisionAction.ALLOW, afterReinstall.action)
        assertEquals("rule_invalidated_reinstall", afterReinstall.reason)
        assertTrue(engine.getRules().isEmpty())
    }

    @Test
    fun allowsUnknownUidByDefaultAndTracksCounters() {
        val engine = PolicyEngine()
        val unknown = engine.evaluate(
            attributionKind = PolicyEngine.AttributionKind.UNKNOWN,
            packageName = null,
            uid = null,
            firstInstallTime = null,
        )
        assertEquals(PolicyEngine.DecisionAction.ALLOW, unknown.action)
        assertEquals("unknown_uid_allowed", unknown.reason)

        engine.recordAllowed(100L)
        engine.recordBlocked(40L)
        engine.recordBytesIn(250L)
        assertEquals(1L, engine.allowedCount)
        assertEquals(1L, engine.blockedCount)
        assertEquals(140L, engine.bytesOut)
        assertEquals(250L, engine.bytesIn)
    }
}
