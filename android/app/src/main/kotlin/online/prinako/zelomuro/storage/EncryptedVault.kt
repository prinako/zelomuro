package online.prinako.zelomuro.storage

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import javax.crypto.AEADBadTagException

/**
 * Atomic, AES-256-GCM encrypted file vault for sensitive local app state.
 * Pure Kotlin/JVM (accepts injected [rootDir] and [keyProvider] for unit testing).
 */
class EncryptedVault(
    private val rootDir: File,
    private val keyProvider: VaultKeyProvider,
) {
    private val lock = Any()

    @Volatile
    private var lastHealth: VaultHealth = VaultHealth.OK

    fun health(): VaultHealth = lastHealth

    fun writeString(name: String, content: String): Boolean {
        synchronized(lock) {
            return try {
                if (!rootDir.exists()) rootDir.mkdirs()
                val key = keyProvider.getOrCreateDataKey()
                val encrypted = StorageCrypto.encrypt(
                    key = key,
                    plaintext = content.toByteArray(Charsets.UTF_8),
                    aad = name.toByteArray(Charsets.UTF_8),
                )
                val target = File(rootDir, name)
                val tmp = File(rootDir, "$name.tmp")
                FileOutputStream(tmp).use { fos ->
                    fos.write(encrypted)
                    fos.fd.sync()
                }
                if (!tmp.renameTo(target)) {
                    target.delete()
                    if (!tmp.renameTo(target)) {
                        StorageCrypto.secureDelete(tmp)
                        lastHealth = VaultHealth.IO_ERROR
                        return false
                    }
                }
                lastHealth = VaultHealth.OK
                true
            } catch (_: IOException) {
                lastHealth = VaultHealth.IO_ERROR
                false
            } catch (_: Throwable) {
                lastHealth = VaultHealth.KEY_ERROR
                false
            }
        }
    }

    fun readString(name: String): String? {
        synchronized(lock) {
            val target = File(rootDir, name)
            if (!target.exists()) return null
            return try {
                val key = keyProvider.getOrCreateDataKey()
                val blob = target.readBytes()
                val plain = StorageCrypto.decrypt(
                    key = key,
                    blob = blob,
                    aad = name.toByteArray(Charsets.UTF_8),
                )
                lastHealth = VaultHealth.OK
                String(plain, Charsets.UTF_8)
            } catch (_: AEADBadTagException) {
                lastHealth = VaultHealth.CORRUPTED
                null
            } catch (_: IllegalArgumentException) {
                lastHealth = VaultHealth.CORRUPTED
                null
            } catch (_: IOException) {
                lastHealth = VaultHealth.IO_ERROR
                null
            } catch (_: Throwable) {
                lastHealth = VaultHealth.KEY_ERROR
                null
            }
        }
    }

    fun exportDekCopy(): ByteArray? {
        synchronized(lock) {
            return try {
                keyProvider.getOrCreateDataKey().copyOf()
            } catch (_: Throwable) {
                null
            }
        }
    }

    fun deleteEntry(name: String) {
        synchronized(lock) {
            StorageCrypto.secureDelete(File(rootDir, name))
            StorageCrypto.secureDelete(File(rootDir, "$name.tmp"))
        }
    }

    fun wipeAll() {
        synchronized(lock) {
            val files = rootDir.listFiles()
            if (files != null) {
                for (file in files) {
                    if (file.isFile) {
                        StorageCrypto.secureDelete(file)
                    }
                }
            }
            keyProvider.deleteKey()
            lastHealth = VaultHealth.OK
        }
    }

    fun totalStorageBytes(): Long {
        synchronized(lock) {
            val files = rootDir.listFiles() ?: return 0L
            return files.filter { it.isFile }.sumOf { it.length() }
        }
    }

    companion object {
        const val FILE_PREFS = "prefs.enc"
        const val FILE_HISTORY = "history.enc"
        const val FILE_FIREWALL = "firewall.enc"
        const val FILE_CUSTOM_RULES = "custom_rules.enc"
    }
}
