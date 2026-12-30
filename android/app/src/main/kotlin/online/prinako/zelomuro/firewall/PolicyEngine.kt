package online.prinako.zelomuro.firewall

import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicLong

/**
 * Pure-Kotlin, thread-safe in-memory per-app policy table and traffic counters.
 *
 * Rules bind to `(packageName, uid, firstInstallTime)` so a rule is invalidated
 * if an app is uninstalled and its UID is reused by another package or reinstall.
 */
class PolicyEngine {
    enum class DecisionAction {
        ALLOW,
        BLOCK,
    }

    data class BoundRule(
        val packageName: String,
        val action: DecisionAction,
        val uid: Int?,
        val firstInstallTime: Long?,
    )

    data class Decision(
        val action: DecisionAction,
        val reason: String,
    )

    private val rules = ConcurrentHashMap<String, BoundRule>()
    private val bytesInCounter = AtomicLong(0L)
    private val bytesOutCounter = AtomicLong(0L)
    private val blockedCounter = AtomicLong(0L)
    private val allowedCounter = AtomicLong(0L)

    fun setRule(
        packageName: String,
        action: DecisionAction,
        uid: Int? = null,
        firstInstallTime: Long? = null,
    ) {
        if (action == DecisionAction.ALLOW) {
            rules.remove(packageName)
        } else {
            rules[packageName] = BoundRule(
                packageName = packageName,
                action = action,
                uid = uid,
                firstInstallTime = firstInstallTime,
            )
        }
    }

    fun getRules(): List<BoundRule> = rules.values.toList()

    /**
     * Removes any rule bound to [packageName] when it is removed or replaced,
     * avoiding carrying deny rules across unrelated reinstalls or UID reuse.
     */
    fun onPackageChanged(packageName: String) {
        rules.remove(packageName)
    }

    fun evaluate(
        attributionKind: AttributionKind,
        packageName: String?,
        uid: Int?,
        firstInstallTime: Long?,
        sharedPackages: List<String> = emptyList(),
    ): Decision {
        return when (attributionKind) {
            AttributionKind.APP -> {
                if (packageName == null) {
                    Decision(DecisionAction.ALLOW, "unknown_uid_allowed")
                } else {
                    val rule = rules[packageName]
                    if (rule == null) {
                        Decision(DecisionAction.ALLOW, "default_allow")
                    } else if (!isBindingValid(rule, uid, firstInstallTime)) {
                        rules.remove(packageName)
                        Decision(DecisionAction.ALLOW, "rule_invalidated_reinstall")
                    } else {
                        Decision(rule.action, "user_rule_block")
                    }
                }
            }
            AttributionKind.SHARED_UID -> {
                val blocked = sharedPackages.firstOrNull { pkg ->
                    val rule = rules[pkg]
                    rule != null && rule.action == DecisionAction.BLOCK
                }
                if (blocked != null) {
                    Decision(DecisionAction.BLOCK, "shared_uid_rule_block")
                } else {
                    Decision(DecisionAction.ALLOW, "shared_uid_allowed")
                }
            }
            AttributionKind.UNKNOWN -> Decision(DecisionAction.ALLOW, "unknown_uid_allowed")
            AttributionKind.UNSUPPORTED_API -> Decision(DecisionAction.ALLOW, "api_attribution_limit")
        }
    }

    private fun isBindingValid(rule: BoundRule, uid: Int?, firstInstallTime: Long?): Boolean {
        if (rule.uid != null && uid != null && rule.uid != uid) return false
        if (rule.firstInstallTime != null &&
            firstInstallTime != null &&
            rule.firstInstallTime != firstInstallTime
        ) {
            return false
        }
        return true
    }

    fun recordAllowed(bytesOut: Long) {
        allowedCounter.incrementAndGet()
        if (bytesOut > 0) bytesOutCounter.addAndGet(bytesOut)
    }

    fun recordBlocked(bytesOut: Long) {
        blockedCounter.incrementAndGet()
        if (bytesOut > 0) bytesOutCounter.addAndGet(bytesOut)
    }

    fun recordBytesIn(bytes: Long) {
        if (bytes > 0) bytesInCounter.addAndGet(bytes)
    }

    fun recordBytesOut(bytes: Long) {
        if (bytes > 0) bytesOutCounter.addAndGet(bytes)
    }

    fun resetCounters() {
        bytesInCounter.set(0L)
        bytesOutCounter.set(0L)
        blockedCounter.set(0L)
        allowedCounter.set(0L)
    }

    val bytesIn: Long get() = bytesInCounter.get()
    val bytesOut: Long get() = bytesOutCounter.get()
    val blockedCount: Long get() = blockedCounter.get()
    val allowedCount: Long get() = allowedCounter.get()

    enum class AttributionKind {
        APP,
        SHARED_UID,
        UNKNOWN,
        UNSUPPORTED_API,
    }
}
