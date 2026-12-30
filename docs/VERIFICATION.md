# Verification Log (Milestones 0–3)

Recorded on 2026-12-30 on Linux (`x86_64`), FVM `4.1.0`, Flutter `3.50.4` stable (Dart `3.14.4`), OpenJDK `17.0.21.1+2`, Android SDK `37.0.0`.

## Milestone 3 automated commands & results

| Command | Directory | Result |
| :--- | :--- | :--- |
| `fvm dart run pigeon --input pigeons/firewall_api.dart` | repo root | Passed — extended `firewall_api.g.dart` and `FirewallApi.g.kt` with tracker rules, alerts, overrides, and monitoring gaps (`pigeon 32.0.0`). |
| `fvm flutter gen-l10n` | repo root | Passed — generated EN and pt (`pt_BR`) localization classes. |
| `./gradlew :app:testDebugUnitTest` | `android/` | Passed — `17/17` Kotlin JVM unit tests (`DnsNameParserTest` 4, `FlowRingBufferTest` 2, `MonitoringGapTrackerTest` 2, `PacketParserTest` 3, `PolicyEngineTest` 3, `TrackerRuleMatcherTest` 3), `0` failures. |
| `fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons` | repo root | Passed — `Formatted 77 files (0 changed)`. |
| `fvm flutter analyze` | repo root | Passed — `No issues found!`. |
| `fvm flutter test` | repo root | Passed — `31/31` Flutter unit/widget tests (incl. `InventoryDiffEngine`, `HistoryStore`, tracker allow-domain undo & re-block in VM + Dashboard widget, `TextScaler.linear(2.0)` in EN & pt-BR across light & dark themes). |
| `fvm flutter build apk --release` | repo root | Passed — built `build/app/outputs/flutter-apk/app-release.apk` (`53.0MB`, 61.4s). |
| `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` | repo root | Passed — **zero new permissions** beyond M2 (`INTERNET`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `POST_NOTIFICATIONS`, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`). |
| `./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath` | `android/` | Passed — zero matches for `firebase\|analytics\|crashlytics\|sentry\|okhttp\|retrofit\|ktor\|gms\|play\|junit`. |

## Previous emulator verification (`Pixel_7_API_35`, Android 15)

| Check | Result |
| :--- | :--- |
| M1 `integration_test/inventory_test.dart` | Passed (`17s`); real `PackageManager` inventory includes `online.prinako.zelomuro`. |
| M1 release APK in airplane mode | Passed (`711ms` cold launch); screenshots captured for onboarding + all 5 tabs. |
| M2 release APK install & cold launch | Passed (`1086ms` cold launch); `m2_01_dashboard_stopped.png` verified. |

## Untested / requires manual verification on a physical Android device

1. **Interactive VPN & tracker DNS REFUSED test**: Enable firewall, generate a cleartext DNS lookup for `tracker.example` from a controlled test app, verify DNS `REFUSED` reply, explainable alert on Dashboard & Activity, and **Allow domain** undo.
2. **VPN revocation & gap marker**: Start a second VPN app while Zelomuro is active and verify immediate transition to *VPN permission revoked* plus an open monitoring gap entry on Activity.
3. **Network transitions & dual-stack IPv6**: Test Wi-Fi ↔ cellular handoffs, system DNS updates, and IPv6 traffic on a real carrier/router.
4. **Independent idle network capture**: Compare idle Zelomuro release traffic against a device baseline in a controlled lab setup.
5. **Production release signing**: Local release APK currently uses the debug signing key (`signingConfigs.getByName("debug")`).
6. **M4 features**: Encrypted persistent storage (SQLCipher + Android Keystore), offline-validated rule file imports, and user-initiated export are not implemented yet.
