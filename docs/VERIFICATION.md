# Verification Log (Milestones 0–4)

Recorded on 2026-12-30 on Linux (`x86_64`), FVM `4.1.0`, Flutter `3.50.4` stable (Dart `3.14.4`), OpenJDK `17.0.21.1+2`, Android SDK `37.0.0`.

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

## Open / Milestone 5 release readiness items

1. **Physical Android device checks**: Interactive VPN consent & active tunnel, tracker DNS `REFUSED` + alert undo, VPN revocation gap entry, Wi-Fi ↔ cellular / IPv6 handoffs, Keystore-backed cold restart persistence, `FLAG_SECURE` Recents hiding, and `Delete all stored data`.
2. **Release trust-anchor public key**: Replace placeholder `RuleImportVerifier.DEFAULT_TRUSTED_PUBKEY_BASE64` with the owner's offline P-256 SPKI release signing key before distributing external signed rule packs.
3. **Production release signing & license**: Configure release keystore (currently debug-signed) and add owner's chosen `LICENSE` file.
4. **Independent idle network capture**: Compare idle release traffic against a device baseline in a controlled lab setup.
