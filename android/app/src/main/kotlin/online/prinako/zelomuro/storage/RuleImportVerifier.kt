package online.prinako.zelomuro.storage

import java.security.KeyFactory
import java.security.PublicKey
import java.security.Signature
import java.security.spec.X509EncodedKeySpec
import java.util.Base64
import online.prinako.zelomuro.firewall.TrackerRuleMatcher

/**
 * Pure-Kotlin offline SHA256withECDSA (P-256) verifier for user-selected
 * local rule bundles. Never mutates active rules on failure.
 */
class RuleImportVerifier(
    private val trustedPublicKeySpkiBase64: String = DEFAULT_TRUSTED_PUBKEY_BASE64,
) {
    data class VerifiedBundle(
        val status: RuleImportStatus,
        val listId: String? = null,
        val ruleCount: Int = 0,
        val normalizedJson: String? = null,
        val errorDetail: String? = null,
    )

    fun verifyAndValidate(rawBytes: ByteArray): VerifiedBundle {
        if (rawBytes.isEmpty()) {
            return VerifiedBundle(RuleImportStatus.INVALID_FORMAT, errorDetail = "empty_file")
        }
        if (rawBytes.size > MAX_FILE_BYTES) {
            return VerifiedBundle(RuleImportStatus.FILE_TOO_LARGE, errorDetail = "exceeds_512kb")
        }

        val text = try {
            String(rawBytes, Charsets.UTF_8).trim()
        } catch (_: Throwable) {
            return VerifiedBundle(RuleImportStatus.INVALID_FORMAT, errorDetail = "invalid_utf8")
        }

        val listId = LIST_ID_REGEX.find(text)?.groupValues?.get(1)?.trim()
        val updatedDate = UPDATED_DATE_REGEX.find(text)?.groupValues?.get(1)?.trim()
        val signatureB64 = SIGNATURE_REGEX.find(text)?.groupValues?.get(1)?.trim()

        if (listId.isNullOrEmpty() || updatedDate.isNullOrEmpty()) {
            return VerifiedBundle(RuleImportStatus.INVALID_FORMAT, errorDetail = "missing_metadata")
        }
        if (signatureB64.isNullOrEmpty()) {
            return VerifiedBundle(RuleImportStatus.INVALID_SIGNATURE, errorDetail = "missing_signature")
        }

        // Validate schema & rule domains using a throwaway matcher (never touches live state).
        val probe = TrackerRuleMatcher()
        if (!probe.loadFromJson(text)) {
            return VerifiedBundle(RuleImportStatus.INVALID_FORMAT, errorDetail = "invalid_rule_schema")
        }

        val rulesBlock = RULES_BLOCK_REGEX.find(text)?.groupValues?.get(1)
            ?: return VerifiedBundle(RuleImportStatus.INVALID_FORMAT, errorDetail = "missing_rules_block")
        val pairs = RULE_ENTRY_REGEX.findAll(rulesBlock)
            .map { it.groupValues[1].trim().lowercase().trimEnd('.') to it.groupValues[2].trim() }
            .sortedBy { it.first }
            .toList()
        if (pairs.isEmpty()) {
            return VerifiedBundle(RuleImportStatus.INVALID_FORMAT, errorDetail = "empty_rules")
        }

        val canonical = buildCanonicalPayload(listId, updatedDate, pairs)
        val validSig = verifyEcdsaSignature(canonical, signatureB64)
        if (!validSig) {
            return VerifiedBundle(
                status = RuleImportStatus.INVALID_SIGNATURE,
                errorDetail = "signature_mismatch",
            )
        }

        return VerifiedBundle(
            status = RuleImportStatus.IMPORTED,
            listId = listId,
            ruleCount = pairs.size,
            normalizedJson = text,
        )
    }

    private fun verifyEcdsaSignature(payload: ByteArray, signatureBase64: String): Boolean {
        return try {
            val keyBytes = Base64.getDecoder().decode(trustedPublicKeySpkiBase64)
            val sigBytes = Base64.getDecoder().decode(signatureBase64)
            val publicKey: PublicKey = KeyFactory.getInstance("EC")
                .generatePublic(X509EncodedKeySpec(keyBytes))
            val verifier = Signature.getInstance("SHA256withECDSA")
            verifier.initVerify(publicKey)
            verifier.update(payload)
            verifier.verify(sigBytes)
        } catch (_: Throwable) {
            false
        }
    }

    companion object {
        const val MAX_FILE_BYTES = 512 * 1024

        // Placeholder release trust anchor (no private key committed in repo).
        // Replace with the owner's offline P-256 SPKI release signing key before
        // distributing external signed rule packs.
        const val DEFAULT_TRUSTED_PUBKEY_BASE64 =
            "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEV3x3mL7wY6c8k6uE2z7eE7gR3v3k9F1w2x3y4z5A6B7C8D9E0F1G2H3I4J5K6L7M8N9O0P1Q2R3S4T5U6V7W8X9Y=="

        private val LIST_ID_REGEX = Regex(""""listId"\s*:\s*"([^"]+)"""")
        private val UPDATED_DATE_REGEX = Regex(""""updatedDate"\s*:\s*"([^"]+)"""")
        private val SIGNATURE_REGEX = Regex(""""signature"\s*:\s*"([^"]+)"""")
        private val RULES_BLOCK_REGEX = Regex(""""rules"\s*:\s*\[([\s\S]*)\]""")
        private val RULE_ENTRY_REGEX =
            Regex("""\{\s*"domain"\s*:\s*"([^"]+)"\s*,\s*"category"\s*:\s*"([^"]+)"\s*\}""")

        fun buildCanonicalPayload(
            listId: String,
            updatedDate: String,
            sortedRules: List<Pair<String, String>>,
        ): ByteArray {
            val joined = sortedRules.joinToString(";") { "${it.first}:${it.second}" }
            return "$listId|$updatedDate|$joined".toByteArray(Charsets.UTF_8)
        }
    }
}
