# Privacy & Dependency Review (Milestone 0–1)

Reviewed on 2026-12-30 against actual `fvm flutter pub deps --style=compact`, `pubspec.lock`, `./gradlew :app:dependencies --configuration releaseRuntimeClasspath`, `aapt2 dump permissions`, and the merged release `AndroidManifest.xml`.

## Direct Dart dependencies (`app/pubspec.yaml`)

### Runtime dependencies
| Package | Resolved Version | Purpose | Privacy Assessment |
| :--- | :--- | :--- | :--- |
| `flutter` | SDK `3.50.4` | Core UI framework | Local engine; no runtime telemetry. |
| `flutter_localizations` | SDK | EN / pt-BR localization delegates | Local resource bundles only. |
| `material_ui` | `1.14.0` | Flutter 3.50.4 default Material 3 UI package | Local UI library; no network calls. |
| `flutter_riverpod` | `3.5.0` | State management & DI (`Notifier` / `AsyncNotifier`) | Pure state management; no network, no persistence. (Note: `pub deps` lists `flutter_test` in its package graph metadata, which is standard for Riverpod 3.5.0 and adds no runtime telemetry.) |
| `intl` | `0.20.3` | Date/number formatting for EN / pt-BR | Pure formatting library; no network calls. |

### Dev dependencies (not bundled in release APK)
| Package | Resolved Version | Purpose | Privacy Assessment |
| :--- | :--- | :--- | :--- |
| `flutter_test` | SDK | Unit and widget tests | Dev-only. |
| `flutter_lints` | `6.0.0` | Recommended lint rules | Dev-only. |
| `integration_test` | SDK | On-device/emulator test runner | Dev-only. Excluded from release builds via Gradle and ADR-012 registrant strip. |
| `pigeon` | `32.0.0` | Build-time Dart/Kotlin channel codegen | Dev-only; generated code uses standard in-process `BasicMessageChannel`. |

## Transitive Dart package review

Keyword scan against `app/pubspec.lock`:
```bash
grep -niE "firebase|analytics|crashlytics|sentry|google_fonts|http" pubspec.lock
```
Result:
- `url: "https://pub.dev"` (registry metadata only).
- `sync_http 0.3.2` — pulled in **exclusively** by dev dependency `integration_test` → `flutter_driver` → `webdriver` → `sync_http`. Never compiled into release builds.
- **Zero matches** for `firebase`, `analytics`, `crashlytics`, `sentry`, `google_fonts`, or runtime HTTP clients.

Other notable transitive runtime packages:
- `riverpod 3.5.0`, `state_notifier 1.0.0`, `uuid 4.7.0` (used for Riverpod identifiers locally), `crypto 3.0.8` (local hashing only), `fixnum 1.1.1`, `collection 1.19.1`, `meta 1.19.0`, `characters 1.4.1`, `clock 1.1.3`, `cupertino_ui 1.1.8` (pulled by `material_ui`).

## Android Gradle release dependencies (`releaseRuntimeClasspath`)

Keyword scan against `./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath`:
```bash
grep -iE "firebase|analytics|crashlytics|sentry|okhttp|retrofit|ktor|gms|play" /tmp/zelomuro_gradle_deps.txt
```
Result: **zero matches**.

Unique runtime artifact families shipped in release:
- `io.flutter:{flutter_embedding_release,arm64_v8a_release,armeabi_v7a_release,x86_64_release}:1.0.0-9cd60c2018612c4602571f959abc20236181c996`
- `androidx.{activity,annotation,arch.core,collection,concurrent,core,customview,exifinterface,fragment,interpolator,lifecycle,loader,profileinstaller,savedstate,startup,tracing,versionedparcelable,viewpager,window}`
- `org.jetbrains.kotlin:kotlin-stdlib*` (up to `2.4.20`)
- `org.jetbrains.kotlinx:kotlinx-coroutines-*` (`1.7.1`, used by Pigeon 32's `suspend fun`)
- `com.getkeepsafe.relinker:relinker:1.4.5` (native library loader)
- `com.google.guava:listenablefuture:1.0` (AndroidX `concurrent-futures` stub)
- `org.jetbrains:annotations` & `org.jspecify:jspecify:1.0.0`

No advertising SDKs, no Google Play Services, no Firebase, no crash reporters, no HTTP client libraries.

## Merged release manifest & APK permissions

`aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk`:
```
package: online.prinako.zelomuro
permission: online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
uses-permission: name='online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
```

- `android.permission.INTERNET` count in merged release manifests (`processReleaseManifest`, `processReleaseMainManifest`, `outputReleaseAppLinkSettings`): **0**.
- `android.permission.QUERY_ALL_PACKAGES`: **absent** (uses `<queries>` for `MAIN`/`LAUNCHER` and `PROCESS_TEXT` only).
- `android:allowBackup="false"`, `android:fullBackupContent="@xml/backup_rules"`, `android:dataExtractionRules="@xml/data_extraction_rules"`.
- Only `online.prinako.zelomuro.MainActivity` is exported as the launcher activity (plus AndroidX's permission-protected `ProfileInstallReceiver` requiring `android.permission.DUMP`).

> Note: `debug` and `profile` manifests retain `android.permission.INTERNET` from the Flutter template solely for hot reload and DevTools during development.

## Bundled assets & fonts

- `Metrophobic-Regular.ttf` (SIL OFL 1.1)
- `Geist-Variable.ttf` (SIL OFL 1.1)
- `GeistMono-Variable.ttf` (SIL OFL 1.1)
- No remote fonts, no network-loaded images, no `google_fonts` package.

## Development-time tooling telemetry note

The **Flutter CLI** itself (`flutter` / `dart` developer tools, not the Zelomuro app) ships with optional development-time usage analytics managed by Google. Developers who want to disable CLI analytics on their workstation can run:

```bash
fvm flutter --disable-analytics
fvm dart --disable-analytics
```

(The app binary itself contains zero analytics code.)
