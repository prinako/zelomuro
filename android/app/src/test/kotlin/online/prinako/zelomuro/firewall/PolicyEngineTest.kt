package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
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
    fun preservesRuleAcrossLegitimateUpdateAndClearsOnUninstallOrBindingChange() {
        val engine = PolicyEngine()
        engine.setRule(
            packageName = "example.app",
            action = PolicyEngine.DecisionAction.BLOCK,
            uid = 10300,
            firstInstallTime = 1_700_000_000_000L,
        )

        // Same UID and firstInstallTime => legitimate update preserves rule.
        assertFalse(
            engine.onPackageUpdated(
                packageName = "example.app",
                uid = 10300,
                firstInstallTime = 1_700_000_000_000L,
            ),
        )
        assertEquals(1, engine.getRules().size)

        // Changed firstInstallTime => reinstall invalidates rule.
        assertTrue(
            engine.onPackageUpdated(
                packageName = "example.app",
                uid = 10300,
                firstInstallTime = 1_700_000_999_000L,
            ),
        )
        assertTrue(engine.getRules().isEmpty())

        engine.setRule("example.uninstall", PolicyEngine.DecisionAction.BLOCK, uid = 10301, firstInstallTime = 5L)
        assertTrue(engine.onPackageUninstalled("example.uninstall"))
        assertTrue(engine.getRules().isEmpty())
        assertFalse(engine.onPackageUninstalled("example.nonexistent"))
    }

    @Test
    fun separatesForwardedBlockedReceivedAndUnidentifiedCounters() {
        val engine = PolicyEngine()
        val unknown = engine.evaluate(
            attributionKind = PolicyEngine.AttributionKind.UNKNOWN,
            packageName = null,
            uid = null,
            firstInstallTime = null,
        )
        assertEquals(PolicyEngine.DecisionAction.ALLOW, unknown.action)
        assertEquals("unknown_uid_allowed", unknown.reason)

        engine.recordAllowed(100L, unidentified = true)
        engine.recordBlocked(40L, unidentified = false)
        engine.recordBlocked(25L, unidentified = true)
        engine.recordBytesIn(250L)

        assertEquals(1L, engine.allowedCount)
        assertEquals(2L, engine.blockedCount)
        assertEquals(100L, engine.bytesOut)
        assertEquals(65L, engine.bytesBlocked)
        assertEquals(250L, engine.bytesIn)
        assertEquals(2L, engine.unidentifiedCount)

        engine.setRule("example.wipe", PolicyEngine.DecisionAction.BLOCK)
        engine.clearAll()
        assertTrue(engine.getRules().isEmpty())
        assertEquals(0L, engine.allowedCount)
        assertEquals(0L, engine.blockedCount)
        assertEquals(0L, engine.bytesOut)
        assertEquals(0L, engine.bytesBlocked)
        assertEquals(0L, engine.bytesIn)
        assertEquals(0L, engine.unidentifiedCount)
    }
}
