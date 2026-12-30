import '../domain/entities/firewall_models.dart';
import '../domain/repositories/firewall_repository.dart';
import 'firewall_platform_data_source.dart';
import 'pigeon/firewall_api.g.dart';

class FirewallRepositoryImpl implements FirewallRepository {
  FirewallRepositoryImpl(this._dataSource);

  final FirewallPlatformDataSource _dataSource;

  @override
  Future<FirewallStatus> getStatus() async {
    return _mapStatus(await _dataSource.getStatus());
  }

  @override
  Future<FirewallStartOutcome> startFirewall() async {
    return switch (await _dataSource.startFirewall()) {
      FirewallStartResult.started => FirewallStartOutcome.started,
      FirewallStartResult.permissionDenied =>
        FirewallStartOutcome.permissionDenied,
      FirewallStartResult.alreadyActive => FirewallStartOutcome.alreadyActive,
      FirewallStartResult.failed => FirewallStartOutcome.failed,
    };
  }

  @override
  Future<void> stopFirewall() => _dataSource.stopFirewall();

  @override
  Future<void> setAppRule(String packageName, FirewallPolicyAction action) {
    return _dataSource.setAppRule(
      packageName,
      action == FirewallPolicyAction.block
          ? FirewallAction.block
          : FirewallAction.allow,
    );
  }

  @override
  Future<Map<String, FirewallPolicyAction>> getRules() async {
    final entries = await _dataSource.getRules();
    return {
      for (final entry in entries)
        entry.packageName: entry.action == FirewallAction.block
            ? FirewallPolicyAction.block
            : FirewallPolicyAction.allow,
    };
  }

  @override
  Future<void> setFlowLoggingEnabled(bool enabled) =>
      _dataSource.setFlowLoggingEnabled(enabled);

  @override
  Future<List<TrafficFlow>> getRecentFlows({int limit = 200}) async {
    final records = await _dataSource.getRecentFlows(limit);
    return records.map(_mapFlow).toList(growable: false);
  }

  @override
  Future<void> clearFlows() => _dataSource.clearFlows();

  @override
  Future<TrackerStatus> getTrackerStatus() async {
    final s = await _dataSource.getTrackerStatus();
    return TrackerStatus(
      bundledRuleCount: s.bundledRuleCount,
      trackerBlockingEnabled: s.trackerBlockingEnabled,
      blockedTrackerCount: s.blockedTrackerCount,
      allowedDomainOverrides: List<String>.unmodifiable(
        s.allowedDomainOverrides,
      ),
    );
  }

  @override
  Future<void> setTrackerBlockingEnabled(bool enabled) =>
      _dataSource.setTrackerBlockingEnabled(enabled);

  @override
  Future<void> allowDomain(String domain) => _dataSource.allowDomain(domain);

  @override
  Future<void> removeDomainOverride(String domain) =>
      _dataSource.removeDomainOverride(domain);

  @override
  Future<List<TrackerAlert>> getTrackerAlerts({int limit = 200}) async {
    final list = await _dataSource.getTrackerAlerts(limit);
    return list.map(_mapAlert).toList(growable: false);
  }

  @override
  Future<List<MonitoringGap>> getMonitoringGaps({int limit = 100}) async {
    final list = await _dataSource.getMonitoringGaps(limit);
    return list
        .map(
          (g) => MonitoringGap(
            startedAt: DateTime.fromMillisecondsSinceEpoch(g.startedAtMs),
            endedAt: g.endedAtMs != null
                ? DateTime.fromMillisecondsSinceEpoch(g.endedAtMs!)
                : null,
            reason: g.reason,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> clearAlerts() => _dataSource.clearAlerts();

  @override
  void listenStatusChanges(void Function(FirewallStatus status) onStatus) {
    _dataSource.setStatusListener((snapshot) => onStatus(_mapStatus(snapshot)));
  }

  @override
  void stopListening() {
    _dataSource.setStatusListener(null);
  }

  FirewallStatus _mapStatus(FirewallStatusSnapshot snap) {
    return FirewallStatus(
      state: switch (snap.state) {
        VpnTunnelState.stopped => FirewallTunnelState.stopped,
        VpnTunnelState.starting => FirewallTunnelState.starting,
        VpnTunnelState.active => FirewallTunnelState.active,
        VpnTunnelState.stopping => FirewallTunnelState.stopping,
        VpnTunnelState.revoked => FirewallTunnelState.revoked,
        VpnTunnelState.error => FirewallTunnelState.error,
      },
      activeSince: snap.activeSinceMs != null
          ? DateTime.fromMillisecondsSinceEpoch(snap.activeSinceMs!)
          : null,
      activeNetwork: switch (snap.activeNetwork) {
        NetworkTransport.wifi => TransportKind.wifi,
        NetworkTransport.cellular => TransportKind.cellular,
        NetworkTransport.other => TransportKind.other,
        NetworkTransport.none => TransportKind.none,
      },
      bytesIn: snap.bytesIn,
      bytesOut: snap.bytesOut,
      bytesBlocked: snap.bytesBlocked,
      blockedCount: snap.blockedCount,
      allowedCount: snap.allowedCount,
      unidentifiedCount: snap.unidentifiedCount,
      perAppAttributionSupported: snap.perAppAttributionSupported,
      loggingEnabled: snap.loggingEnabled,
      statusMessage: snap.statusMessage,
    );
  }

  TrafficFlow _mapFlow(TrafficFlowRecord record) {
    return TrafficFlow(
      timestamp: DateTime.fromMillisecondsSinceEpoch(record.timestampMs),
      attribution: _mapAttribution(record.attribution),
      packageName: record.packageName,
      appLabel: record.appLabel,
      sharedPackages: List<String>.unmodifiable(record.sharedPackages),
      destinationIp: record.destinationIp,
      destinationPort: record.destinationPort,
      protocol: record.protocol,
      domain: record.domain,
      bytesOut: record.bytesOut,
      bytesIn: record.bytesIn,
      action: record.action == FirewallAction.block
          ? FirewallPolicyAction.block
          : FirewallPolicyAction.allow,
      reason: record.reason,
    );
  }

  TrackerAlert _mapAlert(TrackerAlertRecord record) {
    return TrackerAlert(
      id: record.id,
      timestamp: DateTime.fromMillisecondsSinceEpoch(record.timestampMs),
      domain: record.domain,
      matchedRule: record.matchedRule,
      category: record.category,
      attribution: _mapAttribution(record.attribution),
      packageName: record.packageName,
      appLabel: record.appLabel,
      sharedPackages: List<String>.unmodifiable(record.sharedPackages),
      overridden: record.overridden,
    );
  }

  AttributionKind _mapAttribution(FlowAttributionKind kind) {
    return switch (kind) {
      FlowAttributionKind.app => AttributionKind.app,
      FlowAttributionKind.sharedUid => AttributionKind.sharedUid,
      FlowAttributionKind.unknown => AttributionKind.unknown,
      FlowAttributionKind.unsupportedApi => AttributionKind.unsupportedApi,
    };
  }
}
