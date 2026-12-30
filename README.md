# Zelomuro – Privacy Guardian

**Your data. Your rules.** · *Seus dados. Suas regras.*

Zelomuro is an Android-first, local-only privacy application built with Flutter (MVVM + Clean Architecture + Riverpod) and Kotlin native integration via Pigeon.

> **Current status (milestone 1 — inventory only):** Installed application inventory and permission review are implemented in memory using Android `PackageManager`. The local firewall, traffic analysis, and persistent history are **not implemented yet**; prototype UI sections showing those concepts are explicitly labeled as simulated.

## Privacy guarantees

- No backend, accounts, telemetry, advertising SDKs, analytics, remote crash reporting, or remote configuration.
- No remote fonts or runtime asset downloads (Metrophobic, Geist, and Geist Mono are bundled locally under SIL OFL 1.1).
- No `android.permission.INTERNET` permission in the inventory-only release build.
- No `QUERY_ALL_PACKAGES` permission (uses `<queries>` for launchable apps).
- Android backups and device transfers are disabled (`allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`).
- All milestone 1 data (inventory, icon cache, theme, locale) stays in memory only.

## Repository layout

```
.
├── AGENTS.md                 # Project rules, product identity, current status
├── README.md                 # This overview
├── .fvmrc                    # Pinned Flutter SDK (3.50.4 stable)
├── app/                      # Flutter application (online.prinako.zelomuro)
│   ├── android/              # Kotlin native code, manifests, adaptive icon, splash
│   ├── assets/fonts/         # Bundled OFL fonts + license texts
│   ├── integration_test/     # On-device / emulator integration test
│   ├── lib/                  # Core, simulation, l10n, and feature modules
│   ├── pigeons/              # Pigeon schema for Flutter ↔ Kotlin boundary
│   └── test/                 # Unit and widget tests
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

From `app/` (using FVM 4.1.0 / Flutter 3.50.4):

```bash
fvm dart run pigeon --input pigeons/inventory_api.dart
fvm flutter gen-l10n
fvm dart format --output=none --set-exit-if-changed lib test integration_test pigeons
fvm flutter analyze
fvm flutter test
fvm flutter build apk --release
```

## License

Project license: **undecided** (no root `LICENSE` file yet). Bundled fonts are licensed under SIL Open Font License 1.1 (see `app/assets/fonts/*/OFL.txt` and the in-app **About → Open-source & font licenses** page).

## Website reference

`zelomuro.prinako.online` is a branding reference only. The app never contacts it automatically.
