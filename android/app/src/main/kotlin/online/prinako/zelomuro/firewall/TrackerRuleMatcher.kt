package online.prinako.zelomuro.firewall

import java.util.ArrayDeque
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/**
 * Pure-Kotlin offline tracker rule matcher and explainable alert ring buffer.
 *
 * - Exact + label-boundary subdomain match (`domain == rule || domain.endsWith(".$rule")`).
 * - Preserves previous rules if a replacement JSON document is malformed.
 * - Zero Android imports so all logic runs directly in JVM unit tests.
 */
class TrackerRuleMatcher(private val maxAlerts: Int = 200) {
    data class TrackerRule(
        val domain: String,
        val category: String,
    )

    data class AlertEntry(
        val id: String,
        val timestampMs: Long,
        val domain: String,
        val matchedRule: String,
        val category: String,
        val attribution: PolicyEngine.AttributionKind,
        val packageName: String?,
        val appLabel: String?,
        val sharedPackages: List<String>,
        val overridden: Boolean,
    )

    @Volatile
    private var rules: Map<String, TrackerRule> = emptyMap()

    private val allowOverrides = ConcurrentHashMap.newKeySet<String>()
    private val enabled = AtomicBoolean(true)
    private val blockedCounter = AtomicLong(0L)
    private val alertLock = Any()
    private val alerts = ArrayDeque<AlertEntry>(maxAlerts)

    fun isEnabled(): Boolean = enabled.get()

    fun setEnabled(value: Boolean) {
        enabled.set(value)
    }

    fun bundledRuleCount(): Int = rules.size

    fun blockedTrackerCount(): Long = blockedCounter.get()

    fun getAllowOverrides(): List<String> = allowOverrides.sorted()

    fun restoreAllowOverrides(domains: Collection<String>) {
        allowOverrides.clear()
        for (raw in domains) {
            val domain = normalize(raw)
            if (domain.isNotEmpty()) {
                allowOverrides.add(domain)
            }
        }
    }

    fun resetAll() {
        enabled.set(true)
        blockedCounter.set(0L)
        allowOverrides.clear()
        synchronized(alertLock) {
            alerts.clear()
        }
    }

    /**
     * Loads rules from JSON without external JSON libraries (keeps pure JVM tests
     * independent of org.json stubs on Android). Preserves previous rules on error.
     *
     * Returns true if parsing succeeded and rules were replaced.
     */
    fun loadFromJson(json: String): Boolean {
        val trimmed = json.trim()
        if (!trimmed.startsWith("{") || !trimmed.endsWith("}")) {
            return false
        }
        val schemaMatch = SCHEMA_REGEX.find(trimmed) ?: return false
        val version = schemaMatch.groupValues[1].toIntOrNull() ?: return false
        if (version != 1) return false

        val rulesBlockMatch = RULES_BLOCK_REGEX.find(trimmed) ?: return false
        val entries = RULE_ENTRY_REGEX.findAll(rulesBlockMatch.groupValues[1]).toList()
        if (entries.isEmpty()) return false

        val parsed = LinkedHashMap<String, TrackerRule>()
        for (match in entries) {
            val domain = match.groupValues[1].trim().lowercase().trimEnd('.')
            val category = match.groupValues[2].trim()
            if (domain.isEmpty() || !DOMAIN_REGEX.matches(domain) || category.isEmpty()) {
                return false
            }
            parsed[domain] = TrackerRule(domain = domain, category = category)
        }
        if (parsed.isEmpty()) return false
        rules = parsed
        return true
    }

    /**
     * Returns the matched [TrackerRule] if tracker blocking is enabled, the domain
     * matches a bundled rule on a label boundary, and the user has not allowed it.
     */
    fun matchDomain(rawDomain: String): TrackerRule? {
        if (!enabled.get()) return null
        val domain = normalize(rawDomain)
        if (domain.isEmpty()) return null
        if (isOverridden(domain)) return null

        val currentRules = rules
        var candidate = domain
        while (candidate.isNotEmpty()) {
            currentRules[candidate]?.let { return it }
            val dot = candidate.indexOf('.')
            if (dot < 0 || dot + 1 >= candidate.length) break
            candidate = candidate.substring(dot + 1)
        }
        return null
    }

    fun allowDomain(rawDomain: String) {
        val domain = normalize(rawDomain)
        if (domain.isEmpty()) return
        allowOverrides.add(domain)
        synchronized(alertLock) {
            val updated = alerts.map { entry ->
                if (entry.domain == domain || entry.matchedRule == domain) {
                    entry.copy(overridden = true)
                } else {
                    entry
                }
            }
            alerts.clear()
            alerts.addAll(updated)
        }
    }

    fun removeDomainOverride(rawDomain: String) {
        val domain = normalize(rawDomain)
        if (domain.isEmpty()) return
        allowOverrides.remove(domain)
        synchronized(alertLock) {
            val updated = alerts.map { entry ->
                if (entry.domain == domain || entry.matchedRule == domain) {
                    entry.copy(overridden = false)
                } else {
                    entry
                }
            }
            alerts.clear()
            alerts.addAll(updated)
        }
    }

    fun recordBlockedAlert(
        timestampMs: Long,
        rawDomain: String,
        rule: TrackerRule,
        attribution: PolicyEngine.AttributionKind,
        packageName: String?,
        appLabel: String?,
        sharedPackages: List<String>,
    ) {
        blockedCounter.incrementAndGet()
        val domain = normalize(rawDomain)
        val entry = AlertEntry(
            id = UUID.randomUUID().toString(),
            timestampMs = timestampMs,
            domain = domain,
            matchedRule = rule.domain,
            category = rule.category,
            attribution = attribution,
            packageName = packageName,
            appLabel = appLabel,
            sharedPackages = sharedPackages,
            overridden = isOverridden(domain),
        )
        synchronized(alertLock) {
            while (alerts.size >= maxAlerts) {
                alerts.removeFirst()
            }
            alerts.addLast(entry)
        }
    }

    fun getAlerts(limit: Int = maxAlerts): List<AlertEntry> {
        synchronized(alertLock) {
            val max = limit.coerceIn(0, maxAlerts)
            if (max == 0 || alerts.isEmpty()) return emptyList()
            return alerts.toList().asReversed().take(max)
        }
    }

    fun clearAlerts() {
        synchronized(alertLock) {
            alerts.clear()
        }
    }

    private fun isOverridden(domain: String): Boolean {
        var candidate = domain
        while (candidate.isNotEmpty()) {
            if (allowOverrides.contains(candidate)) return true
            val dot = candidate.indexOf('.')
            if (dot < 0 || dot + 1 >= candidate.length) break
            candidate = candidate.substring(dot + 1)
        }
        return false
    }

    private fun normalize(raw: String): String = raw.trim().lowercase().trimEnd('.')

    companion object {
        private val SCHEMA_REGEX = Regex(""""schemaVersion"\s*:\s*(\d+)""")
        private val RULES_BLOCK_REGEX = Regex(""""rules"\s*:\s*\[([\s\S]*)\]""")
        private val RULE_ENTRY_REGEX =
            Regex("""\{\s*"domain"\s*:\s*"([^"]+)"\s*,\s*"category"\s*:\s*"([^"]+)"\s*\}""")
        private val DOMAIN_REGEX = Regex("""^[a-z0-9-]+(\.[a-z0-9-]+)+$""")
    }
}
