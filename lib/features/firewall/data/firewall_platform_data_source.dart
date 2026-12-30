import 'pigeon/firewall_api.g.dart';

abstract interface class FirewallPlatformDataSource {
  Future<FirewallStatusSnapshot> getStatus();

  Future<FirewallStartResult> startFirewall();

  Future<void> stopFirewall();

  Future<void> setAppRule(String packageName, FirewallAction action);

  Future<List<FirewallRuleEntry>> getRules();

  Future<void> setFlowLoggingEnabled(bool enabled);

  Future<List<TrafficFlowRecord>> getRecentFlows(int limit);

  Future<void> clearFlows();

  Future<TrackerRuleStatus> getTrackerStatus();

  Future<void> setTrackerBlockingEnabled(bool enabled);

  Future<void> allowDomain(String domain);

  Future<void> removeDomainOverride(String domain);

  Future<List<TrackerAlertRecord>> getTrackerAlerts(int limit);

  Future<List<MonitoringGapRecord>> getMonitoringGaps(int limit);

  Future<void> clearAlerts();

  void setStatusListener(void Function(FirewallStatusSnapshot snapshot)? cb);
}

class _FlutterApiBridge implements FirewallFlutterApi {
  _FlutterApiBridge(this._onSnapshot);

  final void Function(FirewallStatusSnapshot snapshot) _onSnapshot;

  @override
  void onStatusChanged(FirewallStatusSnapshot snapshot) {
    _onSnapshot(snapshot);
  }
}

class PigeonFirewallDataSource implements FirewallPlatformDataSource {
  PigeonFirewallDataSource({FirewallHostApi? api})
    : _api = api ?? FirewallHostApi();

  final FirewallHostApi _api;

  @override
  Future<FirewallStatusSnapshot> getStatus() => _api.getStatus();

  @override
  Future<FirewallStartResult> startFirewall() => _api.startFirewall();

  @override
  Future<void> stopFirewall() => _api.stopFirewall();

  @override
  Future<void> setAppRule(String packageName, FirewallAction action) =>
      _api.setAppRule(packageName, action);

  @override
  Future<List<FirewallRuleEntry>> getRules() => _api.getRules();

  @override
  Future<void> setFlowLoggingEnabled(bool enabled) =>
      _api.setFlowLoggingEnabled(enabled);

  @override
  Future<List<TrafficFlowRecord>> getRecentFlows(int limit) =>
      _api.getRecentFlows(limit);

  @override
  Future<void> clearFlows() => _api.clearFlows();

  @override
  Future<TrackerRuleStatus> getTrackerStatus() => _api.getTrackerStatus();

  @override
  Future<void> setTrackerBlockingEnabled(bool enabled) =>
      _api.setTrackerBlockingEnabled(enabled);

  @override
  Future<void> allowDomain(String domain) => _api.allowDomain(domain);

  @override
  Future<void> removeDomainOverride(String domain) =>
      _api.removeDomainOverride(domain);

  @override
  Future<List<TrackerAlertRecord>> getTrackerAlerts(int limit) =>
      _api.getTrackerAlerts(limit);

  @override
  Future<List<MonitoringGapRecord>> getMonitoringGaps(int limit) =>
      _api.getMonitoringGaps(limit);

  @override
  Future<void> clearAlerts() => _api.clearAlerts();

  @override
  void setStatusListener(void Function(FirewallStatusSnapshot snapshot)? cb) {
    FirewallFlutterApi.setUp(cb == null ? null : _FlutterApiBridge(cb));
  }
}
