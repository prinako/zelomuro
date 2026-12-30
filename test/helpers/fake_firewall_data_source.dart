import 'package:zelomuro/features/firewall/data/firewall_platform_data_source.dart';
import 'package:zelomuro/features/firewall/data/pigeon/firewall_api.g.dart';

class FakeFirewallDataSource implements FirewallPlatformDataSource {
  FakeFirewallDataSource({
    FirewallStatusSnapshot? initialStatus,
    this.startResult = FirewallStartResult.started,
  }) : _status =
           initialStatus ??
           FirewallStatusSnapshot(
             state: VpnTunnelState.stopped,
             activeNetwork: NetworkTransport.none,
             bytesIn: 0,
             bytesOut: 0,
             blockedCount: 0,
             allowedCount: 0,
             loggingEnabled: false,
           );

  FirewallStatusSnapshot _status;
  FirewallStartResult startResult;
  final Map<String, FirewallAction> _rules = {};
  final List<TrafficFlowRecord> flows = [];
  void Function(FirewallStatusSnapshot snapshot)? _listener;

  int startCalls = 0;
  int stopCalls = 0;

  void emitStatus(FirewallStatusSnapshot snapshot) {
    _status = snapshot;
    _listener?.call(snapshot);
  }

  @override
  Future<FirewallStatusSnapshot> getStatus() async => _status;

  @override
  Future<FirewallStartResult> startFirewall() async {
    startCalls += 1;
    if (startResult == FirewallStartResult.started) {
      emitStatus(
        FirewallStatusSnapshot(
          state: VpnTunnelState.active,
          activeSinceMs: DateTime.now().millisecondsSinceEpoch,
          activeNetwork: NetworkTransport.wifi,
          bytesIn: _status.bytesIn,
          bytesOut: _status.bytesOut,
          blockedCount: _status.blockedCount,
          allowedCount: _status.allowedCount,
          loggingEnabled: _status.loggingEnabled,
        ),
      );
    }
    return startResult;
  }

  @override
  Future<void> stopFirewall() async {
    stopCalls += 1;
    emitStatus(
      FirewallStatusSnapshot(
        state: VpnTunnelState.stopped,
        activeNetwork: NetworkTransport.none,
        bytesIn: _status.bytesIn,
        bytesOut: _status.bytesOut,
        blockedCount: _status.blockedCount,
        allowedCount: _status.allowedCount,
        loggingEnabled: _status.loggingEnabled,
      ),
    );
  }

  @override
  Future<void> setAppRule(String packageName, FirewallAction action) async {
    if (action == FirewallAction.allow) {
      _rules.remove(packageName);
    } else {
      _rules[packageName] = action;
    }
  }

  @override
  Future<List<FirewallRuleEntry>> getRules() async {
    return [
      for (final entry in _rules.entries)
        FirewallRuleEntry(packageName: entry.key, action: entry.value),
    ];
  }

  @override
  Future<void> setFlowLoggingEnabled(bool enabled) async {
    _status = FirewallStatusSnapshot(
      state: _status.state,
      activeSinceMs: _status.activeSinceMs,
      activeNetwork: _status.activeNetwork,
      bytesIn: _status.bytesIn,
      bytesOut: _status.bytesOut,
      blockedCount: _status.blockedCount,
      allowedCount: _status.allowedCount,
      loggingEnabled: enabled,
      statusMessage: _status.statusMessage,
    );
    emitStatus(_status);
  }

  @override
  Future<List<TrafficFlowRecord>> getRecentFlows(int limit) async {
    return flows.take(limit).toList();
  }

  @override
  Future<void> clearFlows() async {
    flows.clear();
  }

  @override
  void setStatusListener(void Function(FirewallStatusSnapshot snapshot)? cb) {
    _listener = cb;
  }
}
