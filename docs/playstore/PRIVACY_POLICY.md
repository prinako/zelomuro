# Privacy Policy — Zelomuro – Privacy Guardian

**Effective date:** December 30, 2026  
**Application ID:** `online.prinako.zelomuro`  
**Developer:** Prinako  
**Reference website:** `zelomuro.prinako.online` (verify domain ownership before publishing)

## 1. Zero Data Collection

Zelomuro does **not** collect, transmit, store on external servers, sell, or share any personal or device data.

- No accounts or sign-in.
- No backend servers or cloud processing.
- No analytics, telemetry, advertising SDKs, or remote crash reporting.
- No remote configuration, update checks, or automatic list downloads.

## 2. How Data Stays on Your Device

All information processed by Zelomuro remains strictly on your Android device:

- **App inventory & permissions**: Read locally using Android's `PackageManager` and kept in memory only for display and change comparison.
- **Encrypted local vault**: Preferences, firewall rules, domain overrides, optional imported rule lists, and optional inventory change history are encrypted locally using AES-256-GCM with a key protected by Android Keystore.
- **Optional live flow log**: Disabled by default. When enabled, stores up to 500 connection metadata entries strictly in memory (never packet payloads).
- **Backups disabled**: Android cloud backups and device-to-device transfers are disabled (`allowBackup="false"`).

## 3. Use of `VpnService` and `INTERNET` Permission

Zelomuro requests `android.permission.INTERNET` **solely** so Android's `VpnService` can forward permitted app traffic over `protect()`ed sockets to each app's intended destination after you explicitly enable the firewall.

- Zelomuro never operates a remote VPN server.
- Zelomuro never redirects traffic through a third-party DNS service.
- Zelomuro never intercepts TLS or installs custom root certificates.
- Zelomuro makes no independent outbound requests of its own.

## 4. Other Permissions

- `ACCESS_NETWORK_STATE`: Reads active network type and system DNS servers locally.
- `FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_SPECIAL_USE` (`vpn`): Keeps the user-initiated local firewall active with a visible ongoing notification and Stop button.
- `POST_NOTIFICATIONS`: Optional runtime permission on Android 13+ to display the active firewall notification.

Zelomuro does **not** request `QUERY_ALL_PACKAGES`, location, camera, microphone, contacts, or storage permissions.

## 5. Offline Rule Imports

If you choose to import a custom tracker rule file, Android's system file picker (`ACTION_OPEN_DOCUMENT`) is used locally. The file is validated offline using an ECDSA P-256 signature and schema check; if invalid, existing rules remain unchanged.

## 6. Retention & Deletion

You control your local history in **Settings**:

- Configure automatic expiry (`24 hours`, `7 days`, or `30 days`) and entry limit (`100`, `500`, or `1,000` entries).
- Pause event recording at any time.
- Hide Zelomuro from Recents and block screenshots (`FLAG_SECURE`).
- Tap **Delete all stored data** to overwrite and remove all encrypted vault files, clear in-memory alerts/logs/rules, and delete the Android Keystore key. Uninstalling Zelomuro also removes all local app data.

## 7. Contact

Questions or privacy reports can be submitted at `https://github.com/prinako/zelomuro/issues`.

Public webpage URL (GitHub Pages): `https://prinako.github.io/zelomuro/privacy.html`.
