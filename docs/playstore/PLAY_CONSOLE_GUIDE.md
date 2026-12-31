# Google Play Console Submission Guide — Zelomuro

Complete reference for preparing **Zelomuro – Privacy Guardian** (`online.prinako.zelomuro`) for Google Play review. Do not publish until all owner sign-off and physical-device checks in [RELEASE_CHECKLIST.md](../RELEASE_CHECKLIST.md) are complete.

---

## 1. Upload Keystore & Play App Signing

Generate a dedicated upload keystore **outside** this repository and enable **Play App Signing** in Play Console:

```bash
keytool -genkeypair -v \
  -keystore "$HOME/keys/zelomuro-upload.jks" \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -alias zelomuro-upload
```

Copy `android/key.properties.example` to `android/key.properties` (gitignored) and fill in the absolute path, alias, and passwords. Never commit `.jks`, `.keystore`, or `key.properties`.

## 2. Offline ECDSA P-256 Rule Trust Anchor

Generate an offline rule-signing keypair **outside** this repository before building the production AAB:

```bash
./tools/sign_rules.sh keygen "$HOME/keys/zelomuro-rules-priv.pem" "$HOME/keys/zelomuro-rules-pub.spki.b64"
```

Store the private key offline. Create gitignored `android/rule_trust_anchor.properties`:

```properties
publicKeySpkiBase64=<contents of zelomuro-rules-pub.spki.b64>
```

(Or pass `-PzelomuroRulePubKey=<SPKI_BASE64>` directly to `tools/build_play_bundle.sh`.)

## 3. Build & Verify the Release App Bundle (AAB)

```bash
./tools/build_play_bundle.sh
```

Upload to Play Console:
- Bundle: `build/app/outputs/bundle/release/app-release.aab`
- R8 deobfuscation file: `build/app/outputs/mapping/release/mapping.txt`
- Record the printed SHA-256 checksum and archive `build/play_symbols/` privately for symbolication.

> Note: `android/app/build.gradle.kts` sets `bundle.language.enableSplit = false` so both English (US) and Brazilian Portuguese remain available via the in-app language picker regardless of device locale, and `ndk.debugSymbolLevel = "SYMBOL_TABLE"` for native crash symbols.

---

## 4. Data Safety Form Answers

| Question | Answer |
| :--- | :--- |
| Does your app collect or share any required user data types? | **No** |
| Data collected | **None** (0 types collected) |
| Data shared | **None** (0 types shared) |
| Is all data processed strictly on-device? | **Yes** — inventory, rules, overrides, and optional history stay inside an AES-256-GCM encrypted vault protected by Android Keystore. |
| Are backups / cloud transfers enabled? | **No** (`allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`) |
| Does the app use any analytics, crash reporting, or advertising SDKs? | **No** (verified on every build by `releaseRuntimeClasspath` audit) |
| Does the app provide a data deletion mechanism? | **Yes** — *Settings → Delete all stored data* overwrites/removes all encrypted vault files, clears in-memory alerts/logs/rules, and deletes the Android Keystore key. |

---

## 5. VpnService Policy Declaration

Google Play strictly restricts `android.net.VpnService` usage. Zelomuro complies as a **user-initiated, local-only device firewall & privacy app** (not a remote VPN service):

- **Core functionality requiring `VpnService`**: Local, on-device outbound traffic filtering under user-configured per-app rules and an offline bundled tracker DNS blocklist.
- **Suggested declaration text**:
  > Zelomuro uses Android's `VpnService` solely to create a local, on-device tunnel that filters outbound traffic initiated by installed apps according to rules chosen by the user (per-app allow/block and an optional offline tracker domain list for unencrypted UDP/53 DNS queries). Zelomuro never operates a remote VPN server, never mirrors or collects traffic, never substitutes a third-party DNS service, never performs TLS interception, and never transmits any data to the developer. Users must accept an explicit in-app disclosure before Android's VPN consent prompt appears. An ongoing notification shows active status with a Stop action.
- **Compliance verification**:
  - Prominent in-app disclosure dialog (`FirewallConsentDialog`) before `VpnService.prepare()`.
  - Visible ongoing notification (`VISIBILITY_SECRET`) with a one-tap **Stop** action.
  - No traffic redirection for monetization, ad manipulation, or remote proxying.
  - `INTERNET` permission is used **only** for forwarding permitted app traffic over `protect()`ed sockets to its real destinations.

---

## 6. Foreground Service Declaration (`specialUse`)

Manifest property: `PROPERTY_SPECIAL_USE_FGS_SUBTYPE = "vpn"`.

- **Suggested declaration text**:
  > Zelomuro runs a user-initiated `specialUse` foreground service (`vpn` subtype) while the local on-device firewall is enabled. It keeps the local `VpnService` TUN loop and NIO packet forwarders alive so user-selected firewall rules continue enforcing, displays an ongoing notification with a Stop action, and shuts down immediately when stopped by the user or revoked by Android.
- **Demo video checklist (30–60 seconds, unedited screen recording)**:
  1. Open Zelomuro **Dashboard** showing *Firewall off*.
  2. Tap **Enable firewall** to show the prominent in-app `VpnService` disclosure dialog.
  3. Tap **Continue** and accept Android's system VPN permission prompt.
  4. Show **Local VPN active** hero state and pull down the notification shade showing the persistent notification with **Stop**.
  5. Open **Firewall**, toggle a sample app rule, then tap **Stop** in the notification to show immediate return to *Firewall off*.

---

## 7. Package Visibility, Permissions & Other Forms

- **Package visibility**: Zelomuro does **not** declare `QUERY_ALL_PACKAGES`. It uses narrow `<queries>` (`MAIN`/`LAUNCHER` and `PROCESS_TEXT`) only. No `QUERY_ALL_PACKAGES` declaration form is required.
- **Declared permissions (exact 6-entry allowlist)**:
  1. `android.permission.INTERNET` (local VPN forwarding only)
  2. `android.permission.ACCESS_NETWORK_STATE` (system DNS & transport detection)
  3. `android.permission.FOREGROUND_SERVICE`
  4. `android.permission.FOREGROUND_SERVICE_SPECIAL_USE` (`vpn`)
  5. `android.permission.POST_NOTIFICATIONS` (optional VPN status notification on Android 13+)
  6. `online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (AndroidX signature permission)
- **Ads**: Contains ads = **No**.
- **Advertising ID**: Uses Advertising ID = **No**.
- **Content Rating (IARC)**: Utility / Tool — no violence, gambling, user-generated content, or location sharing.
- **Target Audience**: 13+ / General audience (not directed at children).
- **Government / Financial / Health / News**: **No** for all.
- **Category**: Tools (or Productivity).
- **Closed Testing Note**: For personal Google Play developer accounts created after Nov 2023, Google requires a 14-day closed test with at least 12 opted-in testers before applying for production access.

---

## 8. Privacy Policy URL

- Public HTTPS URL (GitHub Pages from `docs/site/privacy.html`):
  `https://prinako.github.io/zelomuro/privacy.html`
- Before pasting into Play Console, push the workflow (`.github/workflows/pages.yml`) and enable **GitHub repo → Settings → Pages → Build and deployment → Source: GitHub Actions**.

## 9. Store Graphics Checklist

| Asset | File | Spec |
| :--- | :--- | :--- |
| App icon (512×512 PNG, Nano Banana) | [icon_512x512.png](assets/icon_512x512.png) | 512×512, 32-bit PNG (RGBA), generated via Nano Banana (`image-generator`) and resized via `ffmpeg` (`lanczos`) |
| Feature graphic (1024×500 PNG) | [feature_graphic_1024x500.png](assets/feature_graphic_1024x500.png) | 1024×500 PNG |
| Phone screenshots (5 captured on Android 15 emulator) | [01_dashboard.png](assets/screenshots/01_dashboard.png), [02_apps.png](assets/screenshots/02_apps.png), [03_firewall.png](assets/screenshots/03_firewall.png), [04_activity.png](assets/screenshots/04_activity.png), [05_settings.png](assets/screenshots/05_settings.png) | 1080×1920 PNG (captured from debug-signed release APK on `Pixel_7_API_35`; optionally replace with physical-device captures from the signed production build before launch) |
