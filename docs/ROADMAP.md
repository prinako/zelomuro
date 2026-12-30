# Development Roadmap

| Milestone | Scope | Status |
| :--- | :--- | :--- |
| **M0 — Initialization & Prototype UI** | FVM + Flutter 3.50.4 setup, `online.prinako.zelomuro`, MVVM + Clean Architecture + Riverpod, EN/pt-BR l10n, M3 light/dark themes from Stitch `DESIGN.md`, bundled OFL fonts, adaptive shield+wall icon & splash, 5-destination UI with labeled synthetic data and truthful protection state, docs, threat model, dependency review. | **Done (this commit)** |
| **M1 — Inventory & Permission Review (in-memory)** | Pigeon bridge to `PackageManager` (`<queries>` launcher intent, no `QUERY_ALL_PACKAGES`), Camera/Microphone/Contacts/Photos/Location mapping (including Limited/Partial states), coverage notices, app details, Android Settings deep links, Privacy Dashboard guidance, auto-refresh on resume, no `INTERNET` in release. | **Done (this commit)** |
| **M2 — Local Firewall & Traffic Analysis** | Explicit consent flow, Android `VpnService` local tunnel (visible notification & stop action, VPN conflict handling, `specialUse:vpn`), IPv4/IPv6 TCP/UDP/DNS forwarding via protected sockets preserving system DNS, per-app allow/block rules bound against UID reuse, optional 500-entry in-memory flow log with explicit Unknown/Shared UID attribution, JUnit + Flutter tests, live Dashboard/Firewall/Activity screens. | **Done (this commit)** |
| **M3 — Local History & Explainable Warnings** | Curated offline bundled tracker rule list (`bundled_tracker_rules.json`, label-boundary matching, preserve-previous-rules on parse failure), DNS `REFUSED` fast-fail, explainable alerts with evidence/uncertainty/one-tap Allow undo, `MonitoringGapTracker`, pure-Dart `InventoryDiffEngine` (no retroactive reconstruction; inferred permission changes labeled), bounded pauseable in-memory `HistoryStore`, searchable unified timeline + per-app timeline, live Settings pause/clear/overrides controls. | **Done (this commit)** |
| **M4 — Encrypted Persistence & Data Lifecycle** | Android Keystore KEK wrapping random AES-256-GCM DEK (`EncryptedVault` atomic temp-write + fsync + rename, `AEADBadTagException` corruption detection, zero-overwrite wipe), persisted preferences & `onboardingSeen`, expiry (`24h`/`7d`/`30d`) and entry limits (`100`/`500`/`1,000`), `FLAG_SECURE` recents/screenshot toggle, `Notification.VISIBILITY_SECRET` lock-screen privacy, offline `SHA256withECDSA` (P-256) signed rule file import preserving previous rules on failure. | **Done (this commit)** |
| **M5 — Release Hardening & Independent Verification** | Signed release pipeline, reproducible dependency audit, independent packet capture against idle baseline and controlled test app, real-device verification across Android versions, accessibility/pt-BR sign-off, license & release channel decision. | Planned |

## Milestone gates

- **Do not** display active protection until the `VpnService` tunnel is actually running and verified.
- **Do not** add `QUERY_ALL_PACKAGES` without reviewing Play policy eligibility and documenting the trade-off.
- **Do not** persist sensitive inventories or traffic history before key protection, deletion, and backup exclusion are tested.
