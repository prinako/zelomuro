import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/firewall/data/pigeon/firewall_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/online/prinako/zelomuro/firewall/FirewallApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'online.prinako.zelomuro.firewall'),
  ),
)
enum VpnTunnelState { stopped, starting, active, stopping, revoked, error }

enum FirewallAction { allow, block }

enum FlowAttributionKind { app, sharedUid, unknown, unsupportedApi }

enum NetworkTransport { wifi, cellular, other, none }

enum FirewallStartResult { started, permissionDenied, alreadyActive, failed }

class FirewallStatusSnapshot {
  const FirewallStatusSnapshot({
    required this.state,
    required this.activeNetwork,
    required this.bytesIn,
    required this.bytesOut,
    required this.blockedCount,
    required this.allowedCount,
    required this.loggingEnabled,
    this.activeSinceMs,
    this.statusMessage,
  });

  final VpnTunnelState state;
  final int? activeSinceMs;
  final NetworkTransport activeNetwork;
  final int bytesIn;
  final int bytesOut;
  final int blockedCount;
  final int allowedCount;
  final bool loggingEnabled;
  final String? statusMessage;
}

class FirewallRuleEntry {
  const FirewallRuleEntry({required this.packageName, required this.action});

  final String packageName;
  final FirewallAction action;
}

class TrafficFlowRecord {
  const TrafficFlowRecord({
    required this.timestampMs,
    required this.attribution,
    required this.sharedPackages,
    required this.destinationIp,
    required this.destinationPort,
    required this.protocol,
    required this.bytesOut,
    required this.bytesIn,
    required this.action,
    required this.reason,
    this.packageName,
    this.appLabel,
    this.domain,
  });

  final int timestampMs;
  final FlowAttributionKind attribution;
  final String? packageName;
  final String? appLabel;
  final List<String> sharedPackages;
  final String destinationIp;
  final int destinationPort;
  final String protocol;
  final String? domain;
  final int bytesOut;
  final int bytesIn;
  final FirewallAction action;
  final String reason;
}

@HostApi()
abstract class FirewallHostApi {
  FirewallStatusSnapshot getStatus();

  @async
  FirewallStartResult startFirewall();

  void stopFirewall();

  void setAppRule(String packageName, FirewallAction action);

  List<FirewallRuleEntry> getRules();

  void setFlowLoggingEnabled(bool enabled);

  List<TrafficFlowRecord> getRecentFlows(int limit);

  void clearFlows();
}

@FlutterApi()
abstract class FirewallFlutterApi {
  void onStatusChanged(FirewallStatusSnapshot snapshot);
}
