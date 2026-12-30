import '../entities/firewall_models.dart';

abstract interface class FirewallRepository {
  Future<FirewallStatus> getStatus();

  Future<FirewallStartOutcome> startFirewall();

  Future<void> stopFirewall();

  Future<void> setAppRule(String packageName, FirewallPolicyAction action);

  Future<Map<String, FirewallPolicyAction>> getRules();

  Future<void> setFlowLoggingEnabled(bool enabled);

  Future<List<TrafficFlow>> getRecentFlows({int limit = 200});

  Future<void> clearFlows();

  Future<TrackerStatus> getTrackerStatus();

  Future<void> setTrackerBlockingEnabled(bool enabled);

  Future<void> allowDomain(String domain);

  Future<void> removeDomainOverride(String domain);

  Future<List<TrackerAlert>> getTrackerAlerts({int limit = 200});

  Future<List<MonitoringGap>> getMonitoringGaps({int limit = 100});

  Future<void> clearAlerts();

  void listenStatusChanges(void Function(FirewallStatus status) onStatus);

  void stopListening();
}
