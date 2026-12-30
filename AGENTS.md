# Zelomuro – Privacy Guardian

Zelomuro is Prinako’s Android privacy project. This is a planning handoff. Inspect the repository before assuming any feature exists. The license and release channel remain undecided. Preserve existing work and conventions. Keep this file current as the owner makes decisions.

## Product identity

- Use **Zelomuro** for the launcher label and in navigation. Use **Zelomuro – Privacy Guardian** where a full title fits.
- Android application ID and default namespace for a new app are `online.prinako.zelomuro`. Use `zelomuro` for the Flutter package and repository name.
- The proposed website is `zelomuro.prinako.online`. Treat it as a branding reference only. Do not contact it automatically. Domain and trademark availability remain unverified.
- Keep the product name unchanged across locales. Use “Your data. Your rules.” in US English and “Seus dados. Suas regras.” in Brazilian Portuguese. Store user-facing copy in Flutter localization resources.

## Google Stitch and Flutter design

Preserve the existing layouts and five navigation destinations (Dashboard, Apps, Firewall, Activity and Settings). Apply the name consistently to the launcher, splash screen, onboarding, dashboard, settings and About screen. Use a minimalist shield with a wall motif for the icon. Bundle assets locally.

Use Material 3 with light and dark themes. Keep blue `#3B82F6` for primary actions, emerald `#10B981` for active protection and navy `#0B1120` for the dark background. Pair status colors with text and icons. Verify contrast and check both locales at large text sizes. Keep simulated activity clearly labeled in prototypes.

## Owner's goals

Help people see what installed apps can access, understand where their data may be going, block unwanted traffic and investigate possible spyware. The person using the phone controls protection and history. Explain each finding in plain language and offer a reversible action.

## Nonnegotiable privacy boundary

- No backend, accounts, telemetry, advertising SDKs, analytics, remote crash reporting, cloud inference, remote configuration or developer access to device data. No app-initiated update checks, connectivity probes, external reputation lookups, remote fonts or automatic list downloads.
- Inventory, decisions, traffic analysis, rules, alerts and logs stay on the device. Ship local rules with releases. If imports are added, let users select files locally, validate signatures and formats offline, and preserve the previous rules on failure.
- The firewall may forward traffic initiated by other apps to their intended destinations under user policy. Never mirror traffic, send it to a developer VPN or substitute a third-party DNS service. Explain that permitted apps can still send data. Blocking a connection cannot undo earlier disclosure.
- No TLS interception, custom root certificates, packet payload storage, stealth monitoring or privilege workarounds. Use synthetic test data. Never paste real inventories, captures, keys or logs into AI tools, issues or commits.
- Keep sensitive history out of backups, device transfers, diagnostic logs and lock-screen previews. Minimize stored fields. Provide pause, deletion, storage limits and automatic expiry. Defer export until explicitly requested.
- Review transitive dependencies and merged release manifests. Verify release builds through independent network observation. A missing backend alone cannot establish zero telemetry.

## Proposed scope and architecture

Start on stock Android without root or device-owner privileges. Prefer Flutter with MVVM for screens and Kotlin for native APIs, connected through a typed interface such as Pigeon. Reuse the project's state management. Keep network processing outside the UI. Consider Rust only after profiling. For persistent sensitive history, evaluate SQLCipher with a random database key protected by Android Keystore. Avoid persistence until protection and deletion are tested.

### 1. Inventory and permission review

List apps visible in the current profile using PackageManager. Show app name, package, version, and requested versus granted permissions for camera, microphone, contacts, photos and location. Distinguish denied, limited and unknown where observable. A grant does not prove use. Show coverage limitations honestly. Avoid QUERY_ALL_PACKAGES by default and review eligibility before expanding visibility.

Open the selected app's Android settings for permission changes and refresh on return. Guide users to Android's Privacy Dashboard for sensor history. Do not promise direct permission revocation or a full sensor event stream. Handle deleted packages, unavailable settings, empty results and restricted profiles.

### 2. Local firewall and traffic analysis

After explicit user consent, use Android VpnService with visible protection status and a stop action. Explain conflicts with another active VPN in the same profile. Route covered traffic through the local filter. Excluding an app from the VPN can let it bypass filtering. Enforce deny rules inside the filter.

Start with per-app allow and block. Add Wi-Fi and cellular policies, temporary rules, IP and domain lists later. Attribute TCP and UDP flows using supported APIs where possible. Handle unknown or shared UIDs explicitly. Never guess an app from an IP. Avoid carrying rules across unrelated reinstalls or UID reuse.

Show time, app when known, destination IP and port, protocol, observable domain if available, byte counts, action and reason. Make detailed logging optional. Encrypted DNS and shared infrastructure limit domain identification. Metadata cannot establish which private fields were sent.

### 3. Local history and warnings

Support searchable per-app timelines for observed installs, updates, removals, permission changes between scans and network decisions. Mark monitoring gaps. Separate observed events from inferred changes. Avoid reconstructing events before monitoring began.

Use explainable local rules first. Example alert — “A connection matched a tracker list. It was blocked. Review the rule or allow this destination.” Show evidence, uncertainty and a way to undo the action. A permission or traffic spike alone cannot establish spyware. Defer machine learning and numerical scores until validated against false positives.

## Verification checklist

- Inventory milestone works in airplane mode. Verify no INTERNET permission in the merged release manifest for an inventory-only build. Check permission refresh on a real phone or emulator.
- Firewall milestone tests IPv4, IPv6, DNS, TCP, UDP, network transitions, VPN revocation, service failure and restart. Identify any unprotected interval. Never display active protection when the tunnel is down.
- Compare idle release traffic against a device baseline. Use a controlled test app and endpoint to confirm allowed traffic arrives, blocked traffic does not, and no independent app requests appear. Record test limits.
- Check deletion, expiry, backup exclusions and absence of sensitive diagnostics. Test corrupted rule imports and storage failures before release.

## Starting a development session

Read existing instructions, inspect the working tree and summarize current implementation, gaps and assumptions. If asked only to plan, stop after the plan. For implementation, start with milestone 1 unless directed otherwise. Keep the first slice in memory. Include tests, report actual commands and results, and distinguish untested behavior. Do not publish, upload or push changes without authorization.

## References

- [Android VPN guide](https://developer.android.com/develop/connectivity/vpn)
- [Package visibility](https://developer.android.com/training/package-visibility)
- [Android Privacy Dashboard](https://support.google.com/android/answer/13530434)
- [Google Play package visibility policy](https://support.google.com/googleplay/android/answer/10158779)
- [Antigravity workspace instructions](https://antigravity.google/docs/learn/prompting/)

## Current status & decisions (updated 2026-12-30)

- **Milestone status**: M0–M5 engineering hardening and the corrective engineering review (ADR-020) are complete: Gradle wrapper tracked for CI, shared `VaultStore` wired to `ZelomuroVpnService`/`FirewallController`/`StorageHostApiImpl`, `FirewallStateSerializer` persistence across restarts/reboots and legitimate updates (`EXTRA_REPLACING == true`), `Os.poll` idle TUN loop, selector-thread-only NIO ops with bounded 64 KB TCP `OP_WRITE` backpressure, 4096-byte UDP EDNS0 buffer, accurate Received/Forwarded/Blocked/Attempted & unidentified traffic stats, API < 29 disabled per-app switches & OS-limit notice, honest UDP/53-only tracker coverage copy, encrypted history persistence with inactivity retention pruning (`pruneNow`), and full wipe-all reset across native & Flutter. Automated verification passed (`38/38` Flutter, `26/26` Kotlin JVM, R8 APK `53.1MB`, exact 6-entry permission allowlist, zero forbidden runtime SDKs). Owner sign-off items (production signing keystore, offline P-256 trust anchor, `LICENSE`, physical-device checks, API < 29 device test, and independent idle-baseline network capture) remain open.
- **Toolchain**: Git remote `origin` (`https://github.com/prinako/zelomuro.git`) on `main` (do not push without authorization). FVM `4.1.0` pins Flutter `3.50.4` stable (Dart `3.14.4`) via `.fvmrc`. Android `minSdk = 26`, `applicationId` and `namespace` are `online.prinako.zelomuro`, launcher label is `Zelomuro`.
- **Architecture & state**: MVVM with Clean Architecture in Flutter using `flutter_riverpod` (`3.5.0`) and `material_ui` (Flutter 3.50.4 default Material package). Native Kotlin bridge uses Pigeon `32.0.0` (`pigeons/inventory_api.dart`).
- **Design & contrast**: Dashboard baseline follows Stitch Concept 1 ("Sentinel Shield") from project `13215457562896242928` (archived in `docs/design/DESIGN.md`, renamed from "Aegis On-Device" to Zelomuro). Dark mode uses `#3B82F6` primary / `#10B981` protected / `#0B1120` background; light mode uses `#005AC2` primary / `#006C49` protected for WCAG AA text contrast. Fonts (`Metrophobic`, `Geist`, `GeistMono`) are bundled locally under SIL OFL 1.1.
- **Honest states**: Dashboard displays "Protection unavailable" with a disabled button and neutral styling (never emerald/"Active"). Simulated prototype data is wrapped in `Simulated<T>` and accompanied by `SimulatedBanner`; *Monitored apps* uses the real inventory count.
- **Visibility & settings**: Uses `<queries>` for `MAIN`/`LAUNCHER` apps (plus `PROCESS_TEXT`), without `QUERY_ALL_PACKAGES`. Opens Android Privacy Settings with fallback to Settings and provides manual Privacy Dashboard navigation guidance (no system-only `ACTION_VIEW_PERMISSION_USAGE` intent).
- **Onboarding & persistence**: Skippable 3-page onboarding runs on cold start and is replayable from Settings (no disk persistence in M1). Backups and device transfers are disabled via `allowBackup="false"`, `backup_rules.xml`, and `data_extraction_rules.xml`.
- **Open owner decisions**: Software license (`LICENSE` file omitted; only font OFL texts included) and release channel/signing key remain undecided.
- **Docs**: See `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/THREAT_MODEL.md`, `docs/PRIVACY_DEPENDENCY_REVIEW.md`, `docs/DECISIONS.md`, `docs/DESIGN_IMPLEMENTATION.md`, and `docs/VERIFICATION.md`.
