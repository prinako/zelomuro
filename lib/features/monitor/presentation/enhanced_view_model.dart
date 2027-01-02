import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zelomuro/features/monitor/data/enhanced_data_source.dart';
import 'package:zelomuro/features/monitor/domain/enhanced_models.dart';

final enhancedDataSourceProvider = Provider<EnhancedDataSource>(
  (ref) => PigeonEnhancedDataSource(),
);

class EnhancedViewState {
  const EnhancedViewState({
    required this.status,
    required this.range,
    required this.overview,
    required this.dnsLogs,
    required this.ownedChanges,
    required this.networkRestricted,
    required this.whitelist,
    required this.backups,
    required this.capabilities,
    this.lastMessage,
  });

  final EnhancedSnapshot status;
  final MonitorRange range;
  final MonitorOverviewReport overview;
  final List<DnsLogEntry> dnsLogs;
  final List<OwnedChangeEntry> ownedChanges;
  final List<String> networkRestricted;
  final List<String> whitelist;
  final List<String> backups;
  final Map<String, dynamic> capabilities;
  final String? lastMessage;

  EnhancedViewState copyWith({
    EnhancedSnapshot? status,
    MonitorRange? range,
    MonitorOverviewReport? overview,
    List<DnsLogEntry>? dnsLogs,
    List<OwnedChangeEntry>? ownedChanges,
    List<String>? networkRestricted,
    List<String>? whitelist,
    List<String>? backups,
    Map<String, dynamic>? capabilities,
    String? lastMessage,
  }) {
    return EnhancedViewState(
      status: status ?? this.status,
      range: range ?? this.range,
      overview: overview ?? this.overview,
      dnsLogs: dnsLogs ?? this.dnsLogs,
      ownedChanges: ownedChanges ?? this.ownedChanges,
      networkRestricted: networkRestricted ?? this.networkRestricted,
      whitelist: whitelist ?? this.whitelist,
      backups: backups ?? this.backups,
      capabilities: capabilities ?? this.capabilities,
      lastMessage: lastMessage,
    );
  }
}

class EnhancedViewModel extends AsyncNotifier<EnhancedViewState> {
  EnhancedDataSource get _source => ref.read(enhancedDataSourceProvider);

  @override
  Future<EnhancedViewState> build() async {
    return _loadAll(MonitorRange.today);
  }

  Future<EnhancedViewState> _loadAll(MonitorRange range) async {
    final status = await _source.getStatus();
    final overview = await _source.getOverviewReport(range);
    final dnsLogs = await _source.getDnsLogs();
    final ownedChanges = await _source.getOwnedChanges();
    final netRules = await _source.getOwnedNetworkRules();
    final whitelist = await _source.getWhitelistPackages();
    final backups = await _source.listAppBackups();
    final capabilities = await _source.getCapabilitiesOverview();
    return EnhancedViewState(
      status: status,
      range: range,
      overview: overview,
      dnsLogs: dnsLogs,
      ownedChanges: ownedChanges,
      networkRestricted: netRules,
      whitelist: whitelist,
      backups: backups,
      capabilities: capabilities,
    );
  }

  Future<void> refresh() async {
    final currentRange = state.asData?.value.range ?? MonitorRange.today;
    state = AsyncData(await _loadAll(currentRange));
  }

  Future<void> setRange(MonitorRange range) async {
    final cur = state.asData?.value;
    if (cur == null) return;
    final overview = await _source.getOverviewReport(range);
    state = AsyncData(cur.copyWith(range: range, overview: overview));
  }

  Future<void> setAccessMethod(ConnectionBackend method) async {
    await _source.setAccessMethod(method);
    await refresh();
  }

  Future<EnhancedOpResult> startWirelessPairing() async {
    final res = await _source.startWirelessPairing();
    await refresh();
    return res;
  }

  Future<EnhancedOpResult> submitPairingCode(String code) async {
    final res = await _source.submitPairingCode(code);
    await refresh();
    return res;
  }

  Future<void> setNetworkAdbPort(int port) async {
    await _source.setNetworkAdbPort(port);
    await refresh();
  }

  Future<void> requestShizukuPermission() async {
    await _source.requestShizukuPermission();
    await refresh();
  }

  Future<EnhancedOpResult> toggleMonitoring() async {
    final cur = state.asData?.value;
    final running = cur?.status.monitoringState == 'running';
    final res = running
        ? await _source.stopMonitoring()
        : await _source.startMonitoring();
    await refresh();
    return res;
  }

  Future<void> setVpnMode({
    required EnhancedVpnMode mode,
    required bool dnsLoggingEnabled,
  }) async {
    await _source.setVpnMode(mode: mode, dnsLoggingEnabled: dnsLoggingEnabled);
    await refresh();
  }

  Future<void> clearDnsLogs() async {
    await _source.clearDnsLogs();
    await refresh();
  }

  Future<void> setPackageWhitelisted(String pkg, bool excluded) async {
    await _source.setPackageWhitelisted(pkg, excluded);
    await refresh();
  }

  Future<void> setNotificationOptions({
    required bool showSummary,
    required bool attentionAlerts,
  }) async {
    await _source.setNotificationOptions(
      showSummary: showSummary,
      attentionAlerts: attentionAlerts,
    );
    await refresh();
  }

  Future<void> setAppManagementOptions({
    required bool allowPreinstalledUninstall,
    required bool autoRefreeze,
    required bool expertMode,
  }) async {
    await _source.setAppManagementOptions(
      allowPreinstalledUninstall: allowPreinstalledUninstall,
      autoRefreeze: autoRefreeze,
      expertMode: expertMode,
    );
    await refresh();
  }

  Future<EnhancedOpResult> undoAppChanges(String pkg) async {
    final res = await _source.undoAppChanges(pkg);
    await refresh();
    return res;
  }

  Future<EnhancedOpResult> toggleAppAccess({
    required String packageName,
    required int uid,
    required String action,
    required String permission,
    bool expert = false,
  }) async {
    final res = await _source.toggleAppAccess(
      packageName: packageName,
      uid: uid,
      action: action,
      permission: permission,
      expert: expert,
    );
    await refresh();
    return res;
  }

  Future<EnhancedOpResult> managePackage({
    required String action,
    required String packageName,
    bool keepData = false,
    bool resetUpdates = false,
  }) async {
    final res = await _source.managePackage(
      action: action,
      packageName: packageName,
      keepData: keepData,
      resetUpdates: resetUpdates,
    );
    await refresh();
    return res;
  }

  Future<EnhancedOpResult> backupApp(String packageName) async {
    final res = await _source.backupApp(packageName);
    await refresh();
    return res;
  }

  Future<void> deleteBackup(String packageName) async {
    await _source.deleteAppBackup(packageName);
    await refresh();
  }

  Future<EnhancedOpResult> exportLogsZip({
    required int fromMs,
    required int toMs,
    int filterUid = -1,
  }) => _source.exportLogsZip(fromMs: fromMs, toMs: toMs, filterUid: filterUid);
}

final enhancedViewModelProvider =
    AsyncNotifierProvider<EnhancedViewModel, EnhancedViewState>(
      EnhancedViewModel.new,
    );

final appProfileProvider = FutureProvider.family<AppProfileData?, String>(
  (ref, packageName) =>
      ref.read(enhancedDataSourceProvider).getAppProfile(packageName),
);
