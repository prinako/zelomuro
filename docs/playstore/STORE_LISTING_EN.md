# Google Play Store Listing — English (US)

## App name (27 / 30 characters)
```
Zelomuro – Privacy Guardian
```

## Short description (75 / 80 characters)
```
On-device Android privacy guard, permission review, and local VPN firewall.
```

## Full description (≤ 4,000 characters)
```
Your data. Your rules.

Zelomuro is an on-device Android privacy guardian built to help you inspect what installed apps can access, control outbound traffic with a local VPN firewall, and keep sensitive history strictly under your control.

ZERO CLOUD · ZERO TELEMETRY
• No accounts, no backend, no analytics, no advertising SDKs, and no remote crash reporting.
• All fonts, icons, and bundled tracker rules ship inside the app with zero automatic downloads.
• Android cloud backups and device transfers are disabled.
• Preferences, firewall policies, domain overrides, and optional inventory history stay in an AES-256-GCM encrypted vault protected by Android Keystore.

APP INVENTORY & PERMISSION REVIEW
• Reviews apps visible in the current profile using Android's PackageManager (without requesting QUERY_ALL_PACKAGES).
• Shows requested versus granted permissions for camera, microphone, contacts, photos & videos (including selected-photo access), and location (precise vs. approximate & background flag).
• Opens each app's Android settings directly and refreshes automatically when you return.

LOCAL-ONLY VPN FIREWALL
Zelomuro uses Android's VpnService strictly on your device to filter outbound traffic under your rules:
• Per-app allow and block rules bound to app UID and install timestamp, preserved across legitimate updates and restarts, and cleared on uninstall/reinstall.
• Optional offline tracker domain list for blocking unencrypted UDP/53 DNS queries with explainable alerts and one-tap Allow domain undo.
• Preserves your active network's system DNS servers — never routes traffic to a developer VPN or third-party DNS service.
• Explicit in-app consent dialog, persistent status notification with Stop button, and honest monitoring gap tracking when stopped or revoked.
• Optional live flow log (metadata only, never packet payloads, off by default, kept strictly in memory).

HONEST ABOUT LIMITS
• A permission grant does not prove sensor use. Check Android's Privacy Dashboard for camera and microphone access history.
• On Android 8–9 (API < 29), Android does not expose per-app connection attribution (getConnectionOwnerUid), so per-app switches are disabled on those devices while unencrypted UDP/53 tracker blocking remains available.
• Offline tracker blocking inspects unencrypted UDP/53 DNS queries only. It cannot inspect Private DNS (DoT), DNS-over-HTTPS (DoH), TCP DNS, direct IP connections, or encrypted HTTPS/TLS payloads.
• Zelomuro never performs TLS interception or installs custom root certificates.
• Permitted apps can still send data to their destinations, and blocking a connection cannot undo earlier data sharing.
• Delete all stored data anytime from Settings, wiping encrypted vault files, in-memory alerts/logs, and the Android Keystore key.
```

## Release notes (`0.1.0+1`, ≤ 500 characters)
```
Initial release of Zelomuro – Privacy Guardian:
• On-device app inventory & sensitive permission review (no QUERY_ALL_PACKAGES).
• Local-only Android VpnService firewall with per-app rules preserved across updates & restarts.
• Offline bundled tracker list for unencrypted UDP/53 DNS with explainable alerts & one-tap undo.
• Keystore-wrapped AES-256-GCM vault, configurable retention, FLAG_SECURE toggle, offline ECDSA P-256 rule import, and full wipe-all.
• English (US) and Brazilian Portuguese.
```
