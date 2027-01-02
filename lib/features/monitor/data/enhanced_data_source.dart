import 'dart:convert';

import 'package:zelomuro/features/monitor/data/pigeon/enhanced_api.g.dart';
import 'package:zelomuro/features/monitor/domain/enhanced_models.dart';

abstract class EnhancedDataSource {
  Future<EnhancedSnapshot> getStatus();
  Future<void> setAccessMethod(ConnectionBackend method);
  Future<EnhancedOpResult> startWirelessPairing();
  Future<EnhancedOpResult> submitPairingCode(String code);
  Future<void> setNetworkAdbPort(int port);
  Future<void> requestShizukuPermission();
  Future<EnhancedOpResult> startMonitoring();
  Future<EnhancedOpResult> stopMonitoring();
  Future<String> getProbeDiagnostics();

  Future<MonitorOverviewReport> getOverviewReport(MonitorRange range);
  Future<List<String>> getWhitelistPackages();
  Future<void> setPackageWhitelisted(String packageName, bool excluded);
  Future<void> setNotificationOptions({
    required bool showSummary,
    required bool attentionAlerts,
  });
  Future<List<DnsLogEntry>> getDnsLogs();
  Future<void> clearDnsLogs();
  Future<void> setVpnMode({
    required EnhancedVpnMode mode,
    required bool dnsLoggingEnabled,
  });

  Future<Map<String, dynamic>> getCapabilitiesOverview();
  Future<EnhancedOpResult> toggleAppAccess({
    required String packageName,
    required int uid,
    required String action,
    required String permission,
    bool expert = false,
  });
  Future<List<OwnedChangeEntry>> getOwnedChanges();
  Future<EnhancedOpResult> undoAppChanges(String packageName);
  Future<List<String>> getOwnedNetworkRules();

  Future<AppProfileData?> getAppProfile(String packageName);
  Future<EnhancedOpResult> managePackage({
    required String action,
    required String packageName,
    bool keepData = false,
    bool resetUpdates = false,
  });
  Future<void> setAppManagementOptions({
    required bool allowPreinstalledUninstall,
    required bool autoRefreeze,
    required bool expertMode,
  });
  Future<List<String>> listAppBackups();
  Future<EnhancedOpResult> backupApp(String packageName);
  Future<bool> deleteAppBackup(String packageName);
  Future<EnhancedOpResult> exportLogsZip({
    required int fromMs,
    required int toMs,
    int filterUid = -1,
  });
}

class PigeonEnhancedDataSource implements EnhancedDataSource {
  PigeonEnhancedDataSource({EnhancedHostApi? api})
    : _api = api ?? EnhancedHostApi();

  final EnhancedHostApi _api;

  @override
  Future<EnhancedSnapshot> getStatus() async {
    final s = await _api.getEnhancedStatus();
    return EnhancedSnapshot(
      enhancedSupported: s.enhancedSupported,
      activeMethod: ConnectionBackend.fromWire(s.activeMethod),
      monitoringState: s.monitoringState,
      executionIdentity: s.executionIdentity,
      vpnMode: EnhancedVpnMode.fromWire(s.vpnMode),
      dnsLoggingEnabled: s.dnsLoggingEnabled,
      rustLoaded: s.rustLoaded,
      shizukuAlive: s.shizukuAlive,
      shizukuGranted: s.shizukuGranted,
      pairingStatus: s.pairingStatus,
      networkAdbPort: s.networkAdbPort,
      allowPreinstalledUninstall: s.allowPreinstalledUninstall,
      autoRefreezeEnabled: s.autoRefreezeEnabled,
      expertModeEnabled: s.expertModeEnabled,
      showSummaryInNotification: s.showSummaryInNotification,
      attentionAlertsEnabled: s.attentionAlertsEnabled,
      sessionStartMs: s.sessionStartMs,
      lastPairingPort: s.lastPairingPort,
      lastConnectPort: s.lastConnectPort,
    );
  }

  @override
  Future<void> setAccessMethod(ConnectionBackend method) =>
      _api.setAccessMethod(method.wireValue);

  @override
  Future<EnhancedOpResult> startWirelessPairing() async {
    final r = await _api.startWirelessPairing();
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<EnhancedOpResult> submitPairingCode(String code) async {
    final r = await _api.submitPairingCode(code);
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<void> setNetworkAdbPort(int port) => _api.setNetworkAdbPort(port);

  @override
  Future<void> requestShizukuPermission() => _api.requestShizukuPermission();

  @override
  Future<EnhancedOpResult> startMonitoring() async {
    final r = await _api.startMonitoring();
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<EnhancedOpResult> stopMonitoring() async {
    final r = await _api.stopMonitoring();
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<String> getProbeDiagnostics() => _api.getProbeDiagnostics();

  @override
  Future<MonitorOverviewReport> getOverviewReport(MonitorRange range) async {
    final raw = await _api.getOverviewReportJson(range.id);
    return MonitorOverviewReport.fromJsonString(raw);
  }

  @override
  Future<List<String>> getWhitelistPackages() => _api.getWhitelistPackages();

  @override
  Future<void> setPackageWhitelisted(String packageName, bool excluded) =>
      _api.setPackageWhitelisted(packageName, excluded);

  @override
  Future<void> setNotificationOptions({
    required bool showSummary,
    required bool attentionAlerts,
  }) => _api.setNotificationOptions(showSummary, attentionAlerts);

  @override
  Future<List<DnsLogEntry>> getDnsLogs() async {
    final raw = await _api.getDnsLogsJson();
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => DnsLogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> clearDnsLogs() => _api.clearDnsLogs();

  @override
  Future<void> setVpnMode({
    required EnhancedVpnMode mode,
    required bool dnsLoggingEnabled,
  }) => _api.setVpnMode(mode.wireValue, dnsLoggingEnabled);

  @override
  Future<Map<String, dynamic>> getCapabilitiesOverview() async {
    final raw = await _api.getCapabilitiesOverviewJson();
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<EnhancedOpResult> toggleAppAccess({
    required String packageName,
    required int uid,
    required String action,
    required String permission,
    bool expert = false,
  }) async {
    final r = await _api.toggleAppAccess(
      packageName,
      uid,
      action,
      permission,
      expert,
    );
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<List<OwnedChangeEntry>> getOwnedChanges() async {
    final raw = await _api.getOwnedChangesJson();
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => OwnedChangeEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<EnhancedOpResult> undoAppChanges(String packageName) async {
    final r = await _api.undoAppChanges(packageName);
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<List<String>> getOwnedNetworkRules() => _api.getOwnedNetworkRules();

  @override
  Future<AppProfileData?> getAppProfile(String packageName) async {
    final raw = await _api.getAppProfileJson(packageName);
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map.containsKey('error')) return null;
      return AppProfileData.fromJsonString(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<EnhancedOpResult> managePackage({
    required String action,
    required String packageName,
    bool keepData = false,
    bool resetUpdates = false,
  }) async {
    final r = await _api.managePackage(
      action,
      packageName,
      keepData,
      resetUpdates,
    );
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<void> setAppManagementOptions({
    required bool allowPreinstalledUninstall,
    required bool autoRefreeze,
    required bool expertMode,
  }) => _api.setAppManagementOptions(
    allowPreinstalledUninstall,
    autoRefreeze,
    expertMode,
  );

  @override
  Future<List<String>> listAppBackups() => _api.listAppBackups();

  @override
  Future<EnhancedOpResult> backupApp(String packageName) async {
    final r = await _api.backupApp(packageName);
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }

  @override
  Future<bool> deleteAppBackup(String packageName) =>
      _api.deleteAppBackup(packageName);

  @override
  Future<EnhancedOpResult> exportLogsZip({
    required int fromMs,
    required int toMs,
    int filterUid = -1,
  }) async {
    final r = await _api.exportLogsZip(fromMs, toMs, filterUid);
    return EnhancedOpResult(
      ok: r.ok,
      message: r.message,
      jsonPayload: r.jsonPayload,
    );
  }
}
