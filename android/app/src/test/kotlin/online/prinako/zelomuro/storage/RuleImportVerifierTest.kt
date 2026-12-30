package online.prinako.zelomuro.storage

import java.security.KeyPairGenerator
import java.security.Signature
import java.util.Base64
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class RuleImportVerifierTest {
    private fun generateKeyPair() = KeyPairGenerator.getInstance("EC").apply {
        initialize(256)
    }.generateKeyPair()

    private fun sign(
        privateKey: java.security.PrivateKey,
        listId: String,
        updatedDate: String,
        rules: List<Pair<String, String>>,
    ): String {
        val canonical = RuleImportVerifier.buildCanonicalPayload(
            listId,
            updatedDate,
            rules.sortedBy { it.first },
        )
        val sig = Signature.getInstance("SHA256withECDSA")
        sig.initSign(privateKey)
        sig.update(canonical)
        return Base64.getEncoder().encodeToString(sig.sign())
    }

    @Test
    fun acceptsValidSignedBundleAndRejectsTamperedOrInvalidFiles() {
        val kp = generateKeyPair()
        val pubB64 = Base64.getEncoder().encodeToString(kp.public.encoded)
        val verifier = RuleImportVerifier(trustedPublicKeySpkiBase64 = pubB64)

        val rules = listOf(
            "ads.example" to "advertising",
            "tracker.example" to "analytics",
        )
        val signature = sign(kp.private, "custom-v1", "2026-12-30", rules)
        val validJson = """
            {
              "schemaVersion": 1,
              "listId": "custom-v1",
              "updatedDate": "2026-12-30",
              "signature": "$signature",
              "rules": [
                { "domain": "ads.example", "category": "advertising" },
                { "domain": "tracker.example", "category": "analytics" }
              ]
            }
        """.trimIndent()

        val ok = verifier.verifyAndValidate(validJson.toByteArray(Charsets.UTF_8))
        assertEquals(RuleImportStatus.IMPORTED, ok.status)
        assertEquals(2, ok.ruleCount)
        assertEquals("custom-v1", ok.listId)
        assertNotNull(ok.normalizedJson)

        // Tamper a domain after signing -> INVALID_SIGNATURE.
        val tampered = validJson.replace("ads.example", "evil.example")
        val badSig = verifier.verifyAndValidate(tampered.toByteArray(Charsets.UTF_8))
        assertEquals(RuleImportStatus.INVALID_SIGNATURE, badSig.status)
        assertNull(badSig.normalizedJson)

        // Malformed JSON -> INVALID_FORMAT.
        val badFmt = verifier.verifyAndValidate("{ broken".toByteArray(Charsets.UTF_8))
        assertEquals(RuleImportStatus.INVALID_FORMAT, badFmt.status)

        // Oversized file -> FILE_TOO_LARGE.
        val huge = ByteArray(RuleImportVerifier.MAX_FILE_BYTES + 1) { 'a'.code.toByte() }
        assertEquals(RuleImportStatus.FILE_TOO_LARGE, verifier.verifyAndValidate(huge).status)
    }
}
