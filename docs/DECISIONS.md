# Architecture & Design Decisions (ADR Log)

## ADR-001: Flutter 3.50.4 via FVM with `material_ui`
- **Decision**: Pin Flutter `3.50.4` (Dart `3.14.4`, latest cached stable) in `.fvmrc` and keep the template's `material_ui` package (`^1.1.0`, resolved `1.14.0`).
- **Context**: Flutter 3.50.4 ships `package:material_ui/material_ui.dart` by default and `gen-l10n` emits imports referencing it.
- **Consequence**: `l10n.yaml` omits the deprecated `synthetic-package` flag; localization output lives in `lib/l10n/`.

## ADR-002: Dashboard Baseline — Stitch Concept 1 ("Sentinel Shield")
- **Decision**: Use Stitch Concept 1 ("Sentinel Shield") from project `13215457562896242928` as the Dashboard layout baseline; rename "Aegis On-Device" to **Zelomuro** everywhere. Leave the Stitch project untouched.
- **Context**: Concept 1 best separates Observed, Inferred risk, and OS limit findings. Concept 2's "0 remote calls" claim was not copied because metadata cannot prove that for an unimplemented firewall.
- **Consequence**: Apps, Firewall, Activity, and Settings screens are derived from the Stitch component sheets and `DESIGN.md`.

## ADR-003: Truthful Protection State & `Simulated<T>` Wrapper
- **Decision**: Display "Protection unavailable — firewall arrives in milestone 2" with a disabled button and neutral styling (never emerald/"Active"). Wrap all synthetic data in `Simulated<T>` and show `SimulatedBanner` on Dashboard, Firewall, and Activity. Use the real inventory count for *Monitored apps*.
- **Context**: `AGENTS.md` forbids simulated security claims.

## ADR-004: Contrast-Safe Light Theme Primary & Emerald
- **Decision**: Keep dark-theme `#3B82F6` (primary) and `#10B981` (protected) on `#0B1120`; use Stitch `DESIGN.md`'s light-theme `#005AC2` (primary) and `#006C49` (protected) on `#F8FAFC`/`#FFFFFF`.
- **Context**: `#3B82F6` on white is ~3.7:1, below WCAG AA for normal text.

## ADR-005: `minSdk = 26` and Adaptive Vector Icon Only
- **Decision**: Set `minSdk = 26` (Android 8.0), replace template PNG mipmaps with an adaptive vector shield-and-wall icon (`ic_launcher_foreground.xml` + `ic_launcher_monochrome.xml` on `#0B1120`), and configure Android 12+ splash styles in `values-v31` / `values-night-v31`.

## ADR-006: Bundled OFL Fonts (No `google_fonts`)
- **Decision**: Bundle `Metrophobic-Regular.ttf`, `Geist-Variable.ttf`, and `GeistMono-Variable.ttf` locally with their `OFL.txt` files registered in `LicenseRegistry`.
- **Context**: `google_fonts` fetches fonts over the network at runtime, violating the no-outbound-request rule.

## ADR-007: Minimal Dependencies & Pigeon 32
- **Decision**: Runtime deps limited to `flutter_riverpod`, `intl`, `flutter_localizations`, and `material_ui`. Dev deps limited to `pigeon`, `flutter_lints`, `integration_test`, and `flutter_test`. No `go_router` (using `NavigationBar` + `IndexedStack`).

## ADR-008: Package Visibility via `<queries>` (No `QUERY_ALL_PACKAGES`)
- **Decision**: Declare `<intent>` queries for `MAIN`/`LAUNCHER` apps (plus Flutter's `PROCESS_TEXT`). Display a coverage notice noting that Android visibility rules may hide other apps.

## ADR-009: Privacy Dashboard Guidance (No Private/System Intent)
- **Decision**: `openPrivacySettings()` launches `Settings.ACTION_PRIVACY_SETTINGS` with fallback to `Settings.ACTION_SETTINGS`. Do **not** use `ACTION_VIEW_PERMISSION_USAGE` (which requires the system permission `START_VIEW_PERMISSION_USAGE`). Provide plain-language navigation steps to Privacy Dashboard.

## ADR-010: Onboarding on Every Cold Start (In-Memory Milestone)
- **Decision**: Show a skippable 3-page onboarding on cold start, also replayable from Settings.
- **Context**: Milestone 1 intentionally avoids persisting any preferences to disk (including a "seen onboarding" flag).

## ADR-011: Local `git init` Only; License Undecided
- **Decision**: Initialize a local Git repository with no remote and no push. Do not add a root `LICENSE` file while the owner's license choice remains undecided; include only the font OFL license texts.

## ADR-012: Release Registrant Workaround for `integration_test` (Flutter 3.50.4)
- **Decision**: Strip `dev.flutter.plugins.integration_test.IntegrationTestPlugin` from a release-only copy of `GeneratedPluginRegistrant.java` during `compileReleaseJavaWithJavac` in `android/app/build.gradle.kts`.
- **Context**: In Flutter 3.50.4, `flutter_tools` writes `dev_dependency` plugins (`integration_test`) into `src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`, while `PluginHandler.kt` intentionally omits `dev_dependency` plugins from the `release` classpath, breaking `assembleRelease`.
- **Consequence**: Debug, profile, and `integration_test` builds remain untouched; release builds exclude `integration_test` while preserving any future runtime plugins. Re-check and remove this workaround once Flutter fixes registrant generation upstream.

## ADR-013: Flatten Flutter Project to Repository Root
- **Decision**: Move the Flutter project from `app/` directly to the repository root (`./`), keeping documentation in `docs/`.
- **Context**: Simplifies running `fvm flutter` commands and matches the standard single-app Flutter repository layout requested by the owner.
- **Consequence**: `app/.gitignore` is merged into root `.gitignore`, boilerplate `app/README.md` is removed, and all docs reference root-relative paths.

## ADR-014: Pure Kotlin NIO Local Firewall (`VpnService`) & Optional Flow Log
- **Decision**: Implement Milestone 2's local firewall using pure Kotlin NIO (`Selector`, `SocketChannel`, `DatagramChannel`, `VpnService.protect()`) inside `ZelomuroVpnService` (`foregroundServiceType="specialUse"`, subtype `"vpn"`). Exclude only Zelomuro itself; enforce deny rules inside the tunnel (TCP RST / UDP drop). Preserve active network DNS servers from `LinkProperties.dnsServers`. Keep rules and the optional 500-entry flow log (OFF by default) strictly in memory.
- **Context**: Avoids native C/Rust complexity until profiling justifies it, prevents VPN-exclusion bypasses, guarantees no third-party DNS substitution, and obeys Android 14–15 foreground service rules.
- **Consequence**: Adds `INTERNET`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, and `POST_NOTIFICATIONS` permissions (`QUERY_ALL_PACKAGES` remains absent). Unknown UIDs default to Allow and are flagged explicitly. Per-app rules bind to `(packageName, uid, firstInstallTime)` to avoid carryover across reinstalls.

## ADR-015: JUnit JVM Test Dependency Only
- **Decision**: Add `testImplementation("junit:junit:4.13.2")` in `android/app/build.gradle.kts` to unit-test `PacketParser`, `DnsNameParser`, `PolicyEngine`, and `FlowRingBuffer` directly on the JVM.
- **Consequence**: Zero impact on the release APK classpath or permissions.

## ADR-016: Bundled Offline Tracker Rules, DNS REFUSED & Inferred Diff Labels
- **Decision**: Ship a curated offline JSON rule list (`res/raw/bundled_tracker_rules.json`) parsed by pure Kotlin with preserve-previous-rules error handling, label-boundary subdomain matching, and reversible user allow-domain overrides. Reply with DNS `REFUSED` (`RCODE=5`) for blocked tracker lookups. Track monitoring gaps explicitly and label permission diffs between scans as *inferred*.
- **Consequence**: Zero new Android permissions and zero new runtime dependencies in M3; encrypted disk persistence remains deferred to M4.

## ADR-017: Keystore-Wrapped AES-256-GCM Vault Instead of SQLCipher
- **Decision**: Implement Milestone 4 encrypted storage using Android's built-in `AndroidKeyStore` (AES-256-GCM KEK wrapping a random 256-bit DEK) and `javax.crypto` (`AES/GCM/NoPadding`) with atomic file writes and zero-overwrite deletion, rather than bundling native SQLCipher binaries.
- **Context**: Delivers strong authenticated encryption at rest with zero new runtime dependencies, zero APK native-library bloat, full JVM testability, and explicit `AEADBadTagException` corruption detection. Re-evaluate SQLCipher only if complex indexed SQL queries become necessary.

## ADR-018: Offline `SHA256withECDSA` (P-256) Rule Import Verification
- **Decision**: Verify user-selected local rule packs (`ACTION_OPEN_DOCUMENT`, max 512 KB) offline with standard `java.security.Signature` (`SHA256withECDSA` over a canonical sorted payload). Placeholder SPKI public key is used until the owner supplies an offline release signing key (no private key is committed). Any parse or signature failure leaves active rules untouched.

## ADR-019: Release Hardening, R8 Shrinking & Externalized Signing Config
- **Decision**: Enable R8 minification (`isMinifyEnabled = true`), resource shrinking (`isShrinkResources = true`), `Log.v/d/i` stripping (`proguard-rules.pro`), and `network_security_config.xml` (`cleartextTrafficPermitted="false"`, system CAs only) in release builds. Externalize release signing (`android/key.properties`, fail-fast with `-PzelomuroRequireReleaseSigning=true`) and rule trust anchor (`-PzelomuroRulePubKey` / `android/rule_trust_anchor.properties`), paired with reproducible `tools/verify_release.sh` and offline `tools/sign_rules.sh`.
- **Consequence**: Secrets and owner-only keys never enter Git; release APKs shrink cleanly while keeping Pigeon DTOs/APIs intact.

## ADR-020: Corrective engineering pass (Gradle wrapper, VPN reliability, vault wiring, retention, stats honesty)
- **Decision**:
  1. Un-ignore `android/gradlew`, `android/gradlew.bat`, and `android/gradle/wrapper/gradle-wrapper.jar` in `android/.gitignore` so GitHub Actions CI and clean clones can run `./gradlew` reliably.
  2. Introduce `VaultStore` (shared process-wide `EncryptedVault` singleton) and `FirewallStateSerializer` (pure-Kotlin JSON without `org.json` or fragile regexes) so `ZelomuroVpnService`, `FirewallController`, and `StorageHostApiImpl` persist/hydrate policies, domain overrides, and toggles across restarts, process deaths, and reboots — while pruning stale rules on uninstall (`!EXTRA_REPLACING`) or binding change, and preserving valid rules across legitimate updates (`EXTRA_REPLACING == true` or unchanged `(uid, firstInstallTime)`).
  3. Harden `ZelomuroVpnService` (`Os.poll` 300ms idle loop, `stopForegroundCompat()` on error, duplicate-start guard, `setUnderlyingNetworks`, change-only status ticks) and NIO forwarders (selector-thread-only key operations, bounded 64 KB `OP_WRITE` backpressure queue with FIN drain in `TcpForwarder`, 4096-byte EDNS0 buffer in `UdpForwarder`).
  4. Separate `bytesIn` (received), `bytesOut` (forwarded), `bytesBlocked` (blocked), `bytesAttemptedOut` (`bytesOut + bytesBlocked`), `unidentifiedCount`, and `perAppAttributionSupported` (`Build.VERSION.SDK_INT >= 29`). Disable per-app switches and show honest OS-limit / tracker-coverage notices (unencrypted UDP/53 only) in EN and pt-BR.
  5. Wire `HistoryViewModel` to `history.enc` with dynamic retention enforcement (`updateRetention`, `pruneNow` on app resume/Activity refresh) and full wipe-all reset across native & Flutter layers.
- **Consequence**: Resolves all 13 findings from the independent source-code review with zero new permissions and zero new runtime dependencies. Physical-device validation remains required before any public release.


## ADR-021: Jiumi Feature Rewrite with Rust Native Engine & Opt-In Enhanced Mode (2027-01-02)

- **Decision**: Port all local monitoring, analytics, 25-permission center, `chain3` VPN-less firewall, DNS-only domain logging, app profiling, freeze/suspend/backup/uninstall, and SAF ZIP/CSV export features of Jiumi (Apache 2.0) into Zelomuro, keeping stock Android (`minSdk = 26`) as a zero-privilege baseline and gating deep shell-probe features behind opt-in **Enhanced Mode (`API 30+`, `arm64-v8a`)**.
- **Rust Native Workspace (`rust/`)**: Performance- and memory-safety-critical subsystems run in Rust (`libzelomuro_core.so` 2.0 MB + `libzelomuro_shell.so` 296 KB): `zelomuro-net` (IPv4/IPv6 + TCP/UDP/DNS + tracker matcher), `zelomuro-probe-engine` (zero-copy Perfetto `.pftrace`, `/proc/net`, `dumpsys`, `am_proc_start`, disk spool), `zelomuro-analytics` (11-table SQLite encrypted with `VaultStore`'s AES-256-GCM DEK, 30-day reports/heatmap/anomalies, streaming ZIP/CSV export), `zelomuro-adb` (ADB wire framing, RSA-2048 struct encoding, AES-128-GCM pairing cipher/HKDF), and `zelomuro-shell-launcher` (memory-safe privilege drop to `uid 2000` / `u:r:shell:s0`).
- **Privacy Preserved**:
  - Jiumi's GitHub update checker is **omitted** (zero app-initiated outbound traffic).
  - No `QUERY_ALL_PACKAGES` and no broad storage permissions added.
  - Permission allowlist expanded strictly to add `moe.shizuku.manager.permission.API_V23` (Shizuku `13.1.5`, Apache 2.0) and `android.permission.RECEIVE_BOOT_COMPLETED` (reboot recovery).
  - Monitoring SQLite snapshots are encrypted with the existing Keystore-wrapped DEK and erased by `wipeAllData()`.
