import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Zelomuro'**
  String get appName;

  /// No description provided for @appFullTitle.
  ///
  /// In en, this message translates to:
  /// **'Zelomuro – Privacy Guardian'**
  String get appFullTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Your data. Your rules.'**
  String get appTagline;

  /// No description provided for @onDeviceBadge.
  ///
  /// In en, this message translates to:
  /// **'100% On-Device · No Cloud'**
  String get onDeviceBadge;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get navApps;

  /// No description provided for @navFirewall.
  ///
  /// In en, this message translates to:
  /// **'Firewall'**
  String get navFirewall;

  /// No description provided for @navActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get navActivity;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @simulatedBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated preview'**
  String get simulatedBannerTitle;

  /// No description provided for @simulatedBannerBody.
  ///
  /// In en, this message translates to:
  /// **'These figures and events are synthetic prototype data. Real network monitoring arrives in milestone 2.'**
  String get simulatedBannerBody;

  /// No description provided for @simulatedTag.
  ///
  /// In en, this message translates to:
  /// **'Simulated'**
  String get simulatedTag;

  /// No description provided for @unavailableTag.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailableTag;

  /// No description provided for @comingInMilestone2.
  ///
  /// In en, this message translates to:
  /// **'Coming in milestone 2'**
  String get comingInMilestone2;

  /// No description provided for @statusObserved.
  ///
  /// In en, this message translates to:
  /// **'Observed'**
  String get statusObserved;

  /// No description provided for @statusInferredRisk.
  ///
  /// In en, this message translates to:
  /// **'Inferred risk'**
  String get statusInferredRisk;

  /// No description provided for @statusOsLimit.
  ///
  /// In en, this message translates to:
  /// **'OS limit'**
  String get statusOsLimit;

  /// No description provided for @statusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get statusBlocked;

  /// No description provided for @statusGap.
  ///
  /// In en, this message translates to:
  /// **'Monitoring gap'**
  String get statusGap;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get actionSkip;

  /// No description provided for @actionNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get actionNext;

  /// No description provided for @actionGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Open Zelomuro'**
  String get actionGetStarted;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get actionClearSearch;

  /// No description provided for @actionInspectApp.
  ///
  /// In en, this message translates to:
  /// **'Inspect app'**
  String get actionInspectApp;

  /// No description provided for @actionReviewRules.
  ///
  /// In en, this message translates to:
  /// **'Review rules'**
  String get actionReviewRules;

  /// No description provided for @actionOpenAndroidSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Android settings'**
  String get actionOpenAndroidSettings;

  /// No description provided for @actionOpenPrivacySettings.
  ///
  /// In en, this message translates to:
  /// **'Open privacy settings'**
  String get actionOpenPrivacySettings;

  /// No description provided for @actionRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get actionRefresh;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'See what apps can access'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'Zelomuro reviews installed apps visible in this profile and shows requested versus granted permissions for camera, microphone, contacts, photos, and location.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this device'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'No account, no cloud, no telemetry, and no third-party DNS. When enabled, the local Android VpnService filters traffic solely on this device. Policies and optional history stay in a local encrypted vault; the optional flow log stays in memory only.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Honest about limits'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'A permission grant does not prove use. Permitted apps can still send data, and blocking a connection cannot undo earlier sharing.'**
  String get onboardingBody3;

  /// No description provided for @onboardingStepSemantics.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepSemantics(int current, int total);

  /// No description provided for @dashboardProtectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Protection unavailable'**
  String get dashboardProtectionTitle;

  /// No description provided for @dashboardProtectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local firewall is not built yet'**
  String get dashboardProtectionSubtitle;

  /// No description provided for @dashboardProtectionBody.
  ///
  /// In en, this message translates to:
  /// **'No traffic is being intercepted or blocked. The Android VpnService firewall is planned for milestone 2. Zelomuro never reports active protection when the tunnel is unavailable.'**
  String get dashboardProtectionBody;

  /// No description provided for @dashboardEnableProtection.
  ///
  /// In en, this message translates to:
  /// **'Enable protection'**
  String get dashboardEnableProtection;

  /// No description provided for @dashboardProtectionUnavailableNote.
  ///
  /// In en, this message translates to:
  /// **'Unavailable in milestone 1 (inventory only).'**
  String get dashboardProtectionUnavailableNote;

  /// No description provided for @dashboardMetricMonitored.
  ///
  /// In en, this message translates to:
  /// **'Monitored apps'**
  String get dashboardMetricMonitored;

  /// No description provided for @dashboardMetricMonitoredReal.
  ///
  /// In en, this message translates to:
  /// **'Real inventory count'**
  String get dashboardMetricMonitoredReal;

  /// No description provided for @dashboardMetricMonitoredLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get dashboardMetricMonitoredLoading;

  /// No description provided for @dashboardMetricMonitoredError.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get dashboardMetricMonitoredError;

  /// No description provided for @dashboardMetricMonitoredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{systemCount} system visible'**
  String dashboardMetricMonitoredSubtitle(int systemCount);

  /// No description provided for @dashboardMetricBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked (24h)'**
  String get dashboardMetricBlocked;

  /// No description provided for @dashboardMetricTrackers.
  ///
  /// In en, this message translates to:
  /// **'Trackers'**
  String get dashboardMetricTrackers;

  /// No description provided for @dashboardMetricTraffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic (24h)'**
  String get dashboardMetricTraffic;

  /// No description provided for @dashboardTrafficTitle.
  ///
  /// In en, this message translates to:
  /// **'Network traffic (simulated)'**
  String get dashboardTrafficTitle;

  /// No description provided for @dashboardTrafficCaption.
  ///
  /// In en, this message translates to:
  /// **'{hour} · {down} ↓ · {up} ↑ · {blocked} blocked'**
  String dashboardTrafficCaption(
    String hour,
    String down,
    String up,
    int blocked,
  );

  /// No description provided for @dashboardRange1h.
  ///
  /// In en, this message translates to:
  /// **'1H'**
  String get dashboardRange1h;

  /// No description provided for @dashboardRange6h.
  ///
  /// In en, this message translates to:
  /// **'6H'**
  String get dashboardRange6h;

  /// No description provided for @dashboardRange24h.
  ///
  /// In en, this message translates to:
  /// **'24H'**
  String get dashboardRange24h;

  /// No description provided for @dashboardTapBarHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a bar to inspect'**
  String get dashboardTapBarHint;

  /// No description provided for @dashboardNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get dashboardNow;

  /// No description provided for @dashboardAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Requires attention (simulated)'**
  String get dashboardAttentionTitle;

  /// No description provided for @dashboardRecentEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent privacy events (simulated)'**
  String get dashboardRecentEventsTitle;

  /// No description provided for @appsTitle.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get appsTitle;

  /// No description provided for @appsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or package'**
  String get appsSearchHint;

  /// No description provided for @appsShowSystem.
  ///
  /// In en, this message translates to:
  /// **'Show system apps'**
  String get appsShowSystem;

  /// No description provided for @appsSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get appsSortLabel;

  /// No description provided for @appsSortName.
  ///
  /// In en, this message translates to:
  /// **'Name (A–Z)'**
  String get appsSortName;

  /// No description provided for @appsSortGrants.
  ///
  /// In en, this message translates to:
  /// **'Most sensitive grants'**
  String get appsSortGrants;

  /// No description provided for @appsSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sensitive permission grants'**
  String get appsSummaryTitle;

  /// No description provided for @appsCoverageNotice.
  ///
  /// In en, this message translates to:
  /// **'Showing {count} apps visible to Zelomuro. Android package visibility rules may hide other apps in this profile.'**
  String appsCoverageNotice(int count);

  /// No description provided for @appsGrantDoesNotProveUse.
  ///
  /// In en, this message translates to:
  /// **'A permission grant does not prove the app uses it. Android does not let apps read another app\'s camera or microphone history — check the Privacy dashboard.'**
  String get appsGrantDoesNotProveUse;

  /// No description provided for @appsLoading.
  ///
  /// In en, this message translates to:
  /// **'Reading installed apps from Android…'**
  String get appsLoading;

  /// No description provided for @appsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No apps match your current filter.'**
  String get appsEmpty;

  /// No description provided for @appsErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load app inventory'**
  String get appsErrorTitle;

  /// No description provided for @appsErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Android did not return package information. Check that this build is running on Android and try again.'**
  String get appsErrorBody;

  /// No description provided for @appsSystemBadge.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appsSystemBadge;

  /// No description provided for @appsNoSensitiveGrants.
  ///
  /// In en, this message translates to:
  /// **'No reviewed permissions granted'**
  String get appsNoSensitiveGrants;

  /// No description provided for @appsGrantsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 granted} =1{1 granted} other{{count} granted}}'**
  String appsGrantsCount(int count);

  /// No description provided for @appsRefreshOnReturnNote.
  ///
  /// In en, this message translates to:
  /// **'Inventory refreshes automatically when you return from Android settings.'**
  String get appsRefreshOnReturnNote;

  /// No description provided for @appDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'App details'**
  String get appDetailTitle;

  /// No description provided for @appDetailPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get appDetailPackage;

  /// No description provided for @appDetailVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get appDetailVersion;

  /// No description provided for @appDetailTargetSdk.
  ///
  /// In en, this message translates to:
  /// **'Target SDK'**
  String get appDetailTargetSdk;

  /// No description provided for @appDetailInstalled.
  ///
  /// In en, this message translates to:
  /// **'First installed'**
  String get appDetailInstalled;

  /// No description provided for @appDetailUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get appDetailUpdated;

  /// No description provided for @appDetailTypeUser.
  ///
  /// In en, this message translates to:
  /// **'User app'**
  String get appDetailTypeUser;

  /// No description provided for @appDetailTypeSystem.
  ///
  /// In en, this message translates to:
  /// **'System app'**
  String get appDetailTypeSystem;

  /// No description provided for @appDetailPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reviewed permissions'**
  String get appDetailPermissionsTitle;

  /// No description provided for @appDetailPermissionsNote.
  ///
  /// In en, this message translates to:
  /// **'Zelomuro cannot revoke permissions directly. Open Android settings to change them; the list refreshes when you return.'**
  String get appDetailPermissionsNote;

  /// No description provided for @appDetailPrivacyDashboardGuidance.
  ///
  /// In en, this message translates to:
  /// **'Android does not provide a public shortcut for apps to open the Privacy dashboard directly. Open privacy settings, then go to Settings › Security & privacy › Privacy › Privacy dashboard.'**
  String get appDetailPrivacyDashboardGuidance;

  /// No description provided for @appDetailNotFound.
  ///
  /// In en, this message translates to:
  /// **'This app is no longer installed or visible in this profile.'**
  String get appDetailNotFound;

  /// No description provided for @appDetailSettingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Android could not open that settings screen on this device.'**
  String get appDetailSettingsUnavailable;

  /// No description provided for @appDetailVersionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get appDetailVersionUnknown;

  /// No description provided for @appDetailBackgroundLocation.
  ///
  /// In en, this message translates to:
  /// **'Includes background location access'**
  String get appDetailBackgroundLocation;

  /// No description provided for @appDetailLegacyStorage.
  ///
  /// In en, this message translates to:
  /// **'Granted via legacy storage permission'**
  String get appDetailLegacyStorage;

  /// No description provided for @permCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get permCamera;

  /// No description provided for @permMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get permMicrophone;

  /// No description provided for @permContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get permContacts;

  /// No description provided for @permPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos & videos'**
  String get permPhotos;

  /// No description provided for @permLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get permLocation;

  /// No description provided for @permStateAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get permStateAllowed;

  /// No description provided for @permStateAllowedPrecise.
  ///
  /// In en, this message translates to:
  /// **'Allowed (precise)'**
  String get permStateAllowedPrecise;

  /// No description provided for @permStateLimited.
  ///
  /// In en, this message translates to:
  /// **'Limited'**
  String get permStateLimited;

  /// No description provided for @permStateLimitedPhotos.
  ///
  /// In en, this message translates to:
  /// **'Limited (selected photos)'**
  String get permStateLimitedPhotos;

  /// No description provided for @permStateLimitedLocation.
  ///
  /// In en, this message translates to:
  /// **'Limited (approximate)'**
  String get permStateLimitedLocation;

  /// No description provided for @permStateNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Not allowed now'**
  String get permStateNotAllowed;

  /// No description provided for @permStateNotAllowedDetail.
  ///
  /// In en, this message translates to:
  /// **'Requested, currently denied or set to ask every time'**
  String get permStateNotAllowedDetail;

  /// No description provided for @permStateNotRequested.
  ///
  /// In en, this message translates to:
  /// **'Not requested'**
  String get permStateNotRequested;

  /// No description provided for @permStateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get permStateUnknown;

  /// No description provided for @permStateUnknownDetail.
  ///
  /// In en, this message translates to:
  /// **'Permission data could not be determined from PackageManager'**
  String get permStateUnknownDetail;

  /// No description provided for @firewallTitle.
  ///
  /// In en, this message translates to:
  /// **'Firewall'**
  String get firewallTitle;

  /// No description provided for @firewallUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Local firewall unavailable'**
  String get firewallUnavailableTitle;

  /// No description provided for @firewallUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Per-app filtering with Android VpnService arrives in milestone 2. No VPN tunnel is created and no traffic is blocked in this build.'**
  String get firewallUnavailableBody;

  /// No description provided for @firewallDisclosureTitle.
  ///
  /// In en, this message translates to:
  /// **'Important limits'**
  String get firewallDisclosureTitle;

  /// No description provided for @firewallDisclosureBody.
  ///
  /// In en, this message translates to:
  /// **'Even when the firewall is available, permitted apps can still send data to their destinations. Blocking a connection cannot undo data that was already shared.'**
  String get firewallDisclosureBody;

  /// No description provided for @firewallSampleRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned per-app policies (simulated)'**
  String get firewallSampleRulesTitle;

  /// No description provided for @firewallWifiLabel.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get firewallWifiLabel;

  /// No description provided for @firewallMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get firewallMobileLabel;

  /// No description provided for @firewallRuleHint.
  ///
  /// In en, this message translates to:
  /// **'Controls are disabled until milestone 2.'**
  String get firewallRuleHint;

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// No description provided for @activityUnavailableNote.
  ///
  /// In en, this message translates to:
  /// **'Live network logging and persistent history are not implemented yet. Entries below are synthetic examples showing how observed events, inferred risks, and monitoring gaps will be separated.'**
  String get activityUnavailableNote;

  /// No description provided for @activityFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get activityFilterAll;

  /// No description provided for @activityFilterObserved.
  ///
  /// In en, this message translates to:
  /// **'Observed'**
  String get activityFilterObserved;

  /// No description provided for @activityFilterInferred.
  ///
  /// In en, this message translates to:
  /// **'Inferred'**
  String get activityFilterInferred;

  /// No description provided for @activityFilterGaps.
  ///
  /// In en, this message translates to:
  /// **'Gaps'**
  String get activityFilterGaps;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance & language'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English (US)'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguagePtBr.
  ///
  /// In en, this message translates to:
  /// **'Português (Brasil)'**
  String get settingsLanguagePtBr;

  /// No description provided for @settingsInMemoryNote.
  ///
  /// In en, this message translates to:
  /// **'Theme and language choices stay in memory only in milestone 1 and reset when the app restarts.'**
  String get settingsInMemoryNote;

  /// No description provided for @settingsHistorySection.
  ///
  /// In en, this message translates to:
  /// **'History & data'**
  String get settingsHistorySection;

  /// No description provided for @settingsHistoryPause.
  ///
  /// In en, this message translates to:
  /// **'Pause event recording'**
  String get settingsHistoryPause;

  /// No description provided for @settingsHistoryExpiry.
  ///
  /// In en, this message translates to:
  /// **'Automatic expiry'**
  String get settingsHistoryExpiry;

  /// No description provided for @settingsHistoryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete stored history'**
  String get settingsHistoryDelete;

  /// No description provided for @settingsHistoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No history is persisted in milestone 1.'**
  String get settingsHistoryUnavailable;

  /// No description provided for @settingsPrivacySection.
  ///
  /// In en, this message translates to:
  /// **'Privacy & transparency'**
  String get settingsPrivacySection;

  /// No description provided for @settingsPrivacyStatement.
  ///
  /// In en, this message translates to:
  /// **'Privacy commitments'**
  String get settingsPrivacyStatement;

  /// No description provided for @settingsPrivacyStatementSub.
  ///
  /// In en, this message translates to:
  /// **'No backend, no telemetry, no INTERNET in release'**
  String get settingsPrivacyStatementSub;

  /// No description provided for @settingsOnboardingReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay introduction'**
  String get settingsOnboardingReplay;

  /// No description provided for @settingsOnboardingReplaySub.
  ///
  /// In en, this message translates to:
  /// **'Review Zelomuro\'s goals and limits'**
  String get settingsOnboardingReplaySub;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About Zelomuro'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSub.
  ///
  /// In en, this message translates to:
  /// **'Version, tagline, and open-source licenses'**
  String get settingsAboutSub;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy commitments'**
  String get privacyTitle;

  /// No description provided for @privacyBodyNoCloud.
  ///
  /// In en, this message translates to:
  /// **'Zelomuro has no backend, accounts, analytics, advertising SDKs, telemetry, remote crash reporting, or remote configuration.'**
  String get privacyBodyNoCloud;

  /// No description provided for @privacyBodyNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'The inventory-only release build does not request the android.permission.INTERNET permission. All fonts and assets are bundled locally.'**
  String get privacyBodyNoNetwork;

  /// No description provided for @privacyBodyInMemory.
  ///
  /// In en, this message translates to:
  /// **'In milestone 1, the app inventory, icon cache, theme, and language live strictly in memory. Android backups and device transfers are disabled.'**
  String get privacyBodyInMemory;

  /// No description provided for @privacyBodyLimits.
  ///
  /// In en, this message translates to:
  /// **'This app cannot observe sensor usage inside other apps, inspect encrypted traffic, or guarantee spyware detection.'**
  String get privacyBodyLimits;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'An on-device Android privacy guardian designed to help you see what installed apps can access, understand limits honestly, and stay in control of your data.'**
  String get aboutDescription;

  /// No description provided for @aboutReferenceSite.
  ///
  /// In en, this message translates to:
  /// **'Reference website (not contacted automatically): zelomuro.prinako.online'**
  String get aboutReferenceSite;

  /// No description provided for @aboutLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source & font licenses'**
  String get aboutLicenses;

  /// No description provided for @aboutLicenseStatus.
  ///
  /// In en, this message translates to:
  /// **'Project license: Apache License 2.0 (bundled fonts are SIL OFL 1.1).'**
  String get aboutLicenseStatus;

  /// No description provided for @simAttnSocialTitle.
  ///
  /// In en, this message translates to:
  /// **'Luminary Social (example)'**
  String get simAttnSocialTitle;

  /// No description provided for @simAttnSocialDetail.
  ///
  /// In en, this message translates to:
  /// **'14 background upload bursts while screen was off. Microphone permission is granted (actual use is not observable by apps).'**
  String get simAttnSocialDetail;

  /// No description provided for @simAttnShopTitle.
  ///
  /// In en, this message translates to:
  /// **'QuickCart (example)'**
  String get simAttnShopTitle;

  /// No description provided for @simAttnShopDetail.
  ///
  /// In en, this message translates to:
  /// **'Contacted 6 known tracker domains in 24h; 412 requests blocked by local rules.'**
  String get simAttnShopDetail;

  /// No description provided for @simEventTrackerTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked metrics.adpulse.example'**
  String get simEventTrackerTitle;

  /// No description provided for @simEventTrackerSub.
  ///
  /// In en, this message translates to:
  /// **'QuickCart (example) · 2m ago'**
  String get simEventTrackerSub;

  /// No description provided for @simEventSpikeTitle.
  ///
  /// In en, this message translates to:
  /// **'Background upload spike (18.4 MB)'**
  String get simEventSpikeTitle;

  /// No description provided for @simEventSpikeSub.
  ///
  /// In en, this message translates to:
  /// **'DocuScan (example) · 19m ago'**
  String get simEventSpikeSub;

  /// No description provided for @simEventSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'System-protected app excluded'**
  String get simEventSystemTitle;

  /// No description provided for @simEventSystemSub.
  ///
  /// In en, this message translates to:
  /// **'Android OS · 1h ago'**
  String get simEventSystemSub;

  /// No description provided for @simEventGapTitle.
  ///
  /// In en, this message translates to:
  /// **'Monitoring paused while tunnel was stopped'**
  String get simEventGapTitle;

  /// No description provided for @simEventGapSub.
  ///
  /// In en, this message translates to:
  /// **'No events recorded between 11:20 and 11:45'**
  String get simEventGapSub;

  /// No description provided for @simEventPermTitle.
  ///
  /// In en, this message translates to:
  /// **'Location grant changed between scans'**
  String get simEventPermTitle;

  /// No description provided for @simEventPermSub.
  ///
  /// In en, this message translates to:
  /// **'VeloMap (example) · 3h ago'**
  String get simEventPermSub;

  /// No description provided for @simEventAllowedTitle.
  ///
  /// In en, this message translates to:
  /// **'Allowed api.weather.example (HTTPS)'**
  String get simEventAllowedTitle;

  /// No description provided for @simEventAllowedSub.
  ///
  /// In en, this message translates to:
  /// **'SkyBrief (example) · 4h ago'**
  String get simEventAllowedSub;

  /// No description provided for @fwStateStopped.
  ///
  /// In en, this message translates to:
  /// **'Firewall off'**
  String get fwStateStopped;

  /// No description provided for @fwStateStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting firewall…'**
  String get fwStateStarting;

  /// No description provided for @fwStateActive.
  ///
  /// In en, this message translates to:
  /// **'Local VPN active'**
  String get fwStateActive;

  /// No description provided for @fwStateStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping firewall…'**
  String get fwStateStopping;

  /// No description provided for @fwStateRevoked.
  ///
  /// In en, this message translates to:
  /// **'VPN permission revoked'**
  String get fwStateRevoked;

  /// No description provided for @fwStateError.
  ///
  /// In en, this message translates to:
  /// **'Firewall error'**
  String get fwStateError;

  /// No description provided for @fwHeroActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Filtering traffic locally via Android VpnService'**
  String get fwHeroActiveSubtitle;

  /// No description provided for @fwHeroStoppedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No traffic is being filtered right now'**
  String get fwHeroStoppedSubtitle;

  /// No description provided for @fwHeroRevokedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Another VPN or Android settings stopped the tunnel'**
  String get fwHeroRevokedSubtitle;

  /// No description provided for @fwHeroErrorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Could not establish the local VPN interface'**
  String get fwHeroErrorSubtitle;

  /// No description provided for @fwHeroStartingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Establishing local VPN interface…'**
  String get fwHeroStartingSubtitle;

  /// No description provided for @fwHeroStoppingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Closing local VPN interface…'**
  String get fwHeroStoppingSubtitle;

  /// No description provided for @fwStartAction.
  ///
  /// In en, this message translates to:
  /// **'Enable firewall'**
  String get fwStartAction;

  /// No description provided for @fwStopAction.
  ///
  /// In en, this message translates to:
  /// **'Stop firewall'**
  String get fwStopAction;

  /// No description provided for @fwActiveRulesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No apps blocked} =1{1 app blocked} other{{count} apps blocked}}'**
  String fwActiveRulesCount(int count);

  /// No description provided for @fwNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'Network: {network}'**
  String fwNetworkLabel(String network);

  /// No description provided for @fwNetworkWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get fwNetworkWifi;

  /// No description provided for @fwNetworkCellular.
  ///
  /// In en, this message translates to:
  /// **'Cellular'**
  String get fwNetworkCellular;

  /// No description provided for @fwNetworkOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fwNetworkOther;

  /// No description provided for @fwNetworkNone.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get fwNetworkNone;

  /// No description provided for @fwPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'VPN permission was not granted. The firewall remains off.'**
  String get fwPermissionDenied;

  /// No description provided for @fwStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the local firewall on this device.'**
  String get fwStartFailed;

  /// No description provided for @fwConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable local VPN firewall?'**
  String get fwConsentTitle;

  /// No description provided for @fwConsentBody1.
  ///
  /// In en, this message translates to:
  /// **'Zelomuro creates a local-only Android VpnService tunnel on this device to filter outbound connections under your rules. No traffic is sent to any developer server or third-party DNS.'**
  String get fwConsentBody1;

  /// No description provided for @fwConsentBody2.
  ///
  /// In en, this message translates to:
  /// **'Android allows only one active VPN per profile. Starting Zelomuro will disconnect another VPN app.'**
  String get fwConsentBody2;

  /// No description provided for @fwConsentBody3.
  ///
  /// In en, this message translates to:
  /// **'Permitted apps can still send data to their destinations. Blocking a connection cannot undo earlier data sharing. Encrypted DNS and shared IPs limit domain identification.'**
  String get fwConsentBody3;

  /// No description provided for @fwConsentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get fwConsentConfirm;

  /// No description provided for @fwRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Per-app access rules'**
  String get fwRulesTitle;

  /// No description provided for @fwRulesInMemoryNote.
  ///
  /// In en, this message translates to:
  /// **'Rules stay in memory only in milestone 2 and reset when the app restarts or if an app is reinstalled.'**
  String get fwRulesInMemoryNote;

  /// No description provided for @fwRuleAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get fwRuleAllowed;

  /// No description provided for @fwRuleBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get fwRuleBlocked;

  /// No description provided for @fwRuleToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Allow or block network access for {appName}'**
  String fwRuleToggleTooltip(String appName);

  /// No description provided for @fwSelfExcludedNote.
  ///
  /// In en, this message translates to:
  /// **'Zelomuro itself is excluded from the VPN tunnel to prevent routing loops.'**
  String get fwSelfExcludedNote;

  /// No description provided for @fwTrackersMetricTitle.
  ///
  /// In en, this message translates to:
  /// **'Tracker lists'**
  String get fwTrackersMetricTitle;

  /// No description provided for @fwTrackersMetricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Milestone 3'**
  String get fwTrackersMetricUnavailable;

  /// No description provided for @flowLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Live flow log (optional)'**
  String get flowLogTitle;

  /// No description provided for @flowLogEnable.
  ///
  /// In en, this message translates to:
  /// **'Record connection metadata'**
  String get flowLogEnable;

  /// No description provided for @flowLogEnableSub.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Keeps up to 500 entries in memory only — never packet payloads.'**
  String get flowLogEnableSub;

  /// No description provided for @flowLogClear.
  ///
  /// In en, this message translates to:
  /// **'Clear log'**
  String get flowLogClear;

  /// No description provided for @flowLogDisabledState.
  ///
  /// In en, this message translates to:
  /// **'Flow logging is off'**
  String get flowLogDisabledState;

  /// No description provided for @flowLogDisabledSub.
  ///
  /// In en, this message translates to:
  /// **'Turn on recording above to inspect connection metadata while the firewall is active.'**
  String get flowLogDisabledSub;

  /// No description provided for @flowLogEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No flows recorded yet'**
  String get flowLogEmptyState;

  /// No description provided for @flowLogEmptySub.
  ///
  /// In en, this message translates to:
  /// **'Start the firewall and generate network activity to inspect observed metadata here.'**
  String get flowLogEmptySub;

  /// No description provided for @flowLogFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get flowLogFilterAll;

  /// No description provided for @flowLogFilterAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get flowLogFilterAllowed;

  /// No description provided for @flowLogFilterBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get flowLogFilterBlocked;

  /// No description provided for @flowLogFilterUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown UID'**
  String get flowLogFilterUnknown;

  /// No description provided for @flowAttributionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown UID'**
  String get flowAttributionUnknown;

  /// No description provided for @flowAttributionShared.
  ///
  /// In en, this message translates to:
  /// **'Shared UID ({count} apps)'**
  String flowAttributionShared(int count);

  /// No description provided for @flowAttributionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'OS limit (API < 29)'**
  String get flowAttributionUnsupported;

  /// No description provided for @flowLogHistoryLimitNote.
  ///
  /// In en, this message translates to:
  /// **'Persistent searchable history, permission-change timelines, and rule alerts arrive in milestones 3–4.'**
  String get flowLogHistoryLimitNote;

  /// No description provided for @flowReasonUserBlock.
  ///
  /// In en, this message translates to:
  /// **'Blocked by your rule'**
  String get flowReasonUserBlock;

  /// No description provided for @flowReasonSharedBlock.
  ///
  /// In en, this message translates to:
  /// **'Blocked (shared UID rule)'**
  String get flowReasonSharedBlock;

  /// No description provided for @flowReasonDefaultAllow.
  ///
  /// In en, this message translates to:
  /// **'Allowed by default'**
  String get flowReasonDefaultAllow;

  /// No description provided for @flowReasonUnknownAllow.
  ///
  /// In en, this message translates to:
  /// **'Allowed (unknown UID)'**
  String get flowReasonUnknownAllow;

  /// No description provided for @flowReasonSharedAllow.
  ///
  /// In en, this message translates to:
  /// **'Allowed (shared UID)'**
  String get flowReasonSharedAllow;

  /// No description provided for @flowReasonApiLimit.
  ///
  /// In en, this message translates to:
  /// **'Allowed (OS attribution limit)'**
  String get flowReasonApiLimit;

  /// No description provided for @flowReasonReinstallReset.
  ///
  /// In en, this message translates to:
  /// **'Allowed (rule cleared on reinstall)'**
  String get flowReasonReinstallReset;

  /// No description provided for @flowDomainUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Domain not observable (encrypted DNS or direct IP)'**
  String get flowDomainUnavailable;

  /// No description provided for @dashboardMetricAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed flows'**
  String get dashboardMetricAllowed;

  /// No description provided for @dashboardMetricSessionTraffic.
  ///
  /// In en, this message translates to:
  /// **'Session traffic'**
  String get dashboardMetricSessionTraffic;

  /// No description provided for @dashboardMetricLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Live session'**
  String get dashboardMetricLiveBadge;

  /// No description provided for @dashboardFirewallBodyOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on the local Android VpnService firewall to enforce per-app rules. Zelomuro never reports active protection when the tunnel is down.'**
  String get dashboardFirewallBodyOff;

  /// No description provided for @dashboardFirewallBodyOn.
  ///
  /// In en, this message translates to:
  /// **'Outbound connections are filtered locally using your system DNS. Permitted apps can still send data to their destinations.'**
  String get dashboardFirewallBodyOn;

  /// No description provided for @privacyBodyNoNetworkM2.
  ///
  /// In en, this message translates to:
  /// **'Milestone 2 adds android.permission.INTERNET solely so the local VpnService can forward permitted app traffic via protected sockets to its intended destination. Zelomuro itself makes no independent requests, has no backend, and substitutes no third-party DNS.'**
  String get privacyBodyNoNetworkM2;

  /// No description provided for @privacyBodyInMemoryM2.
  ///
  /// In en, this message translates to:
  /// **'Firewall rules, byte counters, optional flow logs (max 500 entries, off by default), app inventory, icon cache, theme, and language live strictly in memory. Android backups and device transfers are disabled.'**
  String get privacyBodyInMemoryM2;

  /// No description provided for @settingsPrivacyStatementSubM2.
  ///
  /// In en, this message translates to:
  /// **'No backend, no telemetry, local-only VPN forwarding'**
  String get settingsPrivacyStatementSubM2;

  /// No description provided for @m3TrackerCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Tracker protection (offline list)'**
  String get m3TrackerCardTitle;

  /// No description provided for @m3TrackerRulesLoaded.
  ///
  /// In en, this message translates to:
  /// **'{count} local rules loaded · zero downloads'**
  String m3TrackerRulesLoaded(int count);

  /// No description provided for @m3TrackerBlockedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 tracker queries blocked} =1{1 tracker query blocked} other{{count} tracker queries blocked}}'**
  String m3TrackerBlockedCount(int count);

  /// No description provided for @m3TrackerToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Block bundled tracker domains'**
  String get m3TrackerToggleLabel;

  /// No description provided for @m3TrackerToggleSub.
  ///
  /// In en, this message translates to:
  /// **'Applies only to unencrypted UDP/53 DNS queries while the local VPN is active. Cannot inspect Private DNS (DoT), DoH, TCP DNS, direct IPs, or encrypted HTTPS/TLS traffic.'**
  String get m3TrackerToggleSub;

  /// No description provided for @m3AlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Explainable alerts'**
  String get m3AlertsTitle;

  /// No description provided for @m3AlertBlockedExplanation.
  ///
  /// In en, this message translates to:
  /// **'A connection matched a bundled tracker list ({rule}). It was blocked. Review the rule or allow this destination.'**
  String m3AlertBlockedExplanation(String rule);

  /// No description provided for @m3AlertOverriddenNote.
  ///
  /// In en, this message translates to:
  /// **'Allowed by your override ({rule}). You can re-block it anytime.'**
  String m3AlertOverriddenNote(String rule);

  /// No description provided for @m3AlertUncertaintyNote.
  ///
  /// In en, this message translates to:
  /// **'A tracker match does not prove spyware or which fields were sent.'**
  String get m3AlertUncertaintyNote;

  /// No description provided for @m3AllowDomain.
  ///
  /// In en, this message translates to:
  /// **'Allow domain'**
  String get m3AllowDomain;

  /// No description provided for @m3ReblockDomain.
  ///
  /// In en, this message translates to:
  /// **'Re-block'**
  String get m3ReblockDomain;

  /// No description provided for @m3AlertsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tracker alerts in this session yet.'**
  String get m3AlertsEmpty;

  /// No description provided for @m3OverridesTitle.
  ///
  /// In en, this message translates to:
  /// **'Allowed tracker overrides'**
  String get m3OverridesTitle;

  /// No description provided for @m3OverridesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No overridden tracker domains.'**
  String get m3OverridesEmpty;

  /// No description provided for @m3RemoveOverride.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get m3RemoveOverride;

  /// No description provided for @m3TimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Local timeline'**
  String get m3TimelineTitle;

  /// No description provided for @m3TimelineSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search events, apps, or domains'**
  String get m3TimelineSearchHint;

  /// No description provided for @m3FilterAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get m3FilterAlerts;

  /// No description provided for @m3PauseHistorySub.
  ///
  /// In en, this message translates to:
  /// **'Stops recording new inventory changes while paused.'**
  String get m3PauseHistorySub;

  /// No description provided for @m3ClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get m3ClearHistory;

  /// No description provided for @m3ClearHistoryDone.
  ///
  /// In en, this message translates to:
  /// **'History cleared.'**
  String get m3ClearHistoryDone;

  /// No description provided for @m3HistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No timeline events recorded yet.'**
  String get m3HistoryEmpty;

  /// No description provided for @m3HistoryEmptySub.
  ///
  /// In en, this message translates to:
  /// **'Changes between scans, tracker alerts, and VPN gaps appear here. Zelomuro never reconstructs events before monitoring began.'**
  String get m3HistoryEmptySub;

  /// No description provided for @m3EventInstalled.
  ///
  /// In en, this message translates to:
  /// **'App installed'**
  String get m3EventInstalled;

  /// No description provided for @m3EventUpdated.
  ///
  /// In en, this message translates to:
  /// **'App updated'**
  String get m3EventUpdated;

  /// No description provided for @m3EventRemoved.
  ///
  /// In en, this message translates to:
  /// **'App removed'**
  String get m3EventRemoved;

  /// No description provided for @m3EventPermissionChanged.
  ///
  /// In en, this message translates to:
  /// **'Permission changed between scans'**
  String get m3EventPermissionChanged;

  /// No description provided for @m3GapStopped.
  ///
  /// In en, this message translates to:
  /// **'VPN stopped — traffic was unmonitored'**
  String get m3GapStopped;

  /// No description provided for @m3GapRevoked.
  ///
  /// In en, this message translates to:
  /// **'VPN revoked — traffic was unmonitored'**
  String get m3GapRevoked;

  /// No description provided for @m3GapOngoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing gap'**
  String get m3GapOngoing;

  /// No description provided for @m3AppTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Per-app timeline'**
  String get m3AppTimelineTitle;

  /// No description provided for @m3AppTimelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No observed changes or alerts for this app in the current session.'**
  String get m3AppTimelineEmpty;

  /// No description provided for @m3PersistentStorageLabel.
  ///
  /// In en, this message translates to:
  /// **'Encrypted disk storage'**
  String get m3PersistentStorageLabel;

  /// No description provided for @m3PersistentStorageSub.
  ///
  /// In en, this message translates to:
  /// **'Arrives in milestone 4. All milestone 3 data stays in memory only.'**
  String get m3PersistentStorageSub;

  /// No description provided for @m4VaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted storage & rules'**
  String get m4VaultTitle;

  /// No description provided for @m4VaultActiveSub.
  ///
  /// In en, this message translates to:
  /// **'AES-256-GCM encrypted with Android Keystore key · {size}'**
  String m4VaultActiveSub(String size);

  /// No description provided for @m4VaultHealthOk.
  ///
  /// In en, this message translates to:
  /// **'Vault healthy'**
  String get m4VaultHealthOk;

  /// No description provided for @m4VaultHealthCorrupted.
  ///
  /// In en, this message translates to:
  /// **'Vault corrupted'**
  String get m4VaultHealthCorrupted;

  /// No description provided for @m4VaultHealthKeyError.
  ///
  /// In en, this message translates to:
  /// **'Keystore error'**
  String get m4VaultHealthKeyError;

  /// No description provided for @m4VaultHealthIoError.
  ///
  /// In en, this message translates to:
  /// **'Storage I/O error'**
  String get m4VaultHealthIoError;

  /// No description provided for @m4ExpiryLabel.
  ///
  /// In en, this message translates to:
  /// **'Automatic expiry'**
  String get m4ExpiryLabel;

  /// No description provided for @m4Expiry24h.
  ///
  /// In en, this message translates to:
  /// **'24 hours'**
  String get m4Expiry24h;

  /// No description provided for @m4Expiry7d.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get m4Expiry7d;

  /// No description provided for @m4Expiry30d.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get m4Expiry30d;

  /// No description provided for @m4LimitLabel.
  ///
  /// In en, this message translates to:
  /// **'History entry limit'**
  String get m4LimitLabel;

  /// No description provided for @m4LimitEntries.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String m4LimitEntries(int count);

  /// No description provided for @m4SecureScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Hide in Recents & block screenshots'**
  String get m4SecureScreenTitle;

  /// No description provided for @m4SecureScreenSub.
  ///
  /// In en, this message translates to:
  /// **'Applies Android FLAG_SECURE to protect sensitive app lists and logs.'**
  String get m4SecureScreenSub;

  /// No description provided for @m4RuleListActive.
  ///
  /// In en, this message translates to:
  /// **'Active rule list: {listId}'**
  String m4RuleListActive(String listId);

  /// No description provided for @m4ImportRules.
  ///
  /// In en, this message translates to:
  /// **'Import signed rules (offline)'**
  String get m4ImportRules;

  /// No description provided for @m4ImportRulesSub.
  ///
  /// In en, this message translates to:
  /// **'Validates ECDSA P-256 signature and schema locally; keeps previous rules on failure.'**
  String get m4ImportRulesSub;

  /// No description provided for @m4ResetRules.
  ///
  /// In en, this message translates to:
  /// **'Reset to bundled rules'**
  String get m4ResetRules;

  /// No description provided for @m4ImportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} signed rules ({listId}).'**
  String m4ImportSuccess(int count, String listId);

  /// No description provided for @m4ImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Rule import cancelled.'**
  String get m4ImportCancelled;

  /// No description provided for @m4ImportInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid rule file format. Previous rules were preserved.'**
  String get m4ImportInvalidFormat;

  /// No description provided for @m4ImportInvalidSignature.
  ///
  /// In en, this message translates to:
  /// **'Signature verification failed. Previous rules were preserved.'**
  String get m4ImportInvalidSignature;

  /// No description provided for @m4ImportTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Rule file exceeds 512 KB limit. Previous rules were preserved.'**
  String get m4ImportTooLarge;

  /// No description provided for @m4ImportReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected file. Previous rules were preserved.'**
  String get m4ImportReadError;

  /// No description provided for @m4ResetRulesDone.
  ///
  /// In en, this message translates to:
  /// **'Restored bundled tracker rules ({count}).'**
  String m4ResetRulesDone(int count);

  /// No description provided for @m4WipeAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all stored data'**
  String get m4WipeAllTitle;

  /// No description provided for @m4WipeAllSub.
  ///
  /// In en, this message translates to:
  /// **'Securely deletes encrypted preferences, history, custom rules, and Keystore key.'**
  String get m4WipeAllSub;

  /// No description provided for @m4WipeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all local data?'**
  String get m4WipeConfirmTitle;

  /// No description provided for @m4WipeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This securely overwrites and removes Zelomuro\'s encrypted vault files, clears in-memory alerts and logs, and deletes the Android Keystore key. This cannot be undone.'**
  String get m4WipeConfirmBody;

  /// No description provided for @m4WipeConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get m4WipeConfirmAction;

  /// No description provided for @m4WipeDone.
  ///
  /// In en, this message translates to:
  /// **'All local encrypted data deleted.'**
  String get m4WipeDone;

  /// No description provided for @m4EncryptedPersistenceNote.
  ///
  /// In en, this message translates to:
  /// **'Encrypted on-device storage is active. Backups and device transfers remain disabled.'**
  String get m4EncryptedPersistenceNote;

  /// No description provided for @privacyBodyInMemoryM4.
  ///
  /// In en, this message translates to:
  /// **'Preferences, firewall policies, custom rules, and inventory history live inside an AES-256-GCM vault whose random key is wrapped by Android Keystore. The optional 500-entry metadata flow log stays in memory only. Backups, device transfers, and lock-screen previews are disabled.'**
  String get privacyBodyInMemoryM4;

  /// No description provided for @fwRulesPersistedNote.
  ///
  /// In en, this message translates to:
  /// **'Rules are saved in Zelomuro\'s local AES-256-GCM encrypted vault, preserved across app updates, restarts, and reboots, and cleared if an app is uninstalled or reinstalled with a new UID or install timestamp.'**
  String get fwRulesPersistedNote;

  /// No description provided for @fwUnsupportedApiTitle.
  ///
  /// In en, this message translates to:
  /// **'Per-app blocking unavailable on this Android version'**
  String get fwUnsupportedApiTitle;

  /// No description provided for @fwUnsupportedApiBody.
  ///
  /// In en, this message translates to:
  /// **'Android 8–9 (API < 29) does not provide per-app connection attribution (getConnectionOwnerUid). Per-app switches are disabled on this device. Unencrypted UDP/53 tracker blocking remains available while the local VPN is active.'**
  String get fwUnsupportedApiBody;

  /// No description provided for @fwUnidentifiedTrafficNotice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 packet could not be attributed to an app} other{{count} packets could not be attributed to an app}} (allowed by default; Zelomuro never guesses an app from an IP address).'**
  String fwUnidentifiedTrafficNotice(int count);

  /// No description provided for @trafficStatsReceived.
  ///
  /// In en, this message translates to:
  /// **'Received {bytes}'**
  String trafficStatsReceived(String bytes);

  /// No description provided for @trafficStatsForwarded.
  ///
  /// In en, this message translates to:
  /// **'Forwarded {bytes}'**
  String trafficStatsForwarded(String bytes);

  /// No description provided for @trafficStatsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked {bytes}'**
  String trafficStatsBlocked(String bytes);

  /// No description provided for @trafficStatsAttempted.
  ///
  /// In en, this message translates to:
  /// **'Attempted {bytes}'**
  String trafficStatsAttempted(String bytes);

  /// No description provided for @trafficFlowBlockedBytes.
  ///
  /// In en, this message translates to:
  /// **'{bytes} attempted (blocked)'**
  String trafficFlowBlockedBytes(String bytes);

  /// No description provided for @trafficFlowForwardedBytes.
  ///
  /// In en, this message translates to:
  /// **'{bytes} forwarded'**
  String trafficFlowForwardedBytes(String bytes);

  /// No description provided for @privacyPolicyLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Online privacy policy'**
  String get privacyPolicyLinkTitle;

  /// No description provided for @privacyPolicyLinkSub.
  ///
  /// In en, this message translates to:
  /// **'Opens https://prinako.github.io/zelomuro/privacy.html in your browser only when tapped.'**
  String get privacyPolicyLinkSub;

  /// No description provided for @privacyPolicyOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open a web browser on this device.'**
  String get privacyPolicyOpenFailed;

  /// No description provided for @enhancedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Enhanced monitoring & controls'**
  String get enhancedSectionTitle;

  /// No description provided for @enhancedMonitorCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity monitor (Android 11+)'**
  String get enhancedMonitorCardTitle;

  /// No description provided for @enhancedMonitorRunning.
  ///
  /// In en, this message translates to:
  /// **'Shell probe running'**
  String get enhancedMonitorRunning;

  /// No description provided for @enhancedMonitorStopped.
  ///
  /// In en, this message translates to:
  /// **'Enhanced monitor stopped'**
  String get enhancedMonitorStopped;

  /// No description provided for @enhancedMonitorRangeSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get enhancedMonitorRangeSession;

  /// No description provided for @enhancedMonitorRangeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get enhancedMonitorRangeToday;

  /// No description provided for @enhancedMonitorRangeWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get enhancedMonitorRangeWeek;

  /// No description provided for @enhancedMonitorRangeMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get enhancedMonitorRangeMonth;

  /// No description provided for @enhancedMonitorHeatmapTitle.
  ///
  /// In en, this message translates to:
  /// **'Attention heatmap'**
  String get enhancedMonitorHeatmapTitle;

  /// No description provided for @enhancedMonitorAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get enhancedMonitorAttentionTitle;

  /// No description provided for @enhancedMonitorNoAnomalies.
  ///
  /// In en, this message translates to:
  /// **'No anomalies detected in this range.'**
  String get enhancedMonitorNoAnomalies;

  /// No description provided for @enhancedMonitorOpenPermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions center'**
  String get enhancedMonitorOpenPermissions;

  /// No description provided for @monitorStartAction.
  ///
  /// In en, this message translates to:
  /// **'Start monitor'**
  String get monitorStartAction;

  /// No description provided for @monitorStopAction.
  ///
  /// In en, this message translates to:
  /// **'Stop monitor'**
  String get monitorStopAction;

  /// No description provided for @permissionsCenterTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions Center (25)'**
  String get permissionsCenterTitle;

  /// No description provided for @permChangedAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Changed apps (Undo)'**
  String get permChangedAppsTitle;

  /// No description provided for @permChangedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active change(s) made by Zelomuro'**
  String permChangedCount(int count);

  /// No description provided for @permUndoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get permUndoAction;

  /// No description provided for @permUndoConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Undo changes?'**
  String get permUndoConfirmTitle;

  /// No description provided for @permUndoConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Restore {count} recorded change(s) for {pkg}?'**
  String permUndoConfirmBody(String pkg, int count);

  /// No description provided for @permNetworkRestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'VPN-less network restrictions (chain3)'**
  String get permNetworkRestrictedTitle;

  /// No description provided for @permChain3BlockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked by Android Connectivity firewall'**
  String get permChain3BlockedSubtitle;

  /// No description provided for @permSectionCommon.
  ///
  /// In en, this message translates to:
  /// **'Common permissions (12)'**
  String get permSectionCommon;

  /// No description provided for @permSectionBackground.
  ///
  /// In en, this message translates to:
  /// **'Network & background (5)'**
  String get permSectionBackground;

  /// No description provided for @permSectionSpecial.
  ///
  /// In en, this message translates to:
  /// **'Special permissions (6)'**
  String get permSectionSpecial;

  /// No description provided for @permSectionSystem.
  ///
  /// In en, this message translates to:
  /// **'System access (2 · read-only)'**
  String get permSectionSystem;

  /// No description provided for @permSystemReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Managed by Android system settings'**
  String get permSystemReadOnly;

  /// No description provided for @permAppsAllowedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} app(s) allowed'**
  String permAppsAllowedCount(int count);

  /// No description provided for @appProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'App profile & controls'**
  String get appProfileTitle;

  /// No description provided for @appProfileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Profile unavailable for this package.'**
  String get appProfileUnavailable;

  /// No description provided for @appManageControlsTitle.
  ///
  /// In en, this message translates to:
  /// **'App controls (requires active shell probe)'**
  String get appManageControlsTitle;

  /// No description provided for @appActionForceStop.
  ///
  /// In en, this message translates to:
  /// **'Force stop'**
  String get appActionForceStop;

  /// No description provided for @appActionRestrictBg.
  ///
  /// In en, this message translates to:
  /// **'Restrict bg'**
  String get appActionRestrictBg;

  /// No description provided for @appActionDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get appActionDisable;

  /// No description provided for @appActionEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get appActionEnable;

  /// No description provided for @appActionSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get appActionSuspend;

  /// No description provided for @appActionBackupApk.
  ///
  /// In en, this message translates to:
  /// **'Backup APK'**
  String get appActionBackupApk;

  /// No description provided for @appActionUninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get appActionUninstall;

  /// No description provided for @appSameSignerTitle.
  ///
  /// In en, this message translates to:
  /// **'Same signing certificate'**
  String get appSameSignerTitle;

  /// No description provided for @appNativeLibsTitle.
  ///
  /// In en, this message translates to:
  /// **'Native libraries (.so)'**
  String get appNativeLibsTitle;

  /// No description provided for @appComponentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Components ({count})'**
  String appComponentsTitle(int count);

  /// No description provided for @appConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Apply {action} to {pkg}?'**
  String appConfirmAction(String action, String pkg);

  /// No description provided for @appConfirmDestructive.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to {action} {pkg}? Some actions require confirmation and may remove app data.'**
  String appConfirmDestructive(String action, String pkg);

  /// No description provided for @connectionSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection setup (4 modes)'**
  String get connectionSetupTitle;

  /// No description provided for @connectionIdentityLabel.
  ///
  /// In en, this message translates to:
  /// **'Execution identity: {identity}'**
  String connectionIdentityLabel(String identity);

  /// No description provided for @connMethodWireless.
  ///
  /// In en, this message translates to:
  /// **'Wireless Debugging (Recommended)'**
  String get connMethodWireless;

  /// No description provided for @connMethodWirelessDesc.
  ///
  /// In en, this message translates to:
  /// **'Pair once on Wi-Fi with a 6-digit code. No PC or Root needed.'**
  String get connMethodWirelessDesc;

  /// No description provided for @connMethodNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network Debugging (Loopback TCP)'**
  String get connMethodNetwork;

  /// No description provided for @connMethodNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'Connect to an existing 127.0.0.1 ADB port on trusted networks.'**
  String get connMethodNetworkDesc;

  /// No description provided for @connMethodShizuku.
  ///
  /// In en, this message translates to:
  /// **'Shizuku'**
  String get connMethodShizuku;

  /// No description provided for @connMethodShizukuDesc.
  ///
  /// In en, this message translates to:
  /// **'Reuse an active Shizuku service for shell or root operations.'**
  String get connMethodShizukuDesc;

  /// No description provided for @connMethodRoot.
  ///
  /// In en, this message translates to:
  /// **'Root (su)'**
  String get connMethodRoot;

  /// No description provided for @connMethodRootDesc.
  ///
  /// In en, this message translates to:
  /// **'Monitor drops to uid 2000 via memory-safe Rust launcher.'**
  String get connMethodRootDesc;

  /// No description provided for @connectionWirelessPairingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair wireless debugging'**
  String get connectionWirelessPairingTitle;

  /// No description provided for @connectionWirelessPairingHint.
  ///
  /// In en, this message translates to:
  /// **'Open Developer Options → Wireless Debugging → Pair with code. You can also use split-screen or the Zelomuro Pair Quick Settings tile.'**
  String get connectionWirelessPairingHint;

  /// No description provided for @connectionPairingCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get connectionPairingCodeLabel;

  /// No description provided for @connectionPairSubmit.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get connectionPairSubmit;

  /// No description provided for @connectionDiscoverAction.
  ///
  /// In en, this message translates to:
  /// **'Discover service'**
  String get connectionDiscoverAction;

  /// No description provided for @connectionNetworkPortWarning.
  ///
  /// In en, this message translates to:
  /// **'Only connect to trusted local networks. Zelomuro connects exclusively to 127.0.0.1.'**
  String get connectionNetworkPortWarning;

  /// No description provided for @connectionPortLabel.
  ///
  /// In en, this message translates to:
  /// **'Local ADB port'**
  String get connectionPortLabel;

  /// No description provided for @connectionSavePort.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get connectionSavePort;

  /// No description provided for @connectionRequestShizuku.
  ///
  /// In en, this message translates to:
  /// **'Request Shizuku permission'**
  String get connectionRequestShizuku;

  /// No description provided for @fwVpnModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Tunnel mode'**
  String get fwVpnModeTitle;

  /// No description provided for @fwVpnModeFull.
  ///
  /// In en, this message translates to:
  /// **'Full Firewall'**
  String get fwVpnModeFull;

  /// No description provided for @fwVpnModeDnsOnly.
  ///
  /// In en, this message translates to:
  /// **'DNS-Only Logging'**
  String get fwVpnModeDnsOnly;

  /// No description provided for @fwDnsLoggingToggle.
  ///
  /// In en, this message translates to:
  /// **'Log DNS domains (in-memory)'**
  String get fwDnsLoggingToggle;

  /// No description provided for @fwDnsLoggingSub.
  ///
  /// In en, this message translates to:
  /// **'Records queried domain names locally for correlation. No packet payloads stored.'**
  String get fwDnsLoggingSub;

  /// No description provided for @fwDnsLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No DNS queries logged yet.'**
  String get fwDnsLogEmpty;

  /// No description provided for @activityTabTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get activityTabTimeline;

  /// No description provided for @activityTabByApp.
  ///
  /// In en, this message translates to:
  /// **'By App'**
  String get activityTabByApp;

  /// No description provided for @activityTabByType.
  ///
  /// In en, this message translates to:
  /// **'By Type'**
  String get activityTabByType;

  /// No description provided for @activityTabPermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get activityTabPermissions;

  /// No description provided for @settingsExportLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'Export local activity (ZIP)'**
  String get settingsExportLogsTitle;

  /// No description provided for @settingsExportLogsSub.
  ///
  /// In en, this message translates to:
  /// **'Streams CSV + summary.md via Android Storage Access Framework.'**
  String get settingsExportLogsSub;

  /// No description provided for @settingsNotifSummaryToggle.
  ///
  /// In en, this message translates to:
  /// **'Show summary in monitor notification'**
  String get settingsNotifSummaryToggle;

  /// No description provided for @settingsNotifAttentionToggle.
  ///
  /// In en, this message translates to:
  /// **'Attention alerts'**
  String get settingsNotifAttentionToggle;

  /// No description provided for @settingsAllowPreinstalledToggle.
  ///
  /// In en, this message translates to:
  /// **'Allow preinstalled app removal'**
  String get settingsAllowPreinstalledToggle;

  /// No description provided for @settingsAutoRefreezeToggle.
  ///
  /// In en, this message translates to:
  /// **'Auto-refreeze re-enabled apps'**
  String get settingsAutoRefreezeToggle;

  /// No description provided for @settingsExpertModeToggle.
  ///
  /// In en, this message translates to:
  /// **'Expert mode (unlock advanced actions)'**
  String get settingsExpertModeToggle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
