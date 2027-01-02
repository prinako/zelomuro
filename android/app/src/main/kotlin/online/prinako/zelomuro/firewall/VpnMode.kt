package online.prinako.zelomuro.firewall

import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CopyOnWriteArraySet

/**
 * Operating mode for [ZelomuroVpnService].
 *
 * - [FULL_FIREWALL]: Routes all app traffic through Zelomuro's local filter (existing behavior)
 *   plus optional DNS domain logging.
 * - [DNS_ONLY]: Lightweight Jiumi-style DNS-only VPN routing only a private DNS sink IP
 *   so all non-DNS traffic travels direct to the network. Supports independent bypass list
 *   and auto-pauses when another VPN is active.
 */
enum class VpnMode {
    FULL_FIREWALL,
    DNS_ONLY,
}

/**
 * In-memory ring buffer of observed DNS domain queries (no raw packet payloads).
 */
data class DnsObservation(
    val timestampMs: Long,
    val uid: Int,
    val packageName: String?,
    val domain: String,
    val qtype: Int,
    val rcode: Int,
    val answers: List<String>,
)

class DnsLogBuffer(private val capacity: Int = 500) {
    private val entries = CopyOnWriteArrayList<DnsObservation>()
    val bypassPackages = CopyOnWriteArraySet<String>()

    @Volatile
    var enabled: Boolean = false

    fun record(obs: DnsObservation) {
        if (!enabled) return
        entries.add(obs)
        while (entries.size > capacity) {
            entries.removeAt(0)
        }
    }

    fun snapshot(): List<DnsObservation> = entries.toList().asReversed()

    fun clear() {
        entries.clear()
    }
}
