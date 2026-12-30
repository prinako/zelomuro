# Verification Log (Milestone 0–1)

Recorded on 2026-12-30 on Linux (`x86_64`), FVM `4.1.0`, Flutter `3.50.4` stable (Dart `3.14.4`), OpenJDK `17.0.21.1+2`, Android SDK `37.0.0`, emulator `Pixel_7_API_35` (Android 15, `1080×1920 @ 420dpi`).

## Automated commands and results

| Command | Directory | Result |
| :--- | :--- | :--- |
| `fvm use 3.50.4 --force` | repo root | Passed — pinned Flutter `3.50.4` stable in `.fvmrc`. |
| `fvm dart run pigeon --input pigeons/inventory_api.dart` | repo root | Passed — generated `inventory_api.g.dart` and `InventoryApi.g.kt` (`pigeon 32.0.0`). |
| `fvm flutter gen-l10n` | repo root | Passed — generated EN and pt (`pt_BR`) localization classes in `lib/l10n/`. |
| `fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons` | repo root | Passed — `Formatted 65 files (0 changed)`. |
| `fvm flutter analyze` | repo root | Passed — `No issues found!`. |
| `fvm flutter test` | repo root | Passed — `24/24` tests passed (permission rules, repository mapping & LRU icon cache, `AppsViewModel` filtering/search/refresh-on-resume/error, 5-destination shell, honest unavailable protection hero, simulated banners on Dashboard/Firewall/Activity, pt-BR copy, `TextScaler.linear(2.0)` no-overflow in EN & pt-BR across light & dark themes). |
| `fvm flutter build apk --release` | repo root | Passed — built `build/app/outputs/flutter-apk/app-release.apk` (`52.4MB`) after ADR-012 release registrant strip for `integration_test`. |
| `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` | repo root | Passed — only `online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. |
| `grep -c "android.permission.INTERNET" <merged release manifests>` | repo root | Passed — `0` across `processReleaseManifest`, `processReleaseMainManifest`, and `outputReleaseAppLinkSettings`. |
| `fvm flutter pub deps --style=compact` + `grep` on `pubspec.lock` | repo root | Passed — zero Firebase/analytics/crashlytics/sentry/google_fonts; only `sync_http` (dev-only via `integration_test`→`webdriver`). |
| `./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath` | `android/` | Passed — zero matches for `firebase\|analytics\|crashlytics\|sentry\|okhttp\|retrofit\|ktor\|gms\|play`. |

## Emulator verification (`Pixel_7_API_35`, Android 15)

| Check | Result |
| :--- | :--- |
| `fvm flutter test integration_test/inventory_test.dart -d emulator-5554` | Passed — `All tests passed!` (17s); loaded real `PackageManager` inventory via Pigeon/Kotlin and scrolled to `online.prinako.zelomuro`. |
| Install release APK (`adb install -r`) with `airplane_mode_on=1` | Passed — cold launch `TotalTime: 711ms`; screenshots captured across onboarding, Dashboard (light & dark), Apps, Firewall, Activity, and Settings. |

## Untested / requires manual verification

The following items were **not** executed automatically and should be checked manually before any public release:

1. **Physical Android device testing**: Install the release APK on a real phone, open an app's Android Settings from `AppDetailScreen`, change a permission (e.g., Camera or Photos partial access), return to Zelomuro, and confirm the list refreshes automatically.
2. **Android Privacy Dashboard flow**: Confirm the **Open privacy settings** button and step-by-step guidance match OEM menu wording on target devices (Pixel, Samsung, etc.).
3. **Deleted package / restricted profile edge cases**: Uninstall an app while viewing its detail screen or test inside a work profile.
4. **Independent idle network observation**: Monitor device traffic against a baseline in a controlled lab setup (in addition to verifying zero `INTERNET` permission in the merged release manifest).
5. **Production release signing**: Current local release APK uses the debug signing key (`signingConfigs.getByName("debug")`).
6. **Large-text visual review on real hardware**: Confirm pt-BR and EN layouts at the largest OS display + font size settings.
7. **Firewall / VPN, traffic analysis, persistence, and rule import tests**: Deferred to milestones M2–M4 (not implemented yet).
