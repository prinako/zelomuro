# Release Checklist (Milestone 5)

## 1. Owner decisions (required before public release)
- [ ] Choose and add root `LICENSE` file (currently omitted; bundled fonts remain SIL OFL 1.1).
- [ ] Choose distribution channel (F-Droid / direct APK / Google Play). If publishing on Google Play, submit the `specialUse` (`vpn`) foreground service declaration with justification and demo video.
- [ ] Generate a production Android signing keystore **outside** the repository, copy `android/key.properties.example` to `android/key.properties` (gitignored), and build with `-PzelomuroRequireReleaseSigning=true`.
- [ ] Generate an offline ECDSA P-256 rule-signing keypair using `tools/sign_rules.sh keygen` (keep private key offline!) and pass `-PzelomuroRulePubKey=<base64>` (or create gitignored `android/rule_trust_anchor.properties`) to replace the placeholder trust anchor.
- [ ] Verify domain/trademark availability before referencing `zelomuro.prinako.online` publicly.

## 2. Automated release audit
Run from the repository root:

```bash
chmod +x tools/verify_release.sh tools/sign_rules.sh
./tools/verify_release.sh -PzelomuroRequireReleaseSigning=true -PzelomuroRulePubKey=<SPKI_BASE64>
```

Confirm:
- Format check, `flutter analyze`, Flutter tests, and Kotlin JVM unit tests all pass.
- `aapt2 dump permissions` matches the exact 6-entry allowlist (`INTERNET`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `POST_NOTIFICATIONS`, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`).
- Zero forbidden runtime SDKs (`firebase`, `analytics`, `crashlytics`, `sentry`, `okhttp`, `retrofit`, `ktor`, `gms`, `play-services`, `junit`) in `releaseRuntimeClasspath`.
- Record the printed SHA-256 checksum of `build/app/outputs/flutter-apk/app-release.apk`.

## 3. Physical-device & independent network verification
- [ ] **Inventory offline check**: Install release APK in airplane mode; verify installed apps list, permission review, coverage notice, and settings refresh on return from Android Settings.
- [ ] **Firewall controlled test app**: Use a controlled test app + endpoint:
  - Allowed app reaches intended destination over IPv4, IPv6, TCP (including multi-segment uploads verifying `OP_WRITE` backpressure), and UDP (including EDNS0 DNS responses).
  - Blocked app receives TCP `RST` / dropped UDP and does not reach the endpoint; verify Received / Forwarded / Blocked / Attempted counters match.
  - Cleartext UDP/53 DNS query for `tracker.example` receives DNS `REFUSED` (`RCODE=5`) and generates an explainable alert with working **Allow domain** undo.
- [ ] **Policy persistence across updates, restarts & reboot**: Block a test app, update it in place (`EXTRA_REPLACING == true`) and confirm rule persists; kill/restart Zelomuro and reboot device (with Always-On VPN if enabled) and confirm rule persists; uninstall & reinstall and confirm rule clears.
- [ ] **Unsupported API < 29 check**: Test on Android 8–9 (API 26–28) emulator/device and confirm per-app switches are disabled with the OS-limit notice.
- [ ] **VPN revocation & network transitions**: Start a second VPN to confirm immediate transition to *VPN permission revoked* and a monitoring gap entry; test Wi-Fi ↔ cellular handoffs and system DNS changes.
- [ ] **Encrypted vault & privacy**: Verify preferences/onboarding survive cold restart; enable **Hide in Recents (`FLAG_SECURE`)** and confirm Recents thumbnail & screenshots are blocked; run **Delete all stored data** and verify clean reset.
- [ ] **Corrupted rule import**: Attempt to import a tampered JSON file and confirm *Signature verification failed* while existing rules remain active.
- [ ] **Idle-vs-baseline network capture**: On an isolated lab router/capture host, compare idle Zelomuro traffic against a device baseline for 15+ minutes and confirm zero app-initiated outbound requests.
- [ ] **Accessibility & localization**: Visually check EN and Brazilian Portuguese at maximum OS display and font size settings.
