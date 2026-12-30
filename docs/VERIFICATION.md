# Verification Log (Milestones 0–5 + Corrective Review + Play Store Prep)

Recorded on 2026-12-30 on Linux (`x86_64`), FVM `4.1.0`, Flutter `3.50.4` stable (Dart `3.14.4`), OpenJDK `17.0.21.1+2`, Android SDK `37.0.0`.

## Google Play Store preparation (automated results)

| Command / Check | Result |
| :--- | :--- |
| GitHub Actions CI run `52837811702` (`d0643ee`) | **Passed (`success`)** — full CI audit and build succeeded after tracking the Gradle wrapper. |
| `./tools/build_play_bundle.sh --dry-run` | Passed (exit `0`) — `87` formatted files (`0` changed), `flutter analyze` clean, `38/38` Flutter tests passed, `:app:testDebugUnitTest` exited `0`, zero forbidden runtime SDKs. |
| Release AAB (`build/app/outputs/bundle/release/app-release.aab`) | `49.3MB` (`48M` on disk), R8 + Dart obfuscation + `enableSplit = false` (EN/pt-BR kept together) + `ndk.debugSymbolLevel = "SYMBOL_TABLE"`. SHA-256: `712fd6a49110f3f9f4bc858490ced1914da6766bae5b6855ec47efde35e8fe00`. |
| Deobfuscation & symbols | `build/app/outputs/mapping/release/mapping.txt` (`4.2M`), `build/play_symbols/` (`8.7M`: arm64 `3.1M`, arm `2.6M`, x64 `3.1M`). |
| `./tools/verify_release.sh` (post-AAB Gradle update) | Passed (exit `0`) — R8 APK `53.1MB` (`51M` on disk), SHA-256 `b66a6b5e9d4e78f9c1d5a77d36dbee842f6a3eb004fc62b09610d7d29a93fb06`, exact 6-entry permission allowlist, zero forbidden runtime SDKs. |
| Play Store graphics (`rsvg-convert`) | `docs/playstore/assets/icon_512x512.png` (`512x512`) and `docs/playstore/assets/feature_graphic_1024x500.png` (`1024x500`) rendered and visually inspected. |

## Corrective engineering & production-readiness review (automated results)

| Command | Directory | Result |
| :--- | :--- | :--- |
| `fvm dart run pigeon --input pigeons/firewall_api.dart` | repo root | Passed — regenerated `firewall_api.g.dart` and `FirewallApi.g.kt` with `bytesBlocked`, `unidentifiedCount`, and `perAppAttributionSupported`. |
| `fvm flutter gen-l10n` | repo root | Passed — generated EN and pt (`pt_BR`) localization classes. |
| `fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons` | repo root | Passed — `Formatted 87 files (0 changed)`. |
| `fvm flutter analyze` | repo root | Passed — `No issues found!`. |
| `fvm flutter test` | repo root | Passed — `38/38` Flutter unit/widget tests (incl. `history_store_test` retention & JSON round-trip, `history_view_model_test` vault hydration / inactivity `pruneNow` / wipe reset, `firewall_view_model_test` traffic stats / API < 29 / `reloadFromHost`, `widget_test` API < 29 disabled switches & received/forwarded/blocked/attempted display). |
| `./gradlew --quiet :app:testDebugUnitTest` | `android/` | Passed — `26/26` Kotlin JVM unit tests (`DnsNameParserTest` 4, `FirewallStateSerializerTest` 2, `FlowRingBufferTest` 2, `MonitoringGapTrackerTest` 2, `PacketParserTest` 3, `PolicyEngineTest` 4, `TrackerRuleMatcherTest` 4, `EncryptedVaultTest` 1, `RuleImportVerifierTest` 1, `StorageCryptoTest` 3), `0` failures, `0` skipped. |
| `fvm flutter build apk --release` | repo root | Passed — R8 minified/shrunk `build/app/outputs/flutter-apk/app-release.apk` (`53.1MB`, `51M` on disk, `54.9s`). |
| `sha256sum build/app/outputs/flutter-apk/app-release.apk` | repo root | `109d2d5b628c3c35fe462d52c559413dc48f72e40742285fc06edec58027c924`. |
| `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` | repo root | Passed — exact 6-entry allowlist (`ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `INTERNET`, `POST_NOTIFICATIONS`, `online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`). |
| `./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath` | `android/` | Passed — zero matches for forbidden SDKs/networking libraries. |
| `fvm flutter pub deps --style=compact` & `pubspec.lock` grep | repo root | Passed — only `sync_http 0.3.2` (dev-only via `integration_test`); zero runtime HTTP/Firebase/analytics/crashlytics/sentry/`google_fonts`. |
| `./tools/sign_rules.sh` (`keygen` / `sign` / `verify`) | repo root | Passed — offline ECDSA P-256 round-trip using a temporary keypair (deleted afterward): `Verified OK`. |
| Gradle wrapper Git tracking | repo root | `android/gradlew`, `android/gradlew.bat`, and `android/gradle/wrapper/gradle-wrapper.jar` removed from `android/.gitignore` (fixes CI failure from run `52833372470`). |

### Physical-device verification still outstanding (NOT yet run)

1. Interactive VPN consent, active IPv4/IPv6 TCP/UDP forwarding (including large uploads testing `OP_WRITE` backpressure & EDNS0 UDP/53 responses), and controlled test-app traffic blocking.
2. Persisted firewall policy survival across process death, app restart, legitimate app update (`EXTRA_REPLACING == true`), and device reboot (with Always-On VPN enabled).
3. Rule invalidation after uninstall & reinstall with changed `uid` / `firstInstallTime`.
4. Android 8–9 (API 26–28) device or emulator check confirming disabled per-app switches and OS-limit notice.
5. VPN revocation gap logging, Wi-Fi ↔ cellular handoffs, `setUnderlyingNetworks` transitions, and DNS `REFUSED` (`RCODE=5`) for `tracker.example` with allow-domain undo.
6. Keystore-backed cold-restart persistence of encrypted preferences & history, inactivity expiry after resume, `FLAG_SECURE` Recents hiding, and full `Delete all stored data` wipe verification.
7. Independent idle-vs-baseline network capture over 15+ minutes on an isolated lab network.

## Milestone 5 automated commands & results

| Command | Directory | Result |
| :--- | :--- | :--- |
| `./tools/verify_release.sh` | repo root | Passed (exit `0`) — full M5 release audit gate after Android ICU regex fix. |
| `fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons` | repo root | Passed — `Formatted 86 files (0 changed)`. |
| `fvm flutter analyze` | repo root | Passed — `No issues found!`. |
| `fvm flutter test` | repo root | Passed — `34/34` Flutter unit/widget tests. |
| `./gradlew --quiet :app:testDebugUnitTest` | `android/` | Passed (exit `0`; M4 suite of `22` JVM tests unchanged in M5). |
| `fvm flutter build apk --release` | repo root | Passed — R8 minified/shrunk `build/app/outputs/flutter-apk/app-release.apk` (`53.0MB`, `51M` on disk, `40.0s`). |
| `sha256sum build/app/outputs/flutter-apk/app-release.apk` | repo root | `2deb7b2ac906f0a3f00c352da3a29c7551f18bd3b517ff5285e5b1c154c7f03d`. |
| `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` | repo root | Passed — exact 6-entry allowlist (`ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `INTERNET`, `POST_NOTIFICATIONS`, `online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`). |
| `./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath` | `android/` | Passed — zero matches for forbidden SDKs/networking libraries. |
| `./tools/sign_rules.sh` (`keygen` / `sign` / `verify`) | repo root | Passed — offline ECDSA P-256 round-trip using a temporary keypair in `/tmp` (deleted after test): `Verified OK`, `SIGN_RULES_OK`. |

### R8 Android 15 emulator smoke test (`Pixel_7_API_35`, `emulator-5554`)

| Check | Result |
| :--- | :--- |
| First R8 run (bug caught) | Crashed on startup (`ExceptionInInitializerError` at `FirewallController.<clinit>` / `PatternSyntaxException` in `TrackerRuleMatcher.<clinit>`): Android ICU regex rejected unescaped literal `}` (unlike OpenJDK `java.util.regex`). |
| Regex fix | Escaped `\]` and `\}` in `RULE_ENTRY_REGEX` and `RULES_BLOCK_REGEX` in both `TrackerRuleMatcher.kt` and `RuleImportVerifier.kt`; audited remaining `Regex(` calls in `android/app/src/main/kotlin/`. Rebuilt via `./tools/verify_release.sh`. |
| Re-test install & cold launch | Passed — `Success`, `TotalTime: 1079ms`. |
| Fatal logcat check (`AndroidRuntime:E`, `flutter:E`) | Passed — empty (zero fatal errors or uncaught exceptions). |
| Visual verification — Dashboard (`m5_00_dashboard.png`) | Passed — "Firewall off", neutral card, `110` Monitored apps (`106 system visible`, real inventory count), `0` Blocked, `0` Allowed flows, `0 B` session traffic. |
| Visual verification — Settings vault (`m5_01_settings_vault.png`) | Passed — **Encrypted storage & rules** with emerald **"Vault healthy"** badge, `AES-256-GCM encrypted with Android Keystore key · 134 B`, expiry (`24 hours` / `7 days` / `30 days`), history entry limit (`100` / `500` / `1000 entries`), `Hide in Recents & block screenshots` toggle, `Block bundled tracker domains` ON (`zelomuro-bundled-v1 · 26 local rules loaded · zero downloads`), and `Import signed rules (offline)`. |
| Emulator shutdown | Cleanly shut down after verification. |

## Milestone 4 automated commands & results

| Command | Directory | Result |
| :--- | :--- | :--- |
| `fvm dart run pigeon --input pigeons/storage_api.dart` | repo root | Passed — generated `storage_api.g.dart` and `StorageApi.g.kt` (`pigeon 32.0.0`). |
| `fvm flutter gen-l10n` | repo root | Passed — generated EN and pt (`pt_BR`) localization classes. |
| `./gradlew :app:testDebugUnitTest` | `android/` | Passed — `22/22` Kotlin JVM unit tests (`StorageCryptoTest` 3, `EncryptedVaultTest` 1, `RuleImportVerifierTest` 1, `DnsNameParserTest` 4, `FlowRingBufferTest` 2, `MonitoringGapTrackerTest` 2, `PacketParserTest` 3, `PolicyEngineTest` 3, `TrackerRuleMatcherTest` 3), `0` failures. |
| `fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons` | repo root | Passed — `Formatted 86 files (0 changed)`. |
| `fvm flutter analyze` | repo root | Passed — `No issues found!`. |
| `fvm flutter test` | repo root | Passed — `34/34` Flutter unit/widget tests (incl. `StorageViewModel`, wipe confirmation dialog, tracker alert undo, consent dialog, emerald-only-when-active, `TextScaler.linear(2.0)` in EN & pt-BR across light & dark themes). |
| `fvm flutter build apk --release` | repo root | Passed — built `build/app/outputs/flutter-apk/app-release.apk` (`53.0MB`, 64.8s). |
| `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` | repo root | Passed — **zero new permissions** beyond M2 (`INTERNET`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `POST_NOTIFICATIONS`, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`). |
| `./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath` | `android/` | Passed — zero matches for `firebase\|analytics\|crashlytics\|sentry\|okhttp\|retrofit\|ktor\|gms\|play\|junit`. |

## Previous emulator verification (`Pixel_7_API_35`, Android 15)

| Check | Result |
| :--- | :--- |
| M1 `integration_test/inventory_test.dart` | Passed (`17s`); real `PackageManager` inventory includes `online.prinako.zelomuro`. |
| M1 release APK in airplane mode | Passed (`711ms` cold launch); screenshots captured for onboarding + all 5 tabs. |
| M2 release APK install & cold launch | Passed (`1086ms` cold launch); `m2_01_dashboard_stopped.png` verified. |

## Open owner sign-off & manual verification items

See [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) for the full pre-release checklist. Remaining open items:

1. **Physical Android device checks**: Interactive VPN consent & active tunnel, tracker DNS `REFUSED` + alert undo, VPN revocation gap entry, Wi-Fi ↔ cellular / IPv6 handoffs, Keystore-backed cold restart persistence, `FLAG_SECURE` Recents hiding, and `Delete all stored data`.
2. **Release trust-anchor public key**: Provision the owner's offline P-256 SPKI release signing key via `RULE_TRUST_ANCHOR_SPKI` (`android/rule_trust_anchor.properties` or `-PzelomuroRulePubKey`) before distributing external signed rule packs.
3. **Production release signing & license**: Provision production keystore (`android/key.properties` with `-PzelomuroRequireReleaseSigning=true`; current local APK is debug-signed) and add owner's chosen `LICENSE` file.
4. **Independent idle network capture**: Compare idle release traffic against a device baseline in a controlled lab setup.
