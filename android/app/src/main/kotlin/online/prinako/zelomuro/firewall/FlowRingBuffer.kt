package online.prinako.zelomuro.firewall

import java.util.ArrayDeque

/**
 * Pure-Kotlin, bounded, optional in-memory ring buffer for flow metadata.
 *
 * Disabled by default: when [isEnabled] is false, [record] stores nothing.
 * Stores metadata only (never packet payloads).
 */
class FlowRingBuffer(private val capacity: Int = 500) {
    data class FlowEntry(
        val timestampMs: Long,
        val attribution: PolicyEngine.AttributionKind,
        val packageName: String?,
        val appLabel: String?,
        val sharedPackages: List<String>,
        val destinationIp: String,
        val destinationPort: Int,
        val protocol: String,
        val domain: String?,
        val bytesOut: Long,
        val bytesIn: Long,
        val action: PolicyEngine.DecisionAction,
        val reason: String,
    )

    private val lock = Any()
    private val deque = ArrayDeque<FlowEntry>(capacity)

    @Volatile
    private var enabled: Boolean = false

    val isEnabled: Boolean get() = enabled

    fun setEnabled(value: Boolean) {
        synchronized(lock) {
            enabled = value
        }
    }

    fun record(entry: FlowEntry) {
        synchronized(lock) {
            if (!enabled) return
            while (deque.size >= capacity) {
                deque.removeFirst()
            }
            deque.addLast(entry)
        }
    }

    fun snapshot(limit: Int = capacity): List<FlowEntry> {
        synchronized(lock) {
            val maxItems = limit.coerceIn(0, capacity)
            if (maxItems == 0 || deque.isEmpty()) return emptyList()
            val all = deque.toList()
            // Return newest-first.
            return all.asReversed().take(maxItems)
        }
    }

    fun clear() {
        synchronized(lock) {
            deque.clear()
        }
    }

    fun size(): Int {
        synchronized(lock) {
            return deque.size
        }
    }
}
