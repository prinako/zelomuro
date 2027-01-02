# Zelomuro – Privacy Guardian

**Your data. Your rules.** · *Seus dados. Suas regras.*

Zelomuro is an Android-first, local-only privacy application built with Flutter (MVVM + Clean Architecture + Riverpod) and Kotlin native integration via Pigeon.

> **Current status (milestone 5 hardening complete):** Installed app inventory, permission review, stock-Android local `VpnService` firewall, offline tracker rules with explainable alerts and undo, monitoring gap tracking, searchable unified/per-app timeline, Keystore-wrapped AES-256-GCM encrypted storage, wipe/expiry/limit controls, `FLAG_SECURE`, offline `SHA256withECDSA` rule import verification, R8 shrinking, `network_security_config.xml`, and reproducible release audit tooling (`tools/verify_release.sh`, `tools/sign_rules.sh`) are complete. See `docs/RELEASE_CHECKLIST.md` for owner sign-off items before public release.

## Privacy guarantees

- No backend, accounts, telemetry, advertising SDKs, analytics, remote crash reporting, or remote configuration.
- No remote fonts or runtime asset downloads (Metrophobic, Geist, and Geist Mono are bundled locally under SIL OFL 1.1).
- `android.permission.INTERNET` is used **solely** so the local `VpnService` can forward permitted app traffic over `protect()`ed sockets to its real destination; no third-party DNS is substituted and Zelomuro makes no independent requests.
- No `QUERY_ALL_PACKAGES` permission (uses `<queries>` for launchable apps).
- Android backups and device transfers are disabled (`allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`).
- Preferences, firewall policies, domain overrides, custom signed rules, and inventory history are stored in an AES-256-GCM encrypted vault (`AndroidKeyStore`-wrapped random DEK) with configurable retention, pause, and wipe-all. The optional 500-entry metadata flow log stays in memory only (off by default).
- GitHub Actions CI (`.github/workflows/ci.yml`) runs formatting, static analysis, Flutter tests, Kotlin JVM unit tests, R8 release APK build, exact 6-entry permission allowlist, forbidden-SDK dependency scan, and offline rule-signing verification.
- Google Play Store preparation (`docs/playstore/` and `tools/build_play_bundle.sh`) provides the AAB build/audit script, `512x512` icon, `1024x500` feature graphic, EN/pt-BR store listings, privacy policies, and Play Console Data Safety / `VpnService` / `specialUse` declaration guide.

## Repository layout

```
.
├── AGENTS.md                 # Project rules, product identity, current status
├── README.md                 # This overview
├── .github/workflows/ci.yml  # GitHub Actions CI build and privacy audit
├── .fvmrc                    # Pinned Flutter SDK (3.50.4 stable)
├── android/                  # Kotlin native code, manifests, adaptive icon, splash
├── assets/fonts/             # Bundled OFL fonts + license texts
├── integration_test/         # On-device / emulator integration test
├── lib/                      # Core, simulation, l10n, and feature modules
├── pigeons/                  # Pigeon schema for Flutter ↔ Kotlin boundary
├── test/                     # Unit and widget tests
├── tools/                    # Release verification and offline rule-signing scripts
└── docs/
    ├── ARCHITECTURE.md
    ├── DECISIONS.md
    ├── DESIGN_IMPLEMENTATION.md
    ├── PRIVACY_DEPENDENCY_REVIEW.md
    ├── ROADMAP.md
    ├── THREAT_MODEL.md
    ├── VERIFICATION.md
    └── design/DESIGN.md      # Archived Google Stitch design system
```

## Development commands

From the repository root (using FVM 4.1.0 / Flutter 3.50.4):

```bash
fvm dart run pigeon --input pigeons/inventory_api.dart
fvm flutter gen-l10n
fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons
fvm flutter analyze
fvm flutter test
fvm flutter build apk --release
```

## License

Zelomuro is licensed under the [Apache License, Version 2.0](LICENSE) (see [NOTICE](NOTICE) for third-party attributions). Bundled fonts are licensed under SIL Open Font License 1.1 (see `assets/fonts/*/OFL.txt` and the in-app **About → Open-source & font licenses** page).

## Website reference

`zelomuro.prinako.online` is a branding reference only. The app never contacts it automatically.
