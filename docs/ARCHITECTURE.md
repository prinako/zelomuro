# Architecture

Zelomuro uses **MVVM with Clean Architecture** in Flutter, **Riverpod** (`Notifier` / `AsyncNotifier`) for state management and dependency injection, and **Pigeon** for a typed, in-process bridge to Kotlin Android APIs.

## Layer boundaries

```mermaid
flowchart LR
  subgraph Presentation["Presentation (Flutter)"]
    V["Screens & Widgets"] --> VM["ViewModels (Riverpod Notifier / AsyncNotifier)"]
  end
  subgraph Domain["Domain (Pure Dart)"]
    UC["Use Cases"] --> R["Repository Interface"]
    PR["PermissionRules"]
    E["Entities"]
  end
  subgraph Data["Data"]
    RI["Repository Impl (LRU icon cache)"] -.implements.-> R
    DS["InventoryPlatformDataSource"]
    PG["Pigeon Client (inventory_api.g.dart)"]
  end
  subgraph Android["Android Native (Kotlin)"]
    K["InventoryHostApiImpl"] --> PM["PackageManager / Settings Intents"]
  end

  VM --> UC
  RI --> DS --> PG --> K
```

- **Domain (`lib/features/apps/domain/`)**: Pure Dart with zero Flutter imports. Holds entities (`InstalledApp`, `AppInventory`, `ReviewedPermission`, `SettingsLaunchResult`), `PermissionRules` (unit-tested mapping from Android permission strings/flags to reviewed categories and states), repository interfaces, and use cases.
- **Data (`lib/features/apps/data/`)**: Wraps the Pigeon-generated `InventoryHostApi` behind `InventoryPlatformDataSource` so tests can substitute `FakeInventoryDataSource` without touching platform channels. `InventoryRepositoryImpl` maps DTOs to domain entities and maintains a bounded in-memory LRU cache (128 entries) for app icons.
- **Presentation (`lib/features/*/presentation/`)**: Riverpod `Notifier` and `AsyncNotifier` classes serve as ViewModels. Screens render state and forward user actions.
- **Core (`lib/core/`)**: Theme tokens (`ZelomuroColors`, `ZelomuroStatusColors`, `ZelomuroTypography`, `ZelomuroSpacing`, `ZelomuroRadii`, `ZelomuroMotion`), in-memory `AppPreferencesViewModel` (theme mode and locale), and shared UI components.
- **Simulation (`lib/simulation/`)**: Contains prototype data wrapped in `Simulated<T>`. Screens rendering `Simulated<T>` must display `SimulatedBanner`.

## Navigation

A single `HomeShell` uses Material 3 `NavigationBar` + `IndexedStack` for the five destinations:

1. **Dashboard** (`ShellTab.dashboard`) — Sentinel Shield concept, truthful unavailable protection hero, real *Monitored apps* count, simulated traffic/attention/event sections.
2. **Apps** (`ShellTab.apps`) — Real in-memory `PackageManager` inventory, search, system-app filter, sort, permission category chips, coverage notices, and `AppDetailScreen`.
3. **Firewall** (`ShellTab.firewall`) — Unavailable feature card, disclosure limits, simulated per-app rules with disabled switches.
4. **Activity** (`ShellTab.activity`) — Simulated timeline separating Observed, Inferred risk, OS limit, and Monitoring gap entries.
5. **Settings** (`ShellTab.settings`) — In-memory theme/language selectors, unavailable history placeholders, privacy commitments, replayable onboarding, and About screen with `showLicensePage`.

`HomeShell` owns an `AppLifecycleListener` that triggers `appsViewModelProvider.notifier.onAppResumed()`. A refresh occurs only if the user previously launched Android App Settings or Privacy Settings from Zelomuro.

## Native Android integration

`pigeons/inventory_api.dart` defines `InventoryHostApi` with four calls:

| Method | Behavior |
| :--- | :--- |
| `loadInventory()` (`@async`) | Runs `PackageManager.getInstalledPackages` with `GET_PERMISSIONS` on a single-thread `ExecutorService` (`suspendCoroutine`), using `PackageInfoFlags` on API 33+. |
| `loadAppIcon(packageName, sizePx)` | Loads the app icon drawable, clamps size to `24..256`, encodes as PNG bytes, returns `null` if unavailable. |
| `openAppSettings(packageName)` | Verifies visibility with `getPackageInfo`, returning `packageNotFound` if gone, then launches `ACTION_APPLICATION_DETAILS_SETTINGS`. |
| `openPrivacySettings()` | Launches `Settings.ACTION_PRIVACY_SETTINGS`, falling back to `Settings.ACTION_SETTINGS`. Returns `unavailable` on `ActivityNotFoundException` or `SecurityException`. |

Third-party apps have no supported public intent to open Android's Privacy Dashboard directly (`ACTION_VIEW_PERMISSION_USAGE` requires the system permission `START_VIEW_PERMISSION_USAGE`), so the UI opens privacy settings and shows step-by-step guidance.

## Local VPN Firewall (Milestone 2 + corrective hardening)

`pigeons/firewall_api.dart` defines `FirewallHostApi` and `FirewallFlutterApi` bridging Flutter (`FirewallViewModel`) to Kotlin (`online.prinako.zelomuro.firewall`):

- **Pure-Kotlin engines** (unit-tested on JVM via JUnit): `PacketParser` (IPv4/IPv6 + TCP/UDP headers, checksums, TCP `RST`), `DnsNameParser` (read-only UDP/53 QNAME with loop guard), `PolicyEngine` (thread-safe per-app rules bound to `(packageName, uid, firstInstallTime)`, separate `bytesIn` / forwarded `bytesOut` / `bytesBlocked` / `unidentifiedCount` counters, `onPackageUpdated` preserving valid rules across legitimate updates, `onPackageUninstalled`, `clearAll`), `FirewallStateSerializer` (pure-Kotlin JSON persistence without `org.json` or fragile regexes), and `FlowRingBuffer` (optional 500-entry in-memory metadata log, OFF by default).
- **Android runtime**: `UidResolver` (`ConnectivityManager.getConnectionOwnerUid` on API 29+, explicit `sharedUid` / `unknown` / `unsupportedApi`), `UdpForwarder` (4096-byte EDNS0 buffer, selector-thread-only key ops) & `TcpForwarder` (bounded 64 KB `OP_WRITE` backpressure queue, selector-thread-only key ops, deferred `CONNECTING` writes, clean client FIN drain) over `VpnService.protect()`ed sockets, `ZelomuroVpnService` (`foregroundServiceType="specialUse"`, subtype `"vpn"`, `Os.poll` 300ms idle loop, `setUnderlyingNetworks` updates, `EXTRA_REPLACING`-aware package receiver, system DNS preserved from `LinkProperties.dnsServers`, self-only exclusion, `onRevoke()` immediate teardown), and `FirewallController` (shared vault hydration/persistence, change-only status ticks).
- **Truthful state**: Emerald/protected styling is rendered **only** when `VpnTunnelState.active` is reported after `VpnService.Builder.establish()` succeeds. On API < 29 (`!perAppAttributionSupported`), per-app rule switches are disabled with an explicit OS-limit notice.

## Local History, Tracker Rules & Explainable Alerts (Milestone 3)

- **Bundled offline rules** (`android/app/src/main/res/raw/bundled_tracker_rules.json`): loaded locally with zero network requests. `TrackerRuleMatcher.kt` enforces exact + label-boundary subdomain matching, preserves previous rules on malformed JSON, and maintains user allow-domain overrides and a bounded 200-entry alert ring buffer.
- **DNS fast-fail**: `DnsNameParser.buildDnsRefusedResponse()` responds with `QR=1, RA=1, RCODE=5` (`REFUSED`) to blocked unencrypted UDP/53 tracker queries.
- **Monitoring gaps**: `MonitoringGapTracker.kt` records explicit `vpn_stopped` / `vpn_revoked` intervals and closes open gaps when the tunnel becomes `ACTIVE` again.
- **Pure-Dart history engine** (`lib/features/history/`): `InventoryDiffEngine` emits zero events on the first scan (never reconstructing past activity), emits *observed* installs/updates/removals, and marks permission changes between scans as *inferred*. `HistoryStore` enforces a bounded cap, expiry, pause toggle, and explicit clear.

## Encrypted Vault & Offline Signed Rule Import (Milestone 4 + corrective wiring)

- **Shared vault singleton**: `VaultStore` exposes one synchronized `EncryptedVault` instance shared between `ZelomuroVpnService` (including Always-On VPN start after process death or reboot), `FirewallController`, and `StorageHostApiImpl`.
- **Key hierarchy** (`android/app/src/main/kotlin/online/prinako/zelomuro/storage/`): `AndroidKeystoreKeyProvider` stores a 256-bit AES-GCM key encryption key (KEK) in `AndroidKeyStore` (`zelomuro_vault_kek_v1`) wrapping a random 256-bit data encryption key (DEK) on disk.
- **Authenticated encrypted storage**: `EncryptedVault` encrypts blobs (`prefs.enc`, `history.enc`, `firewall.enc`, `custom_rules.enc`) with AES-256-GCM (`12`-byte random IV, `128`-bit tag, filename AAD) using atomic temp-write + fsync + rename. Tampering surfaces as `VaultHealth.CORRUPTED` without crashing; `wipeAll()` zero-overwrites and deletes all files plus the Keystore key, and `FirewallController.resetAllState()` + Flutter `HistoryViewModel.resetAfterWipe()` / `FirewallViewModel.reloadFromHost()` / `AppPreferencesViewModel.resetLocal()` clear in-memory state.
- **History persistence & retention**: `HistoryViewModel` hydrates/saves `TimelineEvent` JSON via `history.enc`, updates `HistoryStore` retention immediately when `expiryHours` / `maxHistoryEntries` / `historyPaused` change, and enforces inactivity expiry on app resume (`HomeShell`) and Activity refresh.
- **Offline rule verification**: `RuleImportVerifier` validates user-selected files (`ACTION_OPEN_DOCUMENT`, max 512 KB) using standard JDK/Android `SHA256withECDSA` (P-256) signatures and strict schema/domain checks, preserving previous rules intact on any failure.
- **Lock-screen & Recents privacy**: `ZelomuroVpnService` uses `Notification.VISIBILITY_SECRET`; Settings provides a `FLAG_SECURE` toggle.
