# Privacy & Dependency Review (Milestone 0–1)

Reviewed on 2026-12-30 against actual `fvm flutter pub deps --style=compact`, `pubspec.lock`, `./gradlew :app:dependencies --configuration releaseRuntimeClasspath`, `aapt2 dump permissions`, and the merged release `AndroidManifest.xml`.

## Direct Dart dependencies (`pubspec.yaml`)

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

Keyword scan against `pubspec.lock`:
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

## Merged release manifest & APK permissions (Milestone 2)

Declared permissions in `android/app/src/main/AndroidManifest.xml`:
- `android.permission.INTERNET` — required **solely** for `VpnService` to forward permitted app traffic over `protect()`ed sockets to its real destinations. Zelomuro itself makes no independent outbound requests.
- `android.permission.ACCESS_NETWORK_STATE` — reads active network transport and system DNS servers (`LinkProperties.dnsServers`) so no third-party DNS is substituted.
- `android.permission.FOREGROUND_SERVICE` & `android.permission.FOREGROUND_SERVICE_SPECIAL_USE` (`PROPERTY_SPECIAL_USE_FGS_SUBTYPE="vpn"`) — required on Android 14–15 for the visible VPN foreground service.
- `android.permission.POST_NOTIFICATIONS` — runtime permission on Android 13+ for the ongoing VPN status notification and Stop action.
- `online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` — signature-level permission added automatically by AndroidX Core.

Still absent:
- `android.permission.QUERY_ALL_PACKAGES`: **absent** (uses `<queries>` for `MAIN`/`LAUNCHER` and `PROCESS_TEXT` only).
- Location, camera, microphone, contacts, storage, media permissions: **absent**.
- Backups and device transfers remain disabled (`allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`).

`junit:junit:4.13.2` is declared under `testImplementation` only and is excluded from the release APK classpath.

### Milestone 3 check
- **Zero** new Android manifest permissions added in M3.
- **Zero** new runtime Dart or Gradle dependencies added in M3 (bundled rules ship offline in `android/app/src/main/res/raw/bundled_tracker_rules.json`).

### Milestone 4 check
- **Zero** new Android manifest permissions added in M4 (rule picker uses system `ACTION_OPEN_DOCUMENT`, no storage permission).
- **Zero** new runtime Dart or Gradle dependencies added in M4 (encryption uses built-in `AndroidKeyStore` + `javax.crypto` AES-256-GCM; signature checks use built-in `java.security` `SHA256withECDSA`).
- Lock-screen privacy enabled via `Notification.VISIBILITY_SECRET`; Recents/screenshot blocking available via `FLAG_SECURE`.

### Milestone 5 & corrective review check (2026-12-30)
- Added `network_security_config.xml` (`cleartextTrafficPermitted="false"`, system CAs only).
- Enabled R8 minification, resource shrinking, and `android.util.Log.v/d/i` stripping in release builds.
- Added `tools/verify_release.sh` enforcing the exact 6-entry APK permission allowlist and forbidden-SDK check on every release build.
- Re-audited `pubspec.lock` (`fvm flutter pub deps --style=compact`) and Gradle `releaseRuntimeClasspath`:
  - `pubspec.lock` contains only `sync_http 0.3.2` pulled exclusively by dev dependency `integration_test` → `flutter_driver` → `webdriver`. Zero runtime HTTP, Firebase, analytics, crashlytics, sentry, or `google_fonts` packages.
  - `releaseRuntimeClasspath` returned zero matches for `firebase|analytics|crashlytics|sentry|okhttp|retrofit|ktor|com.google.android.gms|play-services|junit`.
- **Zero** new Android manifest permissions and **zero** new runtime dependencies added in M5 or the corrective engineering pass.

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


### ADR-021 Jiumi Feature Rewrite & Rust Core Review (2027-01-02)
- **Added Android Gradle runtime dependencies**:
  - `dev.rikka.shizuku:api:13.1.5` & `dev.rikka.shizuku:provider:13.1.5` (Apache 2.0, open-source IPC bridge for user-authorized Shizuku backend; zero telemetry/analytics/HTTP).
- **Added Manifest permissions (2 entries, exact allowlist updated to 8)**:
  - `moe.shizuku.manager.permission.API_V23` (opt-in Shizuku IPC authorization).
  - `android.permission.RECEIVE_BOOT_COMPLETED` (restores persisted firewall/monitoring state after reboot or app update).
- **Still absent**: `QUERY_ALL_PACKAGES`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `MANAGE_EXTERNAL_STORAGE`, location, camera, microphone, contacts.
- **Rust native libraries (`rust/`, Apache 2.0)**:
  - `libzelomuro_core.so` (`arm64-v8a`, 2.0 MB) and `libzelomuro_shell.so` (`arm64-v8a`, 296 KB).
  - Zero networking/HTTP/telemetry crates (`serde`, `serde_json`, `thiserror`, `sha2`, `aes-gcm`, `rand`, `hex`, `base64`, `zeroize`, `zip`, `csv`, `rusqlite` bundled, `jni`, `libc`).
  - Jiumi's GitHub update checker is **explicitly omitted** (zero app-initiated outbound traffic).
