package online.prinako.zelomuro.firewall

import java.util.ArrayDeque

/**
 * Pure-Kotlin tracker for intervals when local VPN monitoring was inactive.
 * Never reconstructs events before monitoring began.
 */
class MonitoringGapTracker(private val capacity: Int = 100) {
    data class GapEntry(
        val startedAtMs: Long,
        val endedAtMs: Long?,
        val reason: String,
    )

    private val lock = Any()
    private val gaps = ArrayDeque<GapEntry>(capacity)

    fun startGap(timestampMs: Long, reason: String) {
        synchronized(lock) {
            val last = gaps.peekLast()
            if (last != null && last.endedAtMs == null) {
                return
            }
            while (gaps.size >= capacity) {
                gaps.removeFirst()
            }
            gaps.addLast(GapEntry(startedAtMs = timestampMs, endedAtMs = null, reason = reason))
        }
    }

    fun closeOpenGap(timestampMs: Long) {
        synchronized(lock) {
            val last = gaps.pollLast() ?: return
            if (last.endedAtMs == null) {
                gaps.addLast(last.copy(endedAtMs = timestampMs.coerceAtLeast(last.startedAtMs)))
            } else {
                gaps.addLast(last)
            }
        }
    }

    fun snapshot(limit: Int = capacity): List<GapEntry> {
        synchronized(lock) {
            val max = limit.coerceIn(0, capacity)
            if (max == 0 || gaps.isEmpty()) return emptyList()
            return gaps.toList().asReversed().take(max)
        }
    }

    fun clear() {
        synchronized(lock) {
            gaps.clear()
        }
    }
}
