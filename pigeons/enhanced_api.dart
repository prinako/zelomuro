import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/monitor/data/pigeon/enhanced_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/online/prinako/zelomuro/monitor/EnhancedApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'online.prinako.zelomuro.monitor'),
  ),
)
class EnhancedStatus {
  EnhancedStatus({
    required this.enhancedSupported,
    required this.activeMethod,
    required this.monitoringState,
    required this.executionIdentity,
    required this.vpnMode,
    required this.dnsLoggingEnabled,
    required this.rustLoaded,
    required this.shizukuAlive,
    required this.shizukuGranted,
    required this.pairingStatus,
    required this.networkAdbPort,
    required this.allowPreinstalledUninstall,
    required this.autoRefreezeEnabled,
    required this.expertModeEnabled,
    required this.showSummaryInNotification,
    required this.attentionAlertsEnabled,
    this.sessionStartMs,
    this.lastPairingPort,
    this.lastConnectPort,
  });

  bool enhancedSupported;
  String activeMethod;
  String monitoringState;
  String executionIdentity;
  String vpnMode;
  bool dnsLoggingEnabled;
  bool rustLoaded;
  bool shizukuAlive;
  bool shizukuGranted;
  String pairingStatus;
  int networkAdbPort;
  bool allowPreinstalledUninstall;
  bool autoRefreezeEnabled;
  bool expertModeEnabled;
  bool showSummaryInNotification;
  bool attentionAlertsEnabled;
  int? sessionStartMs;
  int? lastPairingPort;
  int? lastConnectPort;
}

class EnhancedActionResult {
  EnhancedActionResult({
    required this.ok,
    required this.message,
    this.jsonPayload,
  });

  bool ok;
  String message;
  String? jsonPayload;
}

@HostApi()
abstract class EnhancedHostApi {
  // Connection & Probe
  EnhancedStatus getEnhancedStatus();
  void setAccessMethod(String method);
  EnhancedActionResult startWirelessPairing();
  EnhancedActionResult submitPairingCode(String code);
  void setNetworkAdbPort(int port);
  void requestShizukuPermission();
  @async
  EnhancedActionResult startMonitoring();
  @async
  EnhancedActionResult stopMonitoring();
  String getProbeDiagnostics();

  // Monitor & Analytics
  String getOverviewReportJson(int rangeId);
  List<String> getWhitelistPackages();
  void setPackageWhitelisted(String packageName, bool excluded);
  void setNotificationOptions(bool showSummary, bool attentionAlerts);
  String getDnsLogsJson();
  void clearDnsLogs();
  void setVpnMode(String mode, bool dnsLoggingEnabled);

  // 25-Permission Center & Undo Ledger
  String getCapabilitiesOverviewJson();
  @async
  EnhancedActionResult toggleAppAccess(
    String packageName,
    int uid,
    String action,
    String permission,
    bool expert,
  );
  String getOwnedChangesJson();
  @async
  EnhancedActionResult undoAppChanges(String packageName);
  List<String> getOwnedNetworkRules();

  // App Profile & Management
  String getAppProfileJson(String packageName);
  @async
  EnhancedActionResult managePackage(
    String action,
    String packageName,
    bool keepData,
    bool resetUpdates,
  );
  void setAppManagementOptions(
    bool allowPreinstalledUninstall,
    bool autoRefreeze,
    bool expertMode,
  );
  List<String> listAppBackups();
  @async
  EnhancedActionResult backupApp(String packageName);
  bool deleteAppBackup(String packageName);

  // Local SAF ZIP Export
  @async
  EnhancedActionResult exportLogsZip(int fromMs, int toMs, int filterUid);
}
