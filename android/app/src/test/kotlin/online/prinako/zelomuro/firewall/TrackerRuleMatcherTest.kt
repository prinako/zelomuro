package online.prinako.zelomuro.firewall

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TrackerRuleMatcherTest {
    private val sampleJson = """
        {
          "schemaVersion": 1,
          "listId": "test-v1",
          "rules": [
            { "domain": "doubleclick.net", "category": "advertising" },
            { "domain": "tracker.example", "category": "test_rule" }
          ]
        }
    """.trimIndent()

    @Test
    fun matchesExactAndSubdomainOnLabelBoundaryOnly() {
        val matcher = TrackerRuleMatcher()
        assertTrue(matcher.loadFromJson(sampleJson))
        assertEquals(2, matcher.bundledRuleCount())

        assertNotNull(matcher.matchDomain("doubleclick.net"))
        assertNotNull(matcher.matchDomain("ads.sub.DOUBLECLICK.NET."))
        // Must NOT match partial label suffix.
        assertNull(matcher.matchDomain("notdoubleclick.net"))
        assertNull(matcher.matchDomain("example.org"))
    }

    @Test
    fun supportsAllowOverrideUndoAndReblock() {
        val matcher = TrackerRuleMatcher()
        assertTrue(matcher.loadFromJson(sampleJson))

        val rule = matcher.matchDomain("api.tracker.example")!!
        matcher.recordBlockedAlert(
            timestampMs = 1000L,
            rawDomain = "api.tracker.example",
            rule = rule,
            attribution = PolicyEngine.AttributionKind.APP,
            packageName = "example.app",
            appLabel = "Example App",
            sharedPackages = emptyList(),
        )
        assertEquals(1L, matcher.blockedTrackerCount())
        assertFalse(matcher.getAlerts().first().overridden)

        matcher.allowDomain("api.tracker.example")
        assertNull(matcher.matchDomain("api.tracker.example"))
        assertTrue(matcher.getAlerts().first().overridden)

        matcher.removeDomainOverride("api.tracker.example")
        assertNotNull(matcher.matchDomain("api.tracker.example"))
        assertFalse(matcher.getAlerts().first().overridden)
    }

    @Test
    fun preservesPreviousRulesWhenJsonIsMalformed() {
        val matcher = TrackerRuleMatcher()
        assertTrue(matcher.loadFromJson(sampleJson))
        assertFalse(matcher.loadFromJson("{ invalid json"))
        assertFalse(matcher.loadFromJson("""{"schemaVersion": 99, "rules": []}"""))
        assertEquals(2, matcher.bundledRuleCount())
        assertNotNull(matcher.matchDomain("tracker.example"))
    }

    @Test
    fun resetAllClearsAlertsOverridesCountersAndReenables() {
        val matcher = TrackerRuleMatcher()
        assertTrue(matcher.loadFromJson(sampleJson))
        val rule = matcher.matchDomain("tracker.example")!!
        matcher.recordBlockedAlert(
            timestampMs = 1000L,
            rawDomain = "tracker.example",
            rule = rule,
            attribution = PolicyEngine.AttributionKind.APP,
            packageName = "example.app",
            appLabel = "Example App",
            sharedPackages = emptyList(),
        )
        matcher.allowDomain("tracker.example")
        matcher.setEnabled(false)

        matcher.resetAll()
        assertTrue(matcher.isEnabled())
        assertEquals(0L, matcher.blockedTrackerCount())
        assertTrue(matcher.getAllowOverrides().isEmpty())
        assertTrue(matcher.getAlerts().isEmpty())
        assertNotNull(matcher.matchDomain("tracker.example"))
    }
}
