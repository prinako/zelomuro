package online.prinako.zelomuro.firewall

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import java.util.concurrent.atomic.AtomicBoolean
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import online.prinako.zelomuro.BuildConfig
import online.prinako.zelomuro.R
import online.prinako.zelomuro.storage.EncryptedVault
import online.prinako.zelomuro.storage.RuleImportStatus
import online.prinako.zelomuro.storage.RuleImportVerifier
import online.prinako.zelomuro.storage.VaultStore

/**
 * Process-wide singleton coordinating [ZelomuroVpnService], [PolicyEngine],
 * [FlowRingBuffer], [EncryptedVault] persistence, and status callbacks to
 * Flutter via [FirewallFlutterApi].
 */
object FirewallController {
    val policyEngine = PolicyEngine()
    val flowBuffer = FlowRingBuffer(capacity = 500)
    val dnsLogBuffer = DnsLogBuffer(capacity = 500)
    val trackerMatcher = TrackerRuleMatcher(maxAlerts = 200)
    val gapTracker = MonitoringGapTracker(capacity = 100)

    @Volatile
    var vpnMode: VpnMode = VpnMode.FULL_FIREWALL

    @Volatile
    var dnsLoggingPausedForOtherVpn: Boolean = false

    private val mainHandler = Handler(Looper.getMainLooper())
    private val callbackScope = CoroutineScope(Dispatchers.Main)
    private val hydrated = AtomicBoolean(false)
    private val hydrateLock = Any()

    @Volatile
    private var state: VpnTunnelState = VpnTunnelState.STOPPED

    @Volatile
    private var activeSinceMs: Long? = null

    @Volatile
    private var activeNetwork: NetworkTransport = NetworkTransport.NONE

    @Volatile
    private var statusMessage: String? = null

    @Volatile
    private var flutterApi: FirewallFlutterApi? = null

    @Volatile
    private var uidResolver: UidResolver? = null

    @Volatile
    private var lastEmittedSnapshot: FirewallStatusSnapshot? = null

    @Volatile
    var activeRuleListId: String = BUNDLED_LIST_ID

    @Volatile
    var usingImportedRules: Boolean = false

    fun ensureResolver(context: Context): UidResolver {
        return uidResolver ?: synchronized(this) {
            uidResolver ?: UidResolver(context.applicationContext).also { uidResolver = it }
        }
    }

    /**
     * Hydrates rules, overrides, toggles, and signed/bundled tracker lists
     * from the shared [EncryptedVault]. Idempotent across service and Activity.
     *
     * Re-validates persisted per-app bindings against current [PackageManager]
     * metadata so valid rules survive updates/restarts/reboots while stale
     * rules for uninstalled or reinstalled apps are pruned.
     */
    fun hydrateFromVault(context: Context) {
        if (hydrated.get()) return
        synchronized(hydrateLock) {
            if (hydrated.get()) return
            val appContext = context.applicationContext
            val resolver = ensureResolver(appContext)
            val vault = VaultStore.get(appContext)

            // 1. Restore signed custom rules if valid, else bundled rules.
            val customRulesJson = vault.readString(EncryptedVault.FILE_CUSTOM_RULES)
            var loadedCustom = false
            if (customRulesJson != null) {
                val verifier = RuleImportVerifier(
                    trustedPublicKeySpkiBase64 = BuildConfig.RULE_TRUST_ANCHOR_SPKI.ifBlank {
                        RuleImportVerifier.DEFAULT_TRUSTED_PUBKEY_BASE64
                    },
                )
                val verified = verifier.verifyAndValidate(customRulesJson.toByteArray(Charsets.UTF_8))
                if (verified.status == RuleImportStatus.IMPORTED && verified.normalizedJson != null) {
                    if (trackerMatcher.loadFromJson(verified.normalizedJson)) {
                        activeRuleListId = verified.listId ?: "imported"
                        usingImportedRules = true
                        loadedCustom = true
                    }
                }
            }
            if (!loadedCustom) {
                loadBundledRulesLocked(appContext)
            }

            // 2. Restore firewall rules, toggles, and domain overrides.
            val savedRaw = vault.readString(EncryptedVault.FILE_FIREWALL)
            if (savedRaw != null) {
                val parsed = FirewallStateSerializer.deserialize(savedRaw)
                if (parsed != null) {
                    val validRules = ArrayList<PolicyEngine.BoundRule>(parsed.rules.size)
                    var prunedAny = false
                    for (rule in parsed.rules) {
                        if (rule.action != PolicyEngine.DecisionAction.BLOCK) continue
                        val meta = resolver.lookupPackageMeta(rule.packageName)
                        if (meta == null) {
                            prunedAny = true
                            continue
                        }
                        if (rule.uid != null && rule.uid != meta.uid) {
                            prunedAny = true
                            continue
                        }
                        if (rule.firstInstallTime != null &&
                            rule.firstInstallTime != meta.firstInstallTime
                        ) {
                            prunedAny = true
                            continue
                        }
                        validRules.add(rule)
                    }
                    policyEngine.replaceAllRules(validRules)
                    trackerMatcher.setEnabled(parsed.trackerBlockingEnabled)
                    flowBuffer.setEnabled(parsed.flowLoggingEnabled)
                    trackerMatcher.restoreAllowOverrides(parsed.allowedDomainOverrides)
                    if (prunedAny) {
                        persistToVault(appContext)
                    }
                }
            }

            hydrated.set(true)
        }
    }

    fun persistToVault(context: Context) {
        val vault = VaultStore.get(context.applicationContext)
        val snapshot = FirewallStateSerializer.PersistedFirewallState(
            rules = policyEngine.getRules(),
            trackerBlockingEnabled = trackerMatcher.isEnabled(),
            flowLoggingEnabled = flowBuffer.isEnabled,
            allowedDomainOverrides = trackerMatcher.getAllowOverrides(),
        )
        vault.writeString(EncryptedVault.FILE_FIREWALL, FirewallStateSerializer.serialize(snapshot))
    }

    fun loadBundledRules(context: Context): Boolean {
        synchronized(hydrateLock) {
            return loadBundledRulesLocked(context.applicationContext)
        }
    }

    private fun loadBundledRulesLocked(appContext: Context): Boolean {
        return try {
            val json = appContext.resources
                .openRawResource(R.raw.bundled_tracker_rules)
                .bufferedReader()
                .use { it.readText() }
            val ok = trackerMatcher.loadFromJson(json)
            if (ok) {
                activeRuleListId = BUNDLED_LIST_ID
                usingImportedRules = false
            }
            ok
        } catch (_: Throwable) {
            false
        }
    }

    fun resetAllState(context: Context) {
        synchronized(hydrateLock) {
            policyEngine.clearAll()
            flowBuffer.clear()
            flowBuffer.setEnabled(false)
            trackerMatcher.resetAll()
            gapTracker.clear()
            uidResolver?.clearCache()
            lastEmittedSnapshot = null
            hydrated.set(false)
            loadBundledRulesLocked(context.applicationContext)
            hydrated.set(true)
        }
        emitStatus()
    }

    fun attachFlutterApi(api: FirewallFlutterApi?) {
        flutterApi = api
        lastEmittedSnapshot = null
        if (api != null) {
            emitStatus()
        }
    }

    fun updateState(
        newState: VpnTunnelState,
        message: String? = null,
        resetStartTime: Boolean = false,
    ) {
        state = newState
        statusMessage = message
        if (newState == VpnTunnelState.ACTIVE && activeSinceMs == null) {
            activeSinceMs = System.currentTimeMillis()
            gapTracker.closeOpenGap(activeSinceMs!!)
        } else if (resetStartTime || newState != VpnTunnelState.ACTIVE) {
            if (activeSinceMs != null &&
                (newState == VpnTunnelState.STOPPED || newState == VpnTunnelState.REVOKED)
            ) {
                gapTracker.startGap(
                    System.currentTimeMillis(),
                    if (newState == VpnTunnelState.REVOKED) "vpn_revoked" else "vpn_stopped",
                )
            }
            activeSinceMs = null
        }
        emitStatus()
    }

    fun updateNetwork(transport: NetworkTransport) {
        if (activeNetwork != transport) {
            activeNetwork = transport
            emitStatus()
        }
    }

    fun getStatusSnapshot(): FirewallStatusSnapshot {
        return FirewallStatusSnapshot(
            state = state,
            activeSinceMs = activeSinceMs,
            activeNetwork = activeNetwork,
            bytesIn = policyEngine.bytesIn,
            bytesOut = policyEngine.bytesOut,
            bytesBlocked = policyEngine.bytesBlocked,
            blockedCount = policyEngine.blockedCount,
            allowedCount = policyEngine.allowedCount,
            unidentifiedCount = policyEngine.unidentifiedCount,
            perAppAttributionSupported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q,
            loggingEnabled = flowBuffer.isEnabled,
            statusMessage = statusMessage,
        )
    }

    fun emitStatusIfChanged() {
        val current = getStatusSnapshot()
        if (current != lastEmittedSnapshot) {
            emitSnapshot(current)
        }
    }

    fun emitStatus() {
        emitSnapshot(getStatusSnapshot())
    }

    private fun emitSnapshot(snapshot: FirewallStatusSnapshot) {
        val api = flutterApi ?: return
        lastEmittedSnapshot = snapshot
        mainHandler.post {
            callbackScope.launch {
                try {
                    api.onStatusChanged(snapshot)
                } catch (_: Throwable) {
                    // Flutter engine may be detaching.
                }
            }
        }
    }

    fun currentState(): VpnTunnelState = state

    const val BUNDLED_LIST_ID = "zelomuro-bundled-v1"
}
