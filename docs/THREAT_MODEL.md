# Threat Model (Milestone 0–1: Inventory-Only Build)

## Scope

This threat model covers Zelomuro `0.1.0+1`: the local-only, in-memory installed app inventory and permission review build. Future firewall (`VpnService`), rule import, and encrypted persistence threats are noted as planned controls for M2–M4.

## Assets

1. **User's installed app inventory & permission states** — reveals installed apps, habits, sensitive tools, banking/medical/journalism apps.
2. **User's privacy preferences & trust** — accurate representation of protection status and OS limits.
3. **App integrity** — assurance that release builds contain no hidden telemetry, remote calls, or unwanted permissions.
4. **Device stability & responsiveness** — `PackageManager` scans and icon decoding must not freeze or OOM the device.

## Adversaries & Threat Actors

- **Malicious or curious co-installed apps** attempting to infer Zelomuro data via backups, shared storage, exported components, or IPC.
- **Network observers / rogue Wi-Fi** (relevant once network features exist; zero exposure in M1 if no network permission exists).
- **Supply-chain threats** via transitive Dart/Gradle dependencies or remote assets.
- **Physical / device-transfer exposure** via Android cloud backups or device-to-device migration.
- **Misleading UI / user confusion** (e.g., assuming protection is active when no firewall exists, or assuming a permission grant proves sensor use).

## Trust Boundaries

1. **Flutter UI ↔ Kotlin Host (`Pigeon`)**: In-process `BasicMessageChannel`, strongly typed DTOs, no external IPC.
2. **Zelomuro ↔ Android OS (`PackageManager`, `Settings` intents)**: OS enforces package visibility (`<queries>`) and intent resolution.
3. **Zelomuro ↔ Build / Dependency Supply Chain**: `pubspec.lock`, Gradle `releaseRuntimeClasspath`, bundled font assets.
4. **Zelomuro ↔ Android Backup / Transfer Framework**: Blocked via `allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`.

## STRIDE Analysis

| Threat | Category | Scenario | Mitigation in M0–M1 | Residual Risk |
| :--- | :--- | :--- | :--- | :--- |
| Spoofing | S | Malicious app spoofs another app's icon or name in inventory UI | Labels/icons come directly from `PackageManager`; package name is always shown in monospace alongside the label. | An app can still choose a deceptive display label in its own manifest; monospace package name mitigates confusion. |
| Spoofing (UI) | S | User believes VPN firewall is active | Hero card explicitly says "Protection unavailable — coming in milestone 2", button is disabled, never uses emerald styling. Widget test asserts this. | Low. |
| Tampering | T | Malicious dependency injects runtime tracking or modifies manifest | Minimal direct deps, no `google_fonts`/Firebase/analytics, `aapt2` and merged manifest verified to contain zero `INTERNET` permission. | Supply-chain risk remains for future updates; repeat audits on every dependency change. |
| Repudiation | R | User cannot tell why a permission or event is shown | Every permission state explains meaning (e.g., "not allowed now" covers denied and ask-every-time); simulated events are tagged `Simulated`. | Low. |
| Information Disclosure | I | Inventory leaks via cloud backup, device transfer, or disk logs | Strictly in memory (no DB/SharedPreferences/files), `allowBackup="false"`, `backup_rules.xml` & `data_extraction_rules.xml` exclude all domains, `avoid_print` lint enabled. | OS-level memory dumps on rooted/compromised devices or screenshots/recents preview are out of scope for stock Android apps (recents flag can be evaluated later). |
| Information Disclosure | I | Inventory leaks over network | No `INTERNET` permission in release manifest; no backend; bundled fonts only. | None from Zelomuro itself in release builds. |
| Denial of Service | D | Large installed app count or oversized icon drawable freezes UI or OOMs | `loadInventory()` runs on a single-thread executor off the main thread; `loadAppIcon()` clamps size to `24..256` and catches `OutOfMemoryError`; Dart icon cache is LRU-bounded to 128 entries. | Very large icon drawables could still fail to decode gracefully (fallback initial shown). |
| Elevation of Privilege | E | Over-privileged manifest (`QUERY_ALL_PACKAGES`, `INTERNET`, exported components) | Only `MainActivity` is exported (required launcher activity); `<queries>` uses `MAIN`/`LAUNCHER` + `PROCESS_TEXT`; no dangerous or network permissions requested. | `<queries>` intentionally exposes launcher-visible apps; non-launcher/hidden system apps may not appear (disclosed via coverage notice). |

## Residual Risks & Honest Limits

- **No active network protection**: M1 cannot block or inspect traffic.
- **No sensor access history**: Stock Android does not let third-party apps read another app's camera/microphone usage stream; users are directed to Android's Privacy Dashboard.
- **Package visibility**: Without `QUERY_ALL_PACKAGES`, some installed packages (services, non-launcher apps, other profiles) are invisible to Zelomuro.
- **Debug/profile manifests**: Template `debug/` and `profile/` manifests include `INTERNET` for Flutter tooling (hot reload, DevTools). Only `release` builds exclude `INTERNET`.
- **Release signing**: Local verification builds use the debug signing key (`signingConfigs.getByName("debug")`); production signing must be configured before any public release.

## Out of Scope (M0–M1)

- Rooted or compromised OS kernels / firmware.
- TLS interception, custom root CAs, or packet payload inspection (explicitly prohibited by `AGENTS.md`).
- Physical theft while unlocked.
- Future M2–M4 attack surfaces (VPN bypass, UID reuse, encrypted DB key extraction, malicious rule import files) — to be added before those milestones begin.
