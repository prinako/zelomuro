package online.prinako.zelomuro.storage

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.io.File
import java.io.FileOutputStream
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

interface VaultKeyProvider {
    fun getOrCreateDataKey(): ByteArray
    fun deleteKey()
}

/**
 * Wraps a random 256-bit data encryption key (DEK) with a hardware-backed (where
 * supported) 256-bit AES-GCM key encryption key (KEK) stored in AndroidKeyStore.
 */
class AndroidKeystoreKeyProvider(
    private val wrappedKeyFile: File,
) : VaultKeyProvider {

    @Volatile
    private var cachedDek: ByteArray? = null

    override fun getOrCreateDataKey(): ByteArray {
        cachedDek?.let { return it }
        synchronized(this) {
            cachedDek?.let { return it }
            val kek = getOrCreateKek()
            val dek = if (wrappedKeyFile.exists()) {
                unwrapDek(kek, wrappedKeyFile.readBytes())
            } else {
                val fresh = StorageCrypto.generateRandomKey()
                val wrapped = wrapDek(kek, fresh)
                writeAtomic(wrappedKeyFile, wrapped)
                fresh
            }
            cachedDek = dek
            return dek
        }
    }

    override fun deleteKey() {
        synchronized(this) {
            cachedDek?.fill(0)
            cachedDek = null
            StorageCrypto.secureDelete(wrappedKeyFile)
            try {
                val ks = KeyStore.getInstance(KEYSTORE_PROVIDER).apply { load(null) }
                if (ks.containsAlias(KEK_ALIAS)) {
                    ks.deleteEntry(KEK_ALIAS)
                }
            } catch (_: Throwable) {
            }
        }
    }

    private fun getOrCreateKek(): SecretKey {
        val ks = KeyStore.getInstance(KEYSTORE_PROVIDER).apply { load(null) }
        val existing = ks.getKey(KEK_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE_PROVIDER)
        val spec = KeyGenParameterSpec.Builder(
            KEK_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setRandomizedEncryptionRequired(true)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    private fun wrapDek(kek: SecretKey, dek: ByteArray): ByteArray {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, kek)
        val iv = cipher.iv
        val ciphertext = cipher.doFinal(dek)
        val out = ByteArray(1 + iv.size + ciphertext.size)
        out[0] = iv.size.toByte()
        System.arraycopy(iv, 0, out, 1, iv.size)
        System.arraycopy(ciphertext, 0, out, 1 + iv.size, ciphertext.size)
        return out
    }

    private fun unwrapDek(kek: SecretKey, wrapped: ByteArray): ByteArray {
        require(wrapped.size > 17) { "Wrapped DEK blob too short" }
        val ivLen = wrapped[0].toInt() and 0xFF
        require(ivLen in 12..16 && wrapped.size > 1 + ivLen + 16) { "Invalid wrapped DEK header" }
        val iv = wrapped.copyOfRange(1, 1 + ivLen)
        val ciphertext = wrapped.copyOfRange(1 + ivLen, wrapped.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, kek, GCMParameterSpec(128, iv))
        return cipher.doFinal(ciphertext)
    }

    private fun writeAtomic(target: File, bytes: ByteArray) {
        val parent = target.parentFile
        if (parent != null && !parent.exists()) parent.mkdirs()
        val tmp = File(target.parentFile, "${target.name}.tmp")
        FileOutputStream(tmp).use { fos ->
            fos.write(bytes)
            fos.fd.sync()
        }
        if (!tmp.renameTo(target)) {
            target.delete()
            tmp.renameTo(target)
        }
    }

    companion object {
        private const val KEYSTORE_PROVIDER = "AndroidKeyStore"
        private const val KEK_ALIAS = "zelomuro_vault_kek_v1"
    }
}
