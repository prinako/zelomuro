package online.prinako.zelomuro.storage

import java.io.File
import java.nio.file.Files
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class EncryptedVaultTest {
    private class InMemoryKeyProvider : VaultKeyProvider {
        var key: ByteArray? = StorageCrypto.generateRandomKey()
        var deleted = false

        override fun getOrCreateDataKey(): ByteArray {
            return key ?: StorageCrypto.generateRandomKey().also { key = it }
        }

        override fun deleteKey() {
            key?.fill(0)
            key = null
            deleted = true
        }
    }

    @Test
    fun writesReadsDetectsCorruptionAndWipes() {
        val dir = Files.createTempDirectory("zelomuro_vault_test_").toFile()
        val kp = InMemoryKeyProvider()
        val vault = EncryptedVault(dir, kp)

        assertTrue(vault.writeString(EncryptedVault.FILE_PREFS, "v1|dark||true"))
        assertTrue(vault.writeString(EncryptedVault.FILE_HISTORY, "[]"))
        assertTrue(vault.writeString(EncryptedVault.FILE_FIREWALL, "{}"))
        assertTrue(vault.writeString(EncryptedVault.FILE_CUSTOM_RULES, "{}"))
        assertEquals("v1|dark||true", vault.readString(EncryptedVault.FILE_PREFS))
        assertTrue(vault.totalStorageBytes() > 0L)
        assertEquals(VaultHealth.OK, vault.health())

        // Corrupt stored ciphertext on disk.
        val f = File(dir, EncryptedVault.FILE_PREFS)
        val raw = f.readBytes()
        raw[raw.lastIndex] = (raw.last().toInt() xor 0xFF).toByte()
        f.writeBytes(raw)

        assertNull(vault.readString(EncryptedVault.FILE_PREFS))
        assertEquals(VaultHealth.CORRUPTED, vault.health())

        vault.wipeAll()
        assertTrue(kp.deleted)
        assertNull(vault.readString(EncryptedVault.FILE_PREFS))
        assertNull(vault.readString(EncryptedVault.FILE_HISTORY))
        assertNull(vault.readString(EncryptedVault.FILE_FIREWALL))
        assertNull(vault.readString(EncryptedVault.FILE_CUSTOM_RULES))
        assertEquals(0L, vault.totalStorageBytes())
        assertEquals(VaultHealth.OK, vault.health())
        dir.deleteRecursively()
    }
}
