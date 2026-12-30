package online.prinako.zelomuro.storage

import android.content.Context
import java.io.File

/**
 * Process-wide singleton providing one synchronized [EncryptedVault] shared
 * between [online.prinako.zelomuro.firewall.ZelomuroVpnService],
 * [online.prinako.zelomuro.firewall.FirewallController], and [StorageHostApiImpl].
 */
object VaultStore {
    @Volatile
    private var instance: EncryptedVault? = null

    fun get(context: Context): EncryptedVault {
        return instance ?: synchronized(this) {
            instance ?: run {
                val appContext = context.applicationContext
                val vaultDir = File(appContext.filesDir, "zelomuro_vault")
                val keyProvider = AndroidKeystoreKeyProvider(File(vaultDir, "zelomuro_dek.bin"))
                EncryptedVault(vaultDir, keyProvider).also { instance = it }
            }
        }
    }
}
