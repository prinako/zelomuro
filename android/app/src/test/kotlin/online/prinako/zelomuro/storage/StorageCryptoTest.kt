package online.prinako.zelomuro.storage

import java.io.File
import javax.crypto.AEADBadTagException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class StorageCryptoTest {
    @Test
    fun roundTripsAesGcmAndRejectsTampering() {
        val key = StorageCrypto.generateRandomKey()
        val plaintext = "synthetic-sensitive-data".toByteArray(Charsets.UTF_8)
        val blob = StorageCrypto.encrypt(key, plaintext)

        val decrypted = StorageCrypto.decrypt(key, blob)
        assertArrayEquals(plaintext, decrypted)

        // Flip a bit in the ciphertext.
        val tampered = blob.copyOf()
        tampered[tampered.lastIndex] = (tampered.last().toInt() xor 0x01).toByte()
        var failed = false
        try {
            StorageCrypto.decrypt(key, tampered)
        } catch (_: AEADBadTagException) {
            failed = true
        }
        assertTrue(failed)
    }

    @Test
    fun rejectsWrongKey() {
        val k1 = StorageCrypto.generateRandomKey()
        val k2 = StorageCrypto.generateRandomKey()
        val blob = StorageCrypto.encrypt(k1, "secret".toByteArray())
        var failed = false
        try {
            StorageCrypto.decrypt(k2, blob)
        } catch (_: AEADBadTagException) {
            failed = true
        }
        assertTrue(failed)
    }

    @Test
    fun securelyDeletesFile() {
        val file = File.createTempFile("zelomuro_sec_", ".bin")
        file.writeBytes(ByteArray(128) { 0x42 })
        assertTrue(file.exists())
        assertTrue(StorageCrypto.secureDelete(file))
        assertFalse(file.exists())
    }
}
