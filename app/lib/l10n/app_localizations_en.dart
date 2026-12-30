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
      'No account, no cloud, no telemetry, and no INTERNET permission in the inventory release build. In this first slice, all app data stays in memory only.';

  @override
  String get onboardingTitle3 => 'Honest about limits';

  @override
  String get onboardingBody3 =>
      'A permission grant does not prove use. The local firewall is not active yet, and any prototype network figures are clearly labeled as simulated.';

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
      'Project license: undecided (bundled fonts are SIL OFL 1.1).';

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
}
