// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Zelomuro';

  @override
  String get appFullTitle => 'Zelomuro – Privacy Guardian';

  @override
  String get appTagline => 'Your data. Your rules.';

  @override
  String get onDeviceBadge => '100% On-Device · No Cloud';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navApps => 'Apps';

  @override
  String get navFirewall => 'Firewall';

  @override
  String get navActivity => 'Activity';

  @override
  String get navSettings => 'Settings';

  @override
  String get simulatedBannerTitle => 'Simulated preview';

  @override
  String get simulatedBannerBody =>
      'These figures and events are synthetic prototype data. Real network monitoring arrives in milestone 2.';

  @override
  String get simulatedTag => 'Simulated';

  @override
  String get unavailableTag => 'Unavailable';

  @override
  String get comingInMilestone2 => 'Coming in milestone 2';

  @override
  String get statusObserved => 'Observed';

  @override
  String get statusInferredRisk => 'Inferred risk';

  @override
  String get statusOsLimit => 'OS limit';

  @override
  String get statusBlocked => 'Blocked';

  @override
  String get statusGap => 'Monitoring gap';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionSkip => 'Skip';

  @override
  String get actionNext => 'Next';

  @override
  String get actionGetStarted => 'Open Zelomuro';

  @override
  String get actionDone => 'Done';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionClearSearch => 'Clear search';

  @override
  String get actionInspectApp => 'Inspect app';

  @override
  String get actionReviewRules => 'Review rules';

  @override
  String get actionOpenAndroidSettings => 'Open Android settings';

  @override
  String get actionOpenPrivacySettings => 'Open privacy settings';

  @override
  String get actionRefresh => 'Refresh';

  @override
  String get onboardingTitle1 => 'See what apps can access';

  @override
  String get onboardingBody1 =>
      'Zelomuro reviews installed apps visible in this profile and shows requested versus granted permissions for camera, microphone, contacts, photos, and location.';

  @override
  String get onboardingTitle2 => 'Everything stays on this device';

  @override
  String get onboardingBody2 =>
      'No account, no cloud, no telemetry, and no third-party DNS. When enabled, the local Android VpnService filters traffic solely on this device. Policies and optional history stay in a local encrypted vault; the optional flow log stays in memory only.';

  @override
  String get onboardingTitle3 => 'Honest about limits';

  @override
  String get onboardingBody3 =>
      'A permission grant does not prove use. Permitted apps can still send data, and blocking a connection cannot undo earlier sharing.';

  @override
  String onboardingStepSemantics(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get dashboardProtectionTitle => 'Protection unavailable';

  @override
  String get dashboardProtectionSubtitle => 'Local firewall is not built yet';

  @override
  String get dashboardProtectionBody =>
      'No traffic is being intercepted or blocked. The Android VpnService firewall is planned for milestone 2. Zelomuro never reports active protection when the tunnel is unavailable.';

  @override
  String get dashboardEnableProtection => 'Enable protection';

  @override
  String get dashboardProtectionUnavailableNote =>
      'Unavailable in milestone 1 (inventory only).';

  @override
  String get dashboardMetricMonitored => 'Monitored apps';

  @override
  String get dashboardMetricMonitoredReal => 'Real inventory count';

  @override
  String get dashboardMetricMonitoredLoading => 'Loading…';

  @override
  String get dashboardMetricMonitoredError => 'Unavailable';

  @override
  String dashboardMetricMonitoredSubtitle(int systemCount) {
    return '$systemCount system visible';
  }

  @override
  String get dashboardMetricBlocked => 'Blocked (24h)';

  @override
  String get dashboardMetricTrackers => 'Trackers';

  @override
  String get dashboardMetricTraffic => 'Traffic (24h)';

  @override
  String get dashboardTrafficTitle => 'Network traffic (simulated)';

  @override
  String dashboardTrafficCaption(
    String hour,
    String down,
    String up,
    int blocked,
  ) {
    return '$hour · $down ↓ · $up ↑ · $blocked blocked';
  }

  @override
  String get dashboardRange1h => '1H';

  @override
  String get dashboardRange6h => '6H';

  @override
  String get dashboardRange24h => '24H';

  @override
  String get dashboardTapBarHint => 'Tap a bar to inspect';

  @override
  String get dashboardNow => 'Now';

  @override
  String get dashboardAttentionTitle => 'Requires attention (simulated)';

  @override
  String get dashboardRecentEventsTitle => 'Recent privacy events (simulated)';

  @override
  String get appsTitle => 'Apps';

  @override
  String get appsSearchHint => 'Search by name or package';

  @override
  String get appsShowSystem => 'Show system apps';

  @override
  String get appsSortLabel => 'Sort';

  @override
  String get appsSortName => 'Name (A–Z)';

  @override
  String get appsSortGrants => 'Most sensitive grants';

  @override
  String get appsSummaryTitle => 'Sensitive permission grants';

  @override
  String appsCoverageNotice(int count) {
    return 'Showing $count apps visible to Zelomuro. Android package visibility rules may hide other apps in this profile.';
  }

  @override
  String get appsGrantDoesNotProveUse =>
      'A permission grant does not prove the app uses it. Android does not let apps read another app\'s camera or microphone history — check the Privacy dashboard.';

  @override
  String get appsLoading => 'Reading installed apps from Android…';

  @override
  String get appsEmpty => 'No apps match your current filter.';

  @override
  String get appsErrorTitle => 'Could not load app inventory';

  @override
  String get appsErrorBody =>
      'Android did not return package information. Check that this build is running on Android and try again.';

  @override
  String get appsSystemBadge => 'System';

  @override
  String get appsNoSensitiveGrants => 'No reviewed permissions granted';

  @override
  String appsGrantsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count granted',
      one: '1 granted',
      zero: '0 granted',
    );
    return '$_temp0';
  }

  @override
  String get appsRefreshOnReturnNote =>
      'Inventory refreshes automatically when you return from Android settings.';

  @override
  String get appDetailTitle => 'App details';

  @override
  String get appDetailPackage => 'Package';

  @override
  String get appDetailVersion => 'Version';

  @override
  String get appDetailTargetSdk => 'Target SDK';

  @override
  String get appDetailInstalled => 'First installed';

  @override
  String get appDetailUpdated => 'Last updated';

  @override
  String get appDetailTypeUser => 'User app';

  @override
  String get appDetailTypeSystem => 'System app';

  @override
  String get appDetailPermissionsTitle => 'Reviewed permissions';

  @override
  String get appDetailPermissionsNote =>
      'Zelomuro cannot revoke permissions directly. Open Android settings to change them; the list refreshes when you return.';

  @override
  String get appDetailPrivacyDashboardGuidance =>
      'Android does not provide a public shortcut for apps to open the Privacy dashboard directly. Open privacy settings, then go to Settings › Security & privacy › Privacy › Privacy dashboard.';

  @override
  String get appDetailNotFound =>
      'This app is no longer installed or visible in this profile.';

  @override
  String get appDetailSettingsUnavailable =>
      'Android could not open that settings screen on this device.';

  @override
  String get appDetailVersionUnknown => 'Unknown';

  @override
  String get appDetailBackgroundLocation =>
      'Includes background location access';

  @override
  String get appDetailLegacyStorage => 'Granted via legacy storage permission';

  @override
  String get permCamera => 'Camera';

  @override
  String get permMicrophone => 'Microphone';

  @override
  String get permContacts => 'Contacts';

  @override
  String get permPhotos => 'Photos & videos';

  @override
  String get permLocation => 'Location';

  @override
  String get permStateAllowed => 'Allowed';

  @override
  String get permStateAllowedPrecise => 'Allowed (precise)';

  @override
  String get permStateLimited => 'Limited';

  @override
  String get permStateLimitedPhotos => 'Limited (selected photos)';

  @override
  String get permStateLimitedLocation => 'Limited (approximate)';

  @override
  String get permStateNotAllowed => 'Not allowed now';

  @override
  String get permStateNotAllowedDetail =>
      'Requested, currently denied or set to ask every time';

  @override
  String get permStateNotRequested => 'Not requested';

  @override
  String get permStateUnknown => 'Unknown';

  @override
  String get permStateUnknownDetail =>
      'Permission data could not be determined from PackageManager';

  @override
  String get firewallTitle => 'Firewall';

  @override
  String get firewallUnavailableTitle => 'Local firewall unavailable';

  @override
  String get firewallUnavailableBody =>
      'Per-app filtering with Android VpnService arrives in milestone 2. No VPN tunnel is created and no traffic is blocked in this build.';

  @override
  String get firewallDisclosureTitle => 'Important limits';

  @override
  String get firewallDisclosureBody =>
      'Even when the firewall is available, permitted apps can still send data to their destinations. Blocking a connection cannot undo data that was already shared.';

  @override
  String get firewallSampleRulesTitle => 'Planned per-app policies (simulated)';

  @override
  String get firewallWifiLabel => 'Wi-Fi';

  @override
  String get firewallMobileLabel => 'Mobile';

  @override
  String get firewallRuleHint => 'Controls are disabled until milestone 2.';

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityUnavailableNote =>
      'Live network logging and persistent history are not implemented yet. Entries below are synthetic examples showing how observed events, inferred risks, and monitoring gaps will be separated.';

  @override
  String get activityFilterAll => 'All';

  @override
  String get activityFilterObserved => 'Observed';

  @override
  String get activityFilterInferred => 'Inferred';

  @override
  String get activityFilterGaps => 'Gaps';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearanceSection => 'Appearance & language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System default';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageEn => 'English (US)';

  @override
  String get settingsLanguagePtBr => 'Português (Brasil)';

  @override
  String get settingsInMemoryNote =>
      'Theme and language choices stay in memory only in milestone 1 and reset when the app restarts.';

  @override
  String get settingsHistorySection => 'History & data';

  @override
  String get settingsHistoryPause => 'Pause event recording';

  @override
  String get settingsHistoryExpiry => 'Automatic expiry';

  @override
  String get settingsHistoryDelete => 'Delete stored history';

  @override
  String get settingsHistoryUnavailable =>
      'No history is persisted in milestone 1.';

  @override
  String get settingsPrivacySection => 'Privacy & transparency';

  @override
  String get settingsPrivacyStatement => 'Privacy commitments';

  @override
  String get settingsPrivacyStatementSub =>
      'No backend, no telemetry, no INTERNET in release';

  @override
  String get settingsOnboardingReplay => 'Replay introduction';

  @override
  String get settingsOnboardingReplaySub =>
      'Review Zelomuro\'s goals and limits';

  @override
  String get settingsAbout => 'About Zelomuro';

  @override
  String get settingsAboutSub => 'Version, tagline, and open-source licenses';

  @override
  String get privacyTitle => 'Privacy commitments';

  @override
  String get privacyBodyNoCloud =>
      'Zelomuro has no backend, accounts, analytics, advertising SDKs, telemetry, remote crash reporting, or remote configuration.';

  @override
  String get privacyBodyNoNetwork =>
      'The inventory-only release build does not request the android.permission.INTERNET permission. All fonts and assets are bundled locally.';

  @override
  String get privacyBodyInMemory =>
      'In milestone 1, the app inventory, icon cache, theme, and language live strictly in memory. Android backups and device transfers are disabled.';

  @override
  String get privacyBodyLimits =>
      'This app cannot observe sensor usage inside other apps, inspect encrypted traffic, or guarantee spyware detection.';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutDescription =>
      'An on-device Android privacy guardian designed to help you see what installed apps can access, understand limits honestly, and stay in control of your data.';

  @override
  String get aboutReferenceSite =>
      'Reference website (not contacted automatically): zelomuro.prinako.online';

  @override
  String get aboutLicenses => 'Open-source & font licenses';

  @override
  String get aboutLicenseStatus =>
      'Project license: Apache License 2.0 (bundled fonts are SIL OFL 1.1).';

  @override
  String get simAttnSocialTitle => 'Luminary Social (example)';

  @override
  String get simAttnSocialDetail =>
      '14 background upload bursts while screen was off. Microphone permission is granted (actual use is not observable by apps).';

  @override
  String get simAttnShopTitle => 'QuickCart (example)';

  @override
  String get simAttnShopDetail =>
      'Contacted 6 known tracker domains in 24h; 412 requests blocked by local rules.';

  @override
  String get simEventTrackerTitle => 'Blocked metrics.adpulse.example';

  @override
  String get simEventTrackerSub => 'QuickCart (example) · 2m ago';

  @override
  String get simEventSpikeTitle => 'Background upload spike (18.4 MB)';

  @override
  String get simEventSpikeSub => 'DocuScan (example) · 19m ago';

  @override
  String get simEventSystemTitle => 'System-protected app excluded';

  @override
  String get simEventSystemSub => 'Android OS · 1h ago';

  @override
  String get simEventGapTitle => 'Monitoring paused while tunnel was stopped';

  @override
  String get simEventGapSub => 'No events recorded between 11:20 and 11:45';

  @override
  String get simEventPermTitle => 'Location grant changed between scans';

  @override
  String get simEventPermSub => 'VeloMap (example) · 3h ago';

  @override
  String get simEventAllowedTitle => 'Allowed api.weather.example (HTTPS)';

  @override
  String get simEventAllowedSub => 'SkyBrief (example) · 4h ago';

  @override
  String get fwStateStopped => 'Firewall off';

  @override
  String get fwStateStarting => 'Starting firewall…';

  @override
  String get fwStateActive => 'Local VPN active';

  @override
  String get fwStateStopping => 'Stopping firewall…';

  @override
  String get fwStateRevoked => 'VPN permission revoked';

  @override
  String get fwStateError => 'Firewall error';

  @override
  String get fwHeroActiveSubtitle =>
      'Filtering traffic locally via Android VpnService';

  @override
  String get fwHeroStoppedSubtitle => 'No traffic is being filtered right now';

  @override
  String get fwHeroRevokedSubtitle =>
      'Another VPN or Android settings stopped the tunnel';

  @override
  String get fwHeroErrorSubtitle =>
      'Could not establish the local VPN interface';

  @override
  String get fwHeroStartingSubtitle => 'Establishing local VPN interface…';

  @override
  String get fwHeroStoppingSubtitle => 'Closing local VPN interface…';

  @override
  String get fwStartAction => 'Enable firewall';

  @override
  String get fwStopAction => 'Stop firewall';

  @override
  String fwActiveRulesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps blocked',
      one: '1 app blocked',
      zero: 'No apps blocked',
    );
    return '$_temp0';
  }

  @override
  String fwNetworkLabel(String network) {
    return 'Network: $network';
  }

  @override
  String get fwNetworkWifi => 'Wi-Fi';

  @override
  String get fwNetworkCellular => 'Cellular';

  @override
  String get fwNetworkOther => 'Other';

  @override
  String get fwNetworkNone => 'Offline';

  @override
  String get fwPermissionDenied =>
      'VPN permission was not granted. The firewall remains off.';

  @override
  String get fwStartFailed =>
      'Could not start the local firewall on this device.';

  @override
  String get fwConsentTitle => 'Enable local VPN firewall?';

  @override
  String get fwConsentBody1 =>
      'Zelomuro creates a local-only Android VpnService tunnel on this device to filter outbound connections under your rules. No traffic is sent to any developer server or third-party DNS.';

  @override
  String get fwConsentBody2 =>
      'Android allows only one active VPN per profile. Starting Zelomuro will disconnect another VPN app.';

  @override
  String get fwConsentBody3 =>
      'Permitted apps can still send data to their destinations. Blocking a connection cannot undo earlier data sharing. Encrypted DNS and shared IPs limit domain identification.';

  @override
  String get fwConsentConfirm => 'Continue';

  @override
  String get fwRulesTitle => 'Per-app access rules';

  @override
  String get fwRulesInMemoryNote =>
      'Rules stay in memory only in milestone 2 and reset when the app restarts or if an app is reinstalled.';

  @override
  String get fwRuleAllowed => 'Allowed';

  @override
  String get fwRuleBlocked => 'Blocked';

  @override
  String fwRuleToggleTooltip(String appName) {
    return 'Allow or block network access for $appName';
  }

  @override
  String get fwSelfExcludedNote =>
      'Zelomuro itself is excluded from the VPN tunnel to prevent routing loops.';

  @override
  String get fwTrackersMetricTitle => 'Tracker lists';

  @override
  String get fwTrackersMetricUnavailable => 'Milestone 3';

  @override
  String get flowLogTitle => 'Live flow log (optional)';

  @override
  String get flowLogEnable => 'Record connection metadata';

  @override
  String get flowLogEnableSub =>
      'Off by default. Keeps up to 500 entries in memory only — never packet payloads.';

  @override
  String get flowLogClear => 'Clear log';

  @override
  String get flowLogDisabledState => 'Flow logging is off';

  @override
  String get flowLogDisabledSub =>
      'Turn on recording above to inspect connection metadata while the firewall is active.';

  @override
  String get flowLogEmptyState => 'No flows recorded yet';

  @override
  String get flowLogEmptySub =>
      'Start the firewall and generate network activity to inspect observed metadata here.';

  @override
  String get flowLogFilterAll => 'All';

  @override
  String get flowLogFilterAllowed => 'Allowed';

  @override
  String get flowLogFilterBlocked => 'Blocked';

  @override
  String get flowLogFilterUnknown => 'Unknown UID';

  @override
  String get flowAttributionUnknown => 'Unknown UID';

  @override
  String flowAttributionShared(int count) {
    return 'Shared UID ($count apps)';
  }

  @override
  String get flowAttributionUnsupported => 'OS limit (API < 29)';

  @override
  String get flowLogHistoryLimitNote =>
      'Persistent searchable history, permission-change timelines, and rule alerts arrive in milestones 3–4.';

  @override
  String get flowReasonUserBlock => 'Blocked by your rule';

  @override
  String get flowReasonSharedBlock => 'Blocked (shared UID rule)';

  @override
  String get flowReasonDefaultAllow => 'Allowed by default';

  @override
  String get flowReasonUnknownAllow => 'Allowed (unknown UID)';

  @override
  String get flowReasonSharedAllow => 'Allowed (shared UID)';

  @override
  String get flowReasonApiLimit => 'Allowed (OS attribution limit)';

  @override
  String get flowReasonReinstallReset => 'Allowed (rule cleared on reinstall)';

  @override
  String get flowDomainUnavailable =>
      'Domain not observable (encrypted DNS or direct IP)';

  @override
  String get dashboardMetricAllowed => 'Allowed flows';

  @override
  String get dashboardMetricSessionTraffic => 'Session traffic';

  @override
  String get dashboardMetricLiveBadge => 'Live session';

  @override
  String get dashboardFirewallBodyOff =>
      'Turn on the local Android VpnService firewall to enforce per-app rules. Zelomuro never reports active protection when the tunnel is down.';

  @override
  String get dashboardFirewallBodyOn =>
      'Outbound connections are filtered locally using your system DNS. Permitted apps can still send data to their destinations.';

  @override
  String get privacyBodyNoNetworkM2 =>
      'Milestone 2 adds android.permission.INTERNET solely so the local VpnService can forward permitted app traffic via protected sockets to its intended destination. Zelomuro itself makes no independent requests, has no backend, and substitutes no third-party DNS.';

  @override
  String get privacyBodyInMemoryM2 =>
      'Firewall rules, byte counters, optional flow logs (max 500 entries, off by default), app inventory, icon cache, theme, and language live strictly in memory. Android backups and device transfers are disabled.';

  @override
  String get settingsPrivacyStatementSubM2 =>
      'No backend, no telemetry, local-only VPN forwarding';

  @override
  String get m3TrackerCardTitle => 'Tracker protection (offline list)';

  @override
  String m3TrackerRulesLoaded(int count) {
    return '$count local rules loaded · zero downloads';
  }

  @override
  String m3TrackerBlockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracker queries blocked',
      one: '1 tracker query blocked',
      zero: '0 tracker queries blocked',
    );
    return '$_temp0';
  }

  @override
  String get m3TrackerToggleLabel => 'Block bundled tracker domains';

  @override
  String get m3TrackerToggleSub =>
      'Applies only to unencrypted UDP/53 DNS queries while the local VPN is active. Cannot inspect Private DNS (DoT), DoH, TCP DNS, direct IPs, or encrypted HTTPS/TLS traffic.';

  @override
  String get m3AlertsTitle => 'Explainable alerts';

  @override
  String m3AlertBlockedExplanation(String rule) {
    return 'A connection matched a bundled tracker list ($rule). It was blocked. Review the rule or allow this destination.';
  }

  @override
  String m3AlertOverriddenNote(String rule) {
    return 'Allowed by your override ($rule). You can re-block it anytime.';
  }

  @override
  String get m3AlertUncertaintyNote =>
      'A tracker match does not prove spyware or which fields were sent.';

  @override
  String get m3AllowDomain => 'Allow domain';

  @override
  String get m3ReblockDomain => 'Re-block';

  @override
  String get m3AlertsEmpty => 'No tracker alerts in this session yet.';

  @override
  String get m3OverridesTitle => 'Allowed tracker overrides';

  @override
  String get m3OverridesEmpty => 'No overridden tracker domains.';

  @override
  String get m3RemoveOverride => 'Remove';

  @override
  String get m3TimelineTitle => 'Local timeline';

  @override
  String get m3TimelineSearchHint => 'Search events, apps, or domains';

  @override
  String get m3FilterAlerts => 'Alerts';

  @override
  String get m3PauseHistorySub =>
      'Stops recording new inventory changes while paused.';

  @override
  String get m3ClearHistory => 'Clear history';

  @override
  String get m3ClearHistoryDone => 'History cleared.';

  @override
  String get m3HistoryEmpty => 'No timeline events recorded yet.';

  @override
  String get m3HistoryEmptySub =>
      'Changes between scans, tracker alerts, and VPN gaps appear here. Zelomuro never reconstructs events before monitoring began.';

  @override
  String get m3EventInstalled => 'App installed';

  @override
  String get m3EventUpdated => 'App updated';

  @override
  String get m3EventRemoved => 'App removed';

  @override
  String get m3EventPermissionChanged => 'Permission changed between scans';

  @override
  String get m3GapStopped => 'VPN stopped — traffic was unmonitored';

  @override
  String get m3GapRevoked => 'VPN revoked — traffic was unmonitored';

  @override
  String get m3GapOngoing => 'Ongoing gap';

  @override
  String get m3AppTimelineTitle => 'Per-app timeline';

  @override
  String get m3AppTimelineEmpty =>
      'No observed changes or alerts for this app in the current session.';

  @override
  String get m3PersistentStorageLabel => 'Encrypted disk storage';

  @override
  String get m3PersistentStorageSub =>
      'Arrives in milestone 4. All milestone 3 data stays in memory only.';

  @override
  String get m4VaultTitle => 'Encrypted storage & rules';

  @override
  String m4VaultActiveSub(String size) {
    return 'AES-256-GCM encrypted with Android Keystore key · $size';
  }

  @override
  String get m4VaultHealthOk => 'Vault healthy';

  @override
  String get m4VaultHealthCorrupted => 'Vault corrupted';

  @override
  String get m4VaultHealthKeyError => 'Keystore error';

  @override
  String get m4VaultHealthIoError => 'Storage I/O error';

  @override
  String get m4ExpiryLabel => 'Automatic expiry';

  @override
  String get m4Expiry24h => '24 hours';

  @override
  String get m4Expiry7d => '7 days';

  @override
  String get m4Expiry30d => '30 days';

  @override
  String get m4LimitLabel => 'History entry limit';

  @override
  String m4LimitEntries(int count) {
    return '$count entries';
  }

  @override
  String get m4SecureScreenTitle => 'Hide in Recents & block screenshots';

  @override
  String get m4SecureScreenSub =>
      'Applies Android FLAG_SECURE to protect sensitive app lists and logs.';

  @override
  String m4RuleListActive(String listId) {
    return 'Active rule list: $listId';
  }

  @override
  String get m4ImportRules => 'Import signed rules (offline)';

  @override
  String get m4ImportRulesSub =>
      'Validates ECDSA P-256 signature and schema locally; keeps previous rules on failure.';

  @override
  String get m4ResetRules => 'Reset to bundled rules';

  @override
  String m4ImportSuccess(int count, String listId) {
    return 'Imported $count signed rules ($listId).';
  }

  @override
  String get m4ImportCancelled => 'Rule import cancelled.';

  @override
  String get m4ImportInvalidFormat =>
      'Invalid rule file format. Previous rules were preserved.';

  @override
  String get m4ImportInvalidSignature =>
      'Signature verification failed. Previous rules were preserved.';

  @override
  String get m4ImportTooLarge =>
      'Rule file exceeds 512 KB limit. Previous rules were preserved.';

  @override
  String get m4ImportReadError =>
      'Could not read the selected file. Previous rules were preserved.';

  @override
  String m4ResetRulesDone(int count) {
    return 'Restored bundled tracker rules ($count).';
  }

  @override
  String get m4WipeAllTitle => 'Delete all stored data';

  @override
  String get m4WipeAllSub =>
      'Securely deletes encrypted preferences, history, custom rules, and Keystore key.';

  @override
  String get m4WipeConfirmTitle => 'Delete all local data?';

  @override
  String get m4WipeConfirmBody =>
      'This securely overwrites and removes Zelomuro\'s encrypted vault files, clears in-memory alerts and logs, and deletes the Android Keystore key. This cannot be undone.';

  @override
  String get m4WipeConfirmAction => 'Delete everything';

  @override
  String get m4WipeDone => 'All local encrypted data deleted.';

  @override
  String get m4EncryptedPersistenceNote =>
      'Encrypted on-device storage is active. Backups and device transfers remain disabled.';

  @override
  String get privacyBodyInMemoryM4 =>
      'Preferences, firewall policies, custom rules, and inventory history live inside an AES-256-GCM vault whose random key is wrapped by Android Keystore. The optional 500-entry metadata flow log stays in memory only. Backups, device transfers, and lock-screen previews are disabled.';

  @override
  String get fwRulesPersistedNote =>
      'Rules are saved in Zelomuro\'s local AES-256-GCM encrypted vault, preserved across app updates, restarts, and reboots, and cleared if an app is uninstalled or reinstalled with a new UID or install timestamp.';

  @override
  String get fwUnsupportedApiTitle =>
      'Per-app blocking unavailable on this Android version';

  @override
  String get fwUnsupportedApiBody =>
      'Android 8–9 (API < 29) does not provide per-app connection attribution (getConnectionOwnerUid). Per-app switches are disabled on this device. Unencrypted UDP/53 tracker blocking remains available while the local VPN is active.';

  @override
  String fwUnidentifiedTrafficNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packets could not be attributed to an app',
      one: '1 packet could not be attributed to an app',
    );
    return '$_temp0 (allowed by default; Zelomuro never guesses an app from an IP address).';
  }

  @override
  String trafficStatsReceived(String bytes) {
    return 'Received $bytes';
  }

  @override
  String trafficStatsForwarded(String bytes) {
    return 'Forwarded $bytes';
  }

  @override
  String trafficStatsBlocked(String bytes) {
    return 'Blocked $bytes';
  }

  @override
  String trafficStatsAttempted(String bytes) {
    return 'Attempted $bytes';
  }

  @override
  String trafficFlowBlockedBytes(String bytes) {
    return '$bytes attempted (blocked)';
  }

  @override
  String trafficFlowForwardedBytes(String bytes) {
    return '$bytes forwarded';
  }

  @override
  String get privacyPolicyLinkTitle => 'Online privacy policy';

  @override
  String get privacyPolicyLinkSub =>
      'Opens https://prinako.github.io/zelomuro/privacy.html in your browser only when tapped.';

  @override
  String get privacyPolicyOpenFailed =>
      'Could not open a web browser on this device.';

  @override
  String get enhancedSectionTitle => 'Enhanced monitoring & controls';

  @override
  String get enhancedMonitorCardTitle => 'Activity monitor (Android 11+)';

  @override
  String get enhancedMonitorRunning => 'Shell probe running';

  @override
  String get enhancedMonitorStopped => 'Enhanced monitor stopped';

  @override
  String get enhancedMonitorRangeSession => 'Session';

  @override
  String get enhancedMonitorRangeToday => 'Today';

  @override
  String get enhancedMonitorRangeWeek => '7 days';

  @override
  String get enhancedMonitorRangeMonth => '30 days';

  @override
  String get enhancedMonitorHeatmapTitle => 'Attention heatmap';

  @override
  String get enhancedMonitorAttentionTitle => 'Needs attention';

  @override
  String get enhancedMonitorNoAnomalies =>
      'No anomalies detected in this range.';

  @override
  String get enhancedMonitorOpenPermissions => 'Permissions center';

  @override
  String get monitorStartAction => 'Start monitor';

  @override
  String get monitorStopAction => 'Stop monitor';

  @override
  String get permissionsCenterTitle => 'Permissions Center (25)';

  @override
  String get permChangedAppsTitle => 'Changed apps (Undo)';

  @override
  String permChangedCount(int count) {
    return '$count active change(s) made by Zelomuro';
  }

  @override
  String get permUndoAction => 'Undo';

  @override
  String get permUndoConfirmTitle => 'Undo changes?';

  @override
  String permUndoConfirmBody(String pkg, int count) {
    return 'Restore $count recorded change(s) for $pkg?';
  }

  @override
  String get permNetworkRestrictedTitle =>
      'VPN-less network restrictions (chain3)';

  @override
  String get permChain3BlockedSubtitle =>
      'Blocked by Android Connectivity firewall';

  @override
  String get permSectionCommon => 'Common permissions (12)';

  @override
  String get permSectionBackground => 'Network & background (5)';

  @override
  String get permSectionSpecial => 'Special permissions (6)';

  @override
  String get permSectionSystem => 'System access (2 · read-only)';

  @override
  String get permSystemReadOnly => 'Managed by Android system settings';

  @override
  String permAppsAllowedCount(int count) {
    return '$count app(s) allowed';
  }

  @override
  String get appProfileTitle => 'App profile & controls';

  @override
  String get appProfileUnavailable => 'Profile unavailable for this package.';

  @override
  String get appManageControlsTitle =>
      'App controls (requires active shell probe)';

  @override
  String get appActionForceStop => 'Force stop';

  @override
  String get appActionRestrictBg => 'Restrict bg';

  @override
  String get appActionDisable => 'Disable';

  @override
  String get appActionEnable => 'Enable';

  @override
  String get appActionSuspend => 'Suspend';

  @override
  String get appActionBackupApk => 'Backup APK';

  @override
  String get appActionUninstall => 'Uninstall';

  @override
  String get appSameSignerTitle => 'Same signing certificate';

  @override
  String get appNativeLibsTitle => 'Native libraries (.so)';

  @override
  String appComponentsTitle(int count) {
    return 'Components ($count)';
  }

  @override
  String appConfirmAction(String action, String pkg) {
    return 'Apply $action to $pkg?';
  }

  @override
  String appConfirmDestructive(String action, String pkg) {
    return 'Are you sure you want to $action $pkg? Some actions require confirmation and may remove app data.';
  }

  @override
  String get connectionSetupTitle => 'Connection setup (4 modes)';

  @override
  String connectionIdentityLabel(String identity) {
    return 'Execution identity: $identity';
  }

  @override
  String get connMethodWireless => 'Wireless Debugging (Recommended)';

  @override
  String get connMethodWirelessDesc =>
      'Pair once on Wi-Fi with a 6-digit code. No PC or Root needed.';

  @override
  String get connMethodNetwork => 'Network Debugging (Loopback TCP)';

  @override
  String get connMethodNetworkDesc =>
      'Connect to an existing 127.0.0.1 ADB port on trusted networks.';

  @override
  String get connMethodShizuku => 'Shizuku';

  @override
  String get connMethodShizukuDesc =>
      'Reuse an active Shizuku service for shell or root operations.';

  @override
  String get connMethodRoot => 'Root (su)';

  @override
  String get connMethodRootDesc =>
      'Monitor drops to uid 2000 via memory-safe Rust launcher.';

  @override
  String get connectionWirelessPairingTitle => 'Pair wireless debugging';

  @override
  String get connectionWirelessPairingHint =>
      'Open Developer Options → Wireless Debugging → Pair with code. You can also use split-screen or the Zelomuro Pair Quick Settings tile.';

  @override
  String get connectionPairingCodeLabel => '6-digit code';

  @override
  String get connectionPairSubmit => 'Pair';

  @override
  String get connectionDiscoverAction => 'Discover service';

  @override
  String get connectionNetworkPortWarning =>
      'Only connect to trusted local networks. Zelomuro connects exclusively to 127.0.0.1.';

  @override
  String get connectionPortLabel => 'Local ADB port';

  @override
  String get connectionSavePort => 'Save';

  @override
  String get connectionRequestShizuku => 'Request Shizuku permission';

  @override
  String get fwVpnModeTitle => 'Tunnel mode';

  @override
  String get fwVpnModeFull => 'Full Firewall';

  @override
  String get fwVpnModeDnsOnly => 'DNS-Only Logging';

  @override
  String get fwDnsLoggingToggle => 'Log DNS domains (in-memory)';

  @override
  String get fwDnsLoggingSub =>
      'Records queried domain names locally for correlation. No packet payloads stored.';

  @override
  String get fwDnsLogEmpty => 'No DNS queries logged yet.';

  @override
  String get activityTabTimeline => 'Timeline';

  @override
  String get activityTabByApp => 'By App';

  @override
  String get activityTabByType => 'By Type';

  @override
  String get activityTabPermissions => 'Permissions';

  @override
  String get settingsExportLogsTitle => 'Export local activity (ZIP)';

  @override
  String get settingsExportLogsSub =>
      'Streams CSV + summary.md via Android Storage Access Framework.';

  @override
  String get settingsNotifSummaryToggle =>
      'Show summary in monitor notification';

  @override
  String get settingsNotifAttentionToggle => 'Attention alerts';

  @override
  String get settingsAllowPreinstalledToggle =>
      'Allow preinstalled app removal';

  @override
  String get settingsAutoRefreezeToggle => 'Auto-refreeze re-enabled apps';

  @override
  String get settingsExpertModeToggle =>
      'Expert mode (unlock advanced actions)';
}
