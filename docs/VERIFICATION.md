# Verification Log (Milestones 0–5)

Recorded on 2026-12-30 on Linux (`x86_64`), FVM `4.1.0`, Flutter `3.50.4` stable (Dart `3.14.4`), OpenJDK `17.0.21.1+2`, Android SDK `37.0.0`.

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
