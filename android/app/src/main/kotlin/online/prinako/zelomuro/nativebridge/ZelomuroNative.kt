package online.prinako.zelomuro.nativebridge

/**
 * JNI bridge to the memory-safe Rust core library (`libzelomuro_core.so`).
 *
 * Designed so unit tests on the JVM gracefully detect `isLoaded == false` and fall back
 * cleanly when the Android NDK shared library is not present on the host classpath.
 */
object ZelomuroNative {
    @Volatile
    var isLoaded: Boolean = false
        private set

    init {
        isLoaded = try {
            System.loadLibrary("zelomuro_core")
            true
        } catch (_: UnsatisfiedLinkError) {
            false
        } catch (_: SecurityException) {
            false
        }
    }

    @JvmStatic external fun nativeVersion(): String?

    // zelomuro-net
    @JvmStatic external fun parseIpPacketJson(packet: ByteArray): String?
    @JvmStatic external fun parseDnsQuestionName(dnsPayload: ByteArray): String?
    @JvmStatic external fun parseDnsMessageJson(dnsPayload: ByteArray): String?
    @JvmStatic external fun buildDnsRefused(dnsQuery: ByteArray): ByteArray
    @JvmStatic external fun loadTrackerRulesJson(json: String): Int
    @JvmStatic external fun matchTrackerDomainJson(domain: String): String?

    // zelomuro-probe-engine
    @JvmStatic external fun parseProcNetJson(table: String, proto: String): String?
    @JvmStatic external fun parsePerfettoBinderJson(traceBytes: ByteArray, watermarkNs: Long): String?
    @JvmStatic external fun parsePerfettoPacketsJson(traceBytes: ByteArray, watermarkNs: Long): String?
    @JvmStatic external fun parseAppOpsDiscreteJson(dump: String): String?
    @JvmStatic external fun parseAppOpsHistoryJson(dump: String): String?
    @JvmStatic external fun parseMediaProjectionJson(dump: String): String?
    @JvmStatic external fun parseAmProcStartJson(line: String): String?

    // zelomuro-adb
    @JvmStatic external fun encodeAdbPubKeyLine(modulusBe: ByteArray, exponent: Int, label: String): String?
    @JvmStatic external fun buildAdbFrame(cmd: Int, arg0: Int, arg1: Int, data: ByteArray): ByteArray
    @JvmStatic external fun validateAdbFrame(frame: ByteArray): Boolean
    @JvmStatic external fun validatePairingHeader(header: ByteArray): Boolean

    // zelomuro-analytics
    @JvmStatic external fun analyticsOpenEncrypted(encPath: String, keyBytes: ByteArray): Boolean
    @JvmStatic external fun analyticsSaveEncrypted(encPath: String, keyBytes: ByteArray): Boolean
    @JvmStatic external fun analyticsLoadRules(accessRulesJson: String, attentionRulesJson: String): Boolean
    @JvmStatic external fun analyticsOverviewJson(rangeId: Int, nowMs: Long): String?
    @JvmStatic external fun analyticsWipe(encPath: String): Boolean
    @JvmStatic external fun analyticsExportZip(outputPath: String, fromMs: Long, toMs: Long, filterUid: Int): Int

    fun safeDnsQuestionName(dnsPayload: ByteArray): String? =
        if (isLoaded) runCatching { parseDnsQuestionName(dnsPayload) }.getOrNull() else null

    fun safeDnsMessageJson(dnsPayload: ByteArray): String? =
        if (isLoaded) runCatching { parseDnsMessageJson(dnsPayload) }.getOrNull() else null

    fun safeBuildDnsRefused(dnsQuery: ByteArray): ByteArray? =
        if (isLoaded) runCatching { buildDnsRefused(dnsQuery) }.getOrNull()?.takeIf { it.isNotEmpty() } else null
}
