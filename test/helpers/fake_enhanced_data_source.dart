import 'package:zelomuro/features/monitor/data/enhanced_data_source.dart';
import 'package:zelomuro/features/monitor/domain/enhanced_models.dart';

class FakeEnhancedDataSource implements EnhancedDataSource {
  EnhancedSnapshot snapshot = EnhancedSnapshot.fallback;
  MonitorOverviewReport report = MonitorOverviewReport.empty;
  List<DnsLogEntry> dnsLogs = const [];
  List<OwnedChangeEntry> ownedChanges = const [];
  List<String> networkRestricted = const [];
  List<String> whitelist = const [];
  List<String> backups = const [];
  Map<String, dynamic> capabilities = const {};
  AppProfileData? profile;

  @override
  Future<EnhancedSnapshot> getStatus() async => snapshot;

  @override
  Future<void> setAccessMethod(ConnectionBackend method) async {
    snapshot = EnhancedSnapshot(
      enhancedSupported: snapshot.enhancedSupported,
      activeMethod: method,
      monitoringState: snapshot.monitoringState,
      executionIdentity: method == ConnectionBackend.root ? 'root' : 'shell',
      vpnMode: snapshot.vpnMode,
      dnsLoggingEnabled: snapshot.dnsLoggingEnabled,
      rustLoaded: snapshot.rustLoaded,
      shizukuAlive: snapshot.shizukuAlive,
      shizukuGranted: snapshot.shizukuGranted,
      pairingStatus: snapshot.pairingStatus,
      networkAdbPort: snapshot.networkAdbPort,
      allowPreinstalledUninstall: snapshot.allowPreinstalledUninstall,
      autoRefreezeEnabled: snapshot.autoRefreezeEnabled,
      expertModeEnabled: snapshot.expertModeEnabled,
      showSummaryInNotification: snapshot.showSummaryInNotification,
      attentionAlertsEnabled: snapshot.attentionAlertsEnabled,
    );
  }

  @override
  Future<EnhancedOpResult> startWirelessPairing() async =>
      const EnhancedOpResult(ok: true, message: 'Discovering');

  @override
  Future<EnhancedOpResult> submitPairingCode(String code) async =>
      EnhancedOpResult(
        ok: code.length == 6,
        message: code.length == 6 ? 'Paired' : 'Invalid',
      );

  @override
  Future<void> setNetworkAdbPort(int port) async {}

  @override
  Future<void> requestShizukuPermission() async {}

  @override
  Future<EnhancedOpResult> startMonitoring() async =>
      const EnhancedOpResult(ok: true, message: 'Started');

  @override
  Future<EnhancedOpResult> stopMonitoring() async =>
      const EnhancedOpResult(ok: true, message: 'Stopped');

  @override
  Future<String> getProbeDiagnostics() async => '{}';

  @override
  Future<MonitorOverviewReport> getOverviewReport(MonitorRange range) async =>
      report;

  @override
  Future<List<String>> getWhitelistPackages() async => whitelist;

  @override
  Future<void> setPackageWhitelisted(String packageName, bool excluded) async {}

  @override
  Future<void> setNotificationOptions({
    required bool showSummary,
    required bool attentionAlerts,
  }) async {}

  @override
  Future<List<DnsLogEntry>> getDnsLogs() async => dnsLogs;

  @override
  Future<void> clearDnsLogs() async {
    dnsLogs = const [];
  }

  @override
  Future<void> setVpnMode({
    required EnhancedVpnMode mode,
    required bool dnsLoggingEnabled,
  }) async {}

  @override
  Future<Map<String, dynamic>> getCapabilitiesOverview() async => capabilities;

  @override
  Future<EnhancedOpResult> toggleAppAccess({
    required String packageName,
    required int uid,
    required String action,
    required String permission,
    bool expert = false,
  }) async => const EnhancedOpResult(ok: true, message: 'Applied');

  @override
  Future<List<OwnedChangeEntry>> getOwnedChanges() async => ownedChanges;

  @override
  Future<EnhancedOpResult> undoAppChanges(String packageName) async {
    ownedChanges = ownedChanges.where((c) => c.pkg != packageName).toList();
    return const EnhancedOpResult(ok: true, message: 'Undone');
  }

  @override
  Future<List<String>> getOwnedNetworkRules() async => networkRestricted;

  @override
  Future<AppProfileData?> getAppProfile(String packageName) async => profile;

  @override
  Future<EnhancedOpResult> managePackage({
    required String action,
    required String packageName,
    bool keepData = false,
    bool resetUpdates = false,
  }) async => const EnhancedOpResult(ok: true, message: 'Done');

  @override
  Future<void> setAppManagementOptions({
    required bool allowPreinstalledUninstall,
    required bool autoRefreeze,
    required bool expertMode,
  }) async {}

  @override
  Future<List<String>> listAppBackups() async => backups;

  @override
  Future<EnhancedOpResult> backupApp(String packageName) async =>
      const EnhancedOpResult(ok: true, message: 'Backed up');

  @override
  Future<bool> deleteAppBackup(String packageName) async => true;

  @override
  Future<EnhancedOpResult> exportLogsZip({
    required int fromMs,
    required int toMs,
    int filterUid = -1,
  }) async => const EnhancedOpResult(ok: true, message: 'Exported');
}
