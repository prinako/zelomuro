# Threat Model (Milestone 0–1: Inventory-Only Build)

## Scope

This threat model covers Zelomuro `0.1.0+1` through **Milestone 2**: the local-only, in-memory installed app inventory, permission review, and `android.net.VpnService` local firewall with an optional 500-entry metadata flow log. Encrypted persistence and local rule imports (M3–M4) will extend this document before those features begin.

## Assets

1. **User's installed app inventory & permission states** — reveals installed apps, habits, sensitive tools, banking/medical/journalism apps.
2. **User's privacy preferences & trust** — accurate representation of protection status and OS limits.
3. **App integrity** — assurance that release builds contain no hidden telemetry, remote calls, or unwanted permissions.
4. **Device stability & responsiveness** — `PackageManager` scans and icon decoding must not freeze or OOM the device.

## Adversaries & Threat Actors

- **Malicious or curious co-installed apps** attempting to infer Zelomuro data via backups, shared storage, exported components, or IPC.
- **Network observers / rogue Wi-Fi** (relevant once network features exist; zero exposure in M1 if no network permission exists).
- **Supply-chain threats** via transitive Dart/Gradle dependencies or remote assets.
- **Physical / device-transfer exposure** via Android cloud backups or device-to-device migration.
- **Misleading UI / user confusion** (e.g., assuming protection is active when no firewall exists, or assuming a permission grant proves sensor use).

## Trust Boundaries

1. **Flutter UI ↔ Kotlin Host (`Pigeon`)**: In-process `BasicMessageChannel`, strongly typed DTOs, no external IPC.
2. **Zelomuro ↔ Android OS (`PackageManager`, `Settings` intents)**: OS enforces package visibility (`<queries>`) and intent resolution.
3. **Zelomuro ↔ Build / Dependency Supply Chain**: `pubspec.lock`, Gradle `releaseRuntimeClasspath`, bundled font assets.
4. **Zelomuro ↔ Android Backup / Transfer Framework**: Blocked via `allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`.

## STRIDE Analysis

| Threat | Category | Scenario | Mitigation in M0–M1 | Residual Risk |
| :--- | :--- | :--- | :--- | :--- |
| Spoofing | S | Malicious app spoofs another app's icon or name in inventory UI | Labels/icons come directly from `PackageManager`; package name is always shown in monospace alongside the label. | An app can still choose a deceptive display label in its own manifest; monospace package name mitigates confusion. |
| Spoofing (UI) | S | User believes VPN firewall is active | Hero card explicitly says "Protection unavailable — coming in milestone 2", button is disabled, never uses emerald styling. Widget test asserts this. | Low. |
| Tampering | T | Malicious dependency injects runtime tracking or modifies manifest | Minimal direct deps, no `google_fonts`/Firebase/analytics, `aapt2` and merged manifest verified to contain zero `INTERNET` permission. | Supply-chain risk remains for future updates; repeat audits on every dependency change. |
| Repudiation | R | User cannot tell why a permission or event is shown | Every permission state explains meaning (e.g., "not allowed now" covers denied and ask-every-time); simulated events are tagged `Simulated`. | Low. |
| Information Disclosure | I | Inventory leaks via cloud backup, device transfer, or disk logs | Strictly in memory (no DB/SharedPreferences/files), `allowBackup="false"`, `backup_rules.xml` & `data_extraction_rules.xml` exclude all domains, `avoid_print` lint enabled. | OS-level memory dumps on rooted/compromised devices or screenshots/recents preview are out of scope for stock Android apps (recents flag can be evaluated later). |
| Information Disclosure | I | Inventory leaks over network | No `INTERNET` permission in release manifest; no backend; bundled fonts only. | None from Zelomuro itself in release builds. |
| Denial of Service | D | Large installed app count or oversized icon drawable freezes UI or OOMs | `loadInventory()` runs on a single-thread executor off the main thread; `loadAppIcon()` clamps size to `24..256` and catches `OutOfMemoryError`; Dart icon cache is LRU-bounded to 128 entries. | Very large icon drawables could still fail to decode gracefully (fallback initial shown). |
| Elevation of Privilege | E | Over-privileged manifest (`QUERY_ALL_PACKAGES`, `INTERNET`, exported components) | Only `MainActivity` is exported (required launcher activity); `<queries>` uses `MAIN`/`LAUNCHER` + `PROCESS_TEXT`; no dangerous or network permissions requested. | `<queries>` intentionally exposes launcher-visible apps; non-launcher/hidden system apps may not appear (disclosed via coverage notice). |

## M2 Firewall Threats & Mitigations

| Threat | Category | Scenario | Mitigation in M2 | Residual Risk |
| :--- | :--- | :--- | :--- | :--- |
| Routing Loop / Self-DoS | D | Zelomuro's own upstream sockets get routed back into the TUN interface | `addDisallowedApplication(packageName)` excludes Zelomuro itself AND every upstream channel calls `vpnService.protect(socket)` before connecting. | Low. |
| False Protection Status / Revocation | S | Another VPN app or Android Settings revokes the tunnel while UI still shows green/active | `ZelomuroVpnService.onRevoke()` immediately tears down forwarders/TUN and emits `VpnTunnelState.REVOKED`; UI uses emerald **only** when `state == active`. | Brief unprotected interval exists whenever a VPN is revoked or restarting — disclosed honestly. |
| UID Reuse / Reinstall Carryover | T/R | User blocks App A, uninstalls it, Android reuses its UID for App B or reinstall | `PolicyEngine` binds rules to `(packageName, uid, firstInstallTime)`. Legitimate app updates (`EXTRA_REPLACING == true` with unchanged UID/install time) preserve the rule; uninstall (`!EXTRA_REPLACING`) or changed binding clears and persists the removal. | Low. |
| Resource Exhaustion (DoS) | D | App opens thousands of sockets or sends malformed DNS compression loops | `UdpForwarder`/`TcpForwarder` cap sessions at 128 each with 30s/60s idle timeouts; `DnsNameParser` caps pointer jumps at 16 and strictly bounds-checks offsets. | Very high throughput workloads may evict oldest sessions (profiling candidate for Rust later). |
| Misattribution / Guessed Domains | R | Encrypted DNS (DoT/DoH), shared UID, or API < 29 prevents attribution | `UidResolver` explicitly reports `unknown`, `sharedUid`, or `unsupportedApi` (never guesses from IP). Domains extracted only from cleartext UDP/53 queries; never guessed from shared IPs. | Expected OS/protocol limitation. |
| Unintended Telemetry via `INTERNET` | I | Adding `INTERNET` for VPN forwarding enables accidental app-initiated traffic | Zero HTTP/analytics/Firebase/Play Services dependencies; bundled fonts only; all sockets created strictly inside `UdpForwarder`/`TcpForwarder` in response to TUN packets. | Must be independently verified with packet capture against a device baseline (M5). |
| Payload Disclosure | I | Sensitive packet contents stored or leaked | Zero packet payload storage; optional flow log (OFF by default) records metadata only in a 500-entry in-memory ring buffer; clearable anytime; backups disabled. | In-memory inspection on rooted devices is out of scope. |

## M3 Tracker Rules & History Threats

| Threat | Category | Scenario | Mitigation in M3 | Residual Risk |
| :--- | :--- | :--- | :--- | :--- |
| Over-broad Domain Match | T/R | Rule `doubleclick.net` erroneously blocks `notdoubleclick.net` | `TrackerRuleMatcher` matches strictly on label boundaries (`domain == rule \|\| domain.endsWith(".$rule")`). | Shared hosting/CDN domains can still serve mixed content; user has one-tap **Allow domain** undo. |
| Malformed Rule File | D | Corrupted JSON replaces valid rule set with empty rules | `loadFromJson` validates schema version, domain syntax, and non-empty rules before swapping; preserves previous rules on any failure. | Low. |
| False Historical Claims | R | App fabricates events prior to installation or during stopped VPN intervals | `InventoryDiffEngine` emits zero events on first scan; `MonitoringGapTracker` explicitly logs `vpn_stopped` / `vpn_revoked` gaps; permission diffs are labeled *inferred*. | Low. |
| Alarmist Spyware Claims | R | User interprets a single tracker match as proof of spyware | Every alert states *"A tracker match does not prove spyware or which fields were sent"* and provides an immediate undo button. | Low. |

## M4 Encrypted Vault & Signed Rule Import Threats

| Threat | Category | Scenario | Mitigation in M4 | Residual Risk |
| :--- | :--- | :--- | :--- | :--- |
| Plaintext Data at Rest | I | Local preferences, rules, or history read off disk or via backups | AES-256-GCM authenticated encryption with random 256-bit DEK wrapped by `AndroidKeyStore` KEK; `allowBackup="false"` and extraction exclusions remain active. | Rooted-device runtime memory inspection remains out of scope. |
| Ciphertext Tampering / Corruption | T/D | Modified or truncated `.enc` file causes crash or silent data corruption | GCM tag verification (`AEADBadTagException`) and filename AAD binding; corrupted files return `null` and report `VaultHealth.CORRUPTED` safely. | Low. |
| Malicious / Corrupted Rule Import | T/D | User selects a tampered, malformed, or huge rule file | `ACTION_OPEN_DOCUMENT` picker (no broad storage permission), 512 KB cap, strict schema validation, and offline `SHA256withECDSA` P-256 verification before swapping; previous rules preserved on any error. | Production trust-anchor public key must replace the placeholder SPKI key before publishing external rule packs. |
| Lock-Screen / Recents Exposure | I | Sensitive app list or VPN status leaks on lock screen or Recents thumbnail | `Notification.VISIBILITY_SECRET` on VPN notification; user-toggleable `FLAG_SECURE` in Settings. | Off by default for `FLAG_SECURE` so screenshots work unless user enables it. |
| Incomplete Deletion | I | Deleted data lingers after wipe | `wipeAll()` zero-overwrites and deletes all vault files and deletes the Keystore alias; `FirewallController.resetAllState()`, `HistoryViewModel.resetAfterWipe()`, `FirewallViewModel.reloadFromHost()`, and `AppPreferencesViewModel.resetLocal()` clear rules, overrides, alerts, flows, history, and UI preferences in memory. | Flash wear-leveling limits zero-overwrite guarantees, mitigated by deleting the DEK/KEK (crypto-erasure). |
| Tracker Detection Blind Spots | R | User assumes offline tracker blocking stops DoT, DoH, TCP DNS, direct-IP, or HTTPS trackers | Dashboard & Settings explicitly disclose that offline tracker blocking inspects **unencrypted UDP/53 DNS queries only** while the local VPN is active, and cannot inspect Private DNS (DoT), DoH, TCP DNS, direct IPs, or encrypted HTTPS/TLS traffic. | Expected protocol limitation without prohibited TLS interception. |
| Unsupported Android Attribution (API < 29) | S/R | User toggles per-app rules on Android 8–9 expecting blocking | `FirewallStatusSnapshot.perAppAttributionSupported` disables per-app switches and shows an explicit OS-limit notice on Dashboard & Firewall when API < 29. | Expected OS limitation. |
| Misleading Traffic Totals | R | Blocked bytes counted as outbound sent bytes | `PolicyEngine` separates `bytesIn` (received), `bytesOut` (forwarded), `bytesBlocked` (blocked), and `unidentifiedCount`; Dashboard derives `bytesAttemptedOut = bytesOut + bytesBlocked`. | Low. |

## Residual Risks & Honest Limits

- **No sensor access history**: Stock Android does not let third-party apps read another app's camera/microphone usage stream; users are directed to Android's Privacy Dashboard.
- **Package visibility**: Without `QUERY_ALL_PACKAGES`, some installed packages (services, non-launcher apps, other profiles) are invisible to Zelomuro.
- **VPN forwarding permission**: Release builds declare `android.permission.INTERNET` solely so `VpnService` can forward permitted app traffic over `protect()`ed sockets; zero HTTP/analytics/telemetry dependencies exist in `releaseRuntimeClasspath`.
- **Release signing**: Local verification builds and CI artifacts use the debug signing key (`signingConfigs.getByName("debug")`); production signing must be configured with `-PzelomuroRequireReleaseSigning=true` before any public release.

## Out of Scope (M0–M1)

- Rooted or compromised OS kernels / firmware.
- TLS interception, custom root CAs, or packet payload inspection (explicitly prohibited by `AGENTS.md`).
- Physical theft while unlocked.
- Future M2–M4 attack surfaces (VPN bypass, UID reuse, encrypted DB key extraction, malicious rule import files) — to be added before those milestones begin.
