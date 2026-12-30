package online.prinako.zelomuro.storage

import java.io.File
import java.io.RandomAccessFile
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * Pure-Kotlin AES-256-GCM authenticated encryption helpers.
 * Uses only standard JDK/Android crypto APIs (zero external dependencies).
 */
object StorageCrypto {
    private const val ALGORITHM = "AES/GCM/NoPadding"
    private const val KEY_BYTES = 32
    private const val IV_BYTES = 12
    private const val TAG_BITS = 128

    val DEFAULT_AAD: ByteArray = "zelomuro-vault-v1".toByteArray(Charsets.UTF_8)

    private val secureRandom = SecureRandom()

    fun generateRandomKey(): ByteArray {
        val key = ByteArray(KEY_BYTES)
        secureRandom.nextBytes(key)
        return key
    }

    /**
     * Encrypts [plaintext] using AES-256-GCM and prepends the 12-byte random IV.
     */
    fun encrypt(key: ByteArray, plaintext: ByteArray, aad: ByteArray = DEFAULT_AAD): ByteArray {
        require(key.size == KEY_BYTES) { "AES-256 key must be 32 bytes" }
        val iv = ByteArray(IV_BYTES)
        secureRandom.nextBytes(iv)

        val cipher = Cipher.getInstance(ALGORITHM)
        cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(TAG_BITS, iv))
        cipher.updateAAD(aad)
        val ciphertext = cipher.doFinal(plaintext)

        val out = ByteArray(IV_BYTES + ciphertext.size)
        System.arraycopy(iv, 0, out, 0, IV_BYTES)
        System.arraycopy(ciphertext, 0, out, IV_BYTES, ciphertext.size)
        return out
    }

    /**
     * Decrypts a blob produced by [encrypt]. Throws [javax.crypto.AEADBadTagException]
     * if tampered or corrupted, or [IllegalArgumentException] if truncated.
     */
    fun decrypt(key: ByteArray, blob: ByteArray, aad: ByteArray = DEFAULT_AAD): ByteArray {
        require(key.size == KEY_BYTES) { "AES-256 key must be 32 bytes" }
        require(blob.size > IV_BYTES + (TAG_BITS / 8)) { "Encrypted blob too short" }

        val iv = blob.copyOfRange(0, IV_BYTES)
        val ciphertext = blob.copyOfRange(IV_BYTES, blob.size)
        val cipher = Cipher.getInstance(ALGORITHM)
        cipher.init(Cipher.DECRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(TAG_BITS, iv))
        cipher.updateAAD(aad)
        return cipher.doFinal(ciphertext)
    }

    /**
     * Overwrites [file] with zeros before deleting it. Best-effort on flash storage.
     */
    fun secureDelete(file: File): Boolean {
        if (!file.exists()) return true
        try {
            val length = file.length()
            if (length > 0) {
                RandomAccessFile(file, "rws").use { raf ->
                    val zeros = ByteArray(minOf(length, 4096L).toInt())
                    var remaining = length
                    while (remaining > 0) {
                        val chunk = minOf(remaining, zeros.size.toLong()).toInt()
                        raf.write(zeros, 0, chunk)
                        remaining -= chunk
                    }
                    raf.fd.sync()
                }
            }
        } catch (_: Throwable) {
        }
        return file.delete()
    }
}
