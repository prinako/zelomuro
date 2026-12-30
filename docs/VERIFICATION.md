# Verification Log (Milestones 0–2)

Recorded on 2026-12-30 on Linux (`x86_64`), FVM `4.1.0`, Flutter `3.50.4` stable (Dart `3.14.4`), OpenJDK `17.0.21.1+2`, Android SDK `37.0.0`, emulator `Pixel_7_API_35` (Android 15, `1080×1920 @ 420dpi`).

## Milestone 2 automated commands & results

| Command | Directory | Result |
| :--- | :--- | :--- |
| `fvm dart run pigeon --input pigeons/firewall_api.dart` | repo root | Passed — generated `firewall_api.g.dart` and `FirewallApi.g.kt` (`pigeon 32.0.0`). |
| `fvm flutter gen-l10n` | repo root | Passed — generated EN and pt (`pt_BR`) localization classes. |
| `./gradlew :app:testDebugUnitTest` | `android/` | Passed — `11/11` Kotlin JVM unit tests (`PacketParserTest` 3, `DnsNameParserTest` 3, `PolicyEngineTest` 3, `FlowRingBufferTest` 2), `0` failures. |
| `fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons` | repo root | Passed — `Formatted 70 files (0 changed)`. |
| `fvm flutter analyze` | repo root | Passed — `No issues found!`. |
| `fvm flutter test` | repo root | Passed — `26/26` Flutter unit/widget tests (incl. `FirewallViewModel`, consent dialog before start, emerald-only-when-active, revoke state reset, `TextScaler.linear(2.0)` in EN & pt-BR across light & dark themes). |
| `fvm flutter build apk --release` | repo root | Passed — built `build/app/outputs/flutter-apk/app-release.apk` (`52.8MB`, 42.3s). |
| `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` | repo root | Passed — only `INTERNET`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `POST_NOTIFICATIONS`, and `online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (no `QUERY_ALL_PACKAGES`, no camera/mic/contacts/location/storage). |
| `./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath` | `android/` | Passed — zero matches for `firebase\|analytics\|crashlytics\|sentry\|okhttp\|retrofit\|ktor\|gms\|play\|junit`. |

## Emulator checks (`Pixel_7_API_35`, Android 15)

| Check | Result |
| :--- | :--- |
| M1 `integration_test/inventory_test.dart` | Passed (`17s`); real `PackageManager` inventory includes `online.prinako.zelomuro`. |
| M1 release APK in airplane mode | Passed (`711ms` cold launch); screenshots captured for onboarding + all 5 tabs. |
| M2 release APK install & cold launch | Passed (`1086ms` cold launch); `m2_01_dashboard_stopped.png` verified (real 110 apps, 0 blocked, 0 allowed, 0 B session traffic, neutral "Firewall off"). |

## Untested / requires manual verification on a physical Android device

1. **Interactive VPN consent & active tunnel test**: Tap *Enable firewall* → confirm consent dialog → accept Android's system VPN dialog → confirm emerald *Local VPN active* status, persistent notification with *Stop* action, and real traffic flowing for an allowed app vs blocked (RST/dropped) for a blocked app.
2. **VPN revocation & conflict behavior**: Start a second VPN app while Zelomuro is active and verify immediate transition to *VPN permission revoked* (no false green state).
3. **Network transitions & dual-stack IPv6**: Test Wi-Fi ↔ cellular handoffs, system DNS updates, and IPv6 traffic on a real carrier/router.
4. **Independent idle network capture**: Compare idle Zelomuro release traffic against a device baseline in a controlled lab setup to confirm zero app-initiated requests.
5. **Physical device permission refresh & Privacy Dashboard wording**: Change a permission in Android Settings, return, and confirm auto-refresh.
6. **Production release signing**: Local release APK currently uses the debug signing key (`signingConfigs.getByName("debug")`).
7. **M3–M4 features**: Tracker lists, persistent history, encrypted storage (SQLCipher + Keystore), and offline-validated rule imports are not implemented yet.
