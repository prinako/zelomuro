package online.prinako.zelomuro.storage

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.view.WindowManager
import java.io.File
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine
import online.prinako.zelomuro.BuildConfig
import online.prinako.zelomuro.R
import online.prinako.zelomuro.firewall.FirewallController

/**
 * Pigeon [StorageHostApi] implementation backed by [EncryptedVault] (Android Keystore
 * wrapped AES-256-GCM) and [RuleImportVerifier] (offline ECDSA P-256).
 */
class StorageHostApiImpl(
    private val activity: Activity,
) : StorageHostApi {

    private val vaultDir = File(activity.filesDir, "zelomuro_vault")
    private val keyProvider = AndroidKeystoreKeyProvider(File(vaultDir, "zelomuro_dek.bin"))
    private val vault = EncryptedVault(vaultDir, keyProvider)
    private val verifier = RuleImportVerifier(
        trustedPublicKeySpkiBase64 = BuildConfig.RULE_TRUST_ANCHOR_SPKI.ifBlank {
            RuleImportVerifier.DEFAULT_TRUSTED_PUBKEY_BASE64
        },
    )

    private var pendingImportContinuation: Continuation<RuleImportResult>? = null

    @Volatile
    private var activeRuleListId: String = BUNDLED_LIST_ID

    @Volatile
    private var usingImportedRules: Boolean = false

    init {
        restoreImportedRulesIfValid()
    }

    override fun getVaultStatus(): VaultStatus {
        return VaultStatus(
            encryptionActive = true,
            storageBytes = vault.totalStorageBytes(),
            health = vault.health(),
            activeRuleListId = activeRuleListId,
            usingImportedRules = usingImportedRules,
        )
    }

    override fun loadPreferences(): VaultPreferences? {
        val raw = vault.readString(EncryptedVault.FILE_PREFS) ?: return null
        return parsePreferences(raw)
    }

    override fun savePreferences(prefs: VaultPreferences) {
        val serialized = serializePreferences(prefs)
        vault.writeString(EncryptedVault.FILE_PREFS, serialized)
    }

    override fun loadHistoryJson(): String? {
        return vault.readString(EncryptedVault.FILE_HISTORY)
    }

    override fun saveHistoryJson(json: String) {
        vault.writeString(EncryptedVault.FILE_HISTORY, json)
    }

    override fun loadFirewallStateJson(): String? {
        return vault.readString(EncryptedVault.FILE_FIREWALL)
    }

    override fun saveFirewallStateJson(json: String) {
        vault.writeString(EncryptedVault.FILE_FIREWALL, json)
    }

    override fun wipeAllData() {
        vault.wipeAll()
        FirewallController.flowBuffer.clear()
        FirewallController.trackerMatcher.clearAlerts()
        FirewallController.gapTracker.clear()
        reloadBundledRules()
    }

    override suspend fun importSignedRuleFile(): RuleImportResult {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
        }
        return suspendCoroutine { continuation ->
            pendingImportContinuation?.resume(
                RuleImportResult(status = RuleImportStatus.CANCELLED, ruleCount = 0),
            )
            pendingImportContinuation = continuation
            try {
                @Suppress("DEPRECATION")
                activity.startActivityForResult(intent, REQUEST_CODE_IMPORT_RULES)
            } catch (_: Throwable) {
                pendingImportContinuation = null
                continuation.resume(
                    RuleImportResult(
                        status = RuleImportStatus.READ_ERROR,
                        ruleCount = 0,
                        errorDetail = "picker_unavailable",
                    ),
                )
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE_IMPORT_RULES) return false
        val continuation = pendingImportContinuation ?: return true
        pendingImportContinuation = null

        val uri: Uri? = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            continuation.resume(
                RuleImportResult(status = RuleImportStatus.CANCELLED, ruleCount = 0),
            )
            return true
        }

        val result = readAndVerifyRuleUri(uri)
        continuation.resume(result)
        return true
    }

    override fun resetToBundledRules(): RuleImportResult {
        vault.deleteEntry(EncryptedVault.FILE_CUSTOM_RULES)
        return reloadBundledRules()
    }

    override fun setSecureScreenEnabled(enabled: Boolean) {
        activity.runOnUiThread {
            if (enabled) {
                activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            } else {
                activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
        }
    }

    fun dispose() {
        pendingImportContinuation?.resume(
            RuleImportResult(status = RuleImportStatus.CANCELLED, ruleCount = 0),
        )
        pendingImportContinuation = null
    }

    private fun readAndVerifyRuleUri(uri: Uri): RuleImportResult {
        val rawBytes = try {
            activity.contentResolver.openInputStream(uri)?.use { stream ->
                val out = ArrayList<Byte>()
                val buf = ByteArray(8192)
                var total = 0
                while (true) {
                    val read = stream.read(buf)
                    if (read <= 0) break
                    total += read
                    if (total > RuleImportVerifier.MAX_FILE_BYTES) {
                        return RuleImportResult(
                            status = RuleImportStatus.FILE_TOO_LARGE,
                            ruleCount = 0,
                            errorDetail = "exceeds_512kb",
                        )
                    }
                    for (i in 0 until read) out.add(buf[i])
                }
                out.toByteArray()
            } ?: return RuleImportResult(
                status = RuleImportStatus.READ_ERROR,
                ruleCount = 0,
                errorDetail = "stream_null",
            )
        } catch (_: Throwable) {
            return RuleImportResult(
                status = RuleImportStatus.READ_ERROR,
                ruleCount = 0,
                errorDetail = "read_failed",
            )
        }

        val verified = verifier.verifyAndValidate(rawBytes)
        if (verified.status != RuleImportStatus.IMPORTED || verified.normalizedJson == null) {
            // Preserve previous rules intact on any failure.
            return RuleImportResult(
                status = verified.status,
                ruleCount = 0,
                errorDetail = verified.errorDetail,
            )
        }

        val applied = FirewallController.trackerMatcher.loadFromJson(verified.normalizedJson)
        if (!applied) {
            return RuleImportResult(
                status = RuleImportStatus.INVALID_FORMAT,
                ruleCount = 0,
                errorDetail = "apply_failed",
            )
        }

        vault.writeString(EncryptedVault.FILE_CUSTOM_RULES, verified.normalizedJson)
        activeRuleListId = verified.listId ?: "imported"
        usingImportedRules = true
        FirewallController.emitStatus()

        return RuleImportResult(
            status = RuleImportStatus.IMPORTED,
            ruleCount = verified.ruleCount.toLong(),
            listId = activeRuleListId,
        )
    }

    private fun restoreImportedRulesIfValid() {
        val saved = vault.readString(EncryptedVault.FILE_CUSTOM_RULES) ?: return
        val verified = verifier.verifyAndValidate(saved.toByteArray(Charsets.UTF_8))
        if (verified.status == RuleImportStatus.IMPORTED && verified.normalizedJson != null) {
            if (FirewallController.trackerMatcher.loadFromJson(verified.normalizedJson)) {
                activeRuleListId = verified.listId ?: "imported"
                usingImportedRules = true
            }
        } else {
            // Fallback cleanly to bundled rules if tampered.
            reloadBundledRules()
        }
    }

    private fun reloadBundledRules(): RuleImportResult {
        return try {
            val json = activity.resources
                .openRawResource(R.raw.bundled_tracker_rules)
                .bufferedReader()
                .use { it.readText() }
            FirewallController.trackerMatcher.loadFromJson(json)
            activeRuleListId = BUNDLED_LIST_ID
            usingImportedRules = false
            FirewallController.emitStatus()
            RuleImportResult(
                status = RuleImportStatus.IMPORTED,
                ruleCount = FirewallController.trackerMatcher.bundledRuleCount().toLong(),
                listId = BUNDLED_LIST_ID,
            )
        } catch (_: Throwable) {
            RuleImportResult(
                status = RuleImportStatus.READ_ERROR,
                ruleCount = 0,
                errorDetail = "bundled_reload_failed",
            )
        }
    }

    private fun serializePreferences(prefs: VaultPreferences): String {
        val locale = prefs.localeCode?.replace("|", "") ?: ""
        val theme = prefs.themeMode.replace("|", "")
        return listOf(
            "v1",
            theme,
            locale,
            prefs.onboardingSeen.toString(),
            prefs.historyPaused.toString(),
            prefs.expiryHours.toString(),
            prefs.maxHistoryEntries.toString(),
            prefs.secureScreenEnabled.toString(),
            prefs.trackerBlockingEnabled.toString(),
            prefs.flowLoggingEnabled.toString(),
        ).joinToString("|")
    }

    private fun parsePreferences(raw: String): VaultPreferences? {
        val parts = raw.split("|")
        if (parts.size < 10 || parts[0] != "v1") return null
        return try {
            VaultPreferences(
                themeMode = parts[1],
                localeCode = parts[2].ifEmpty { null },
                onboardingSeen = parts[3].toBooleanStrict(),
                historyPaused = parts[4].toBooleanStrict(),
                expiryHours = parts[5].toLong(),
                maxHistoryEntries = parts[6].toLong(),
                secureScreenEnabled = parts[7].toBooleanStrict(),
                trackerBlockingEnabled = parts[8].toBooleanStrict(),
                flowLoggingEnabled = parts[9].toBooleanStrict(),
            )
        } catch (_: Throwable) {
            null
        }
    }

    companion object {
        const val REQUEST_CODE_IMPORT_RULES = 4003
        private const val BUNDLED_LIST_ID = "zelomuro-bundled-v1"
    }
}
