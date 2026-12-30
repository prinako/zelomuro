enum FirewallTunnelState { stopped, starting, active, stopping, revoked, error }

enum FirewallPolicyAction { allow, block }

enum AttributionKind { app, sharedUid, unknown, unsupportedApi }

enum TransportKind { wifi, cellular, other, none }

enum FirewallStartOutcome { started, permissionDenied, alreadyActive, failed }

class FirewallStatus {
  const FirewallStatus({
    this.state = FirewallTunnelState.stopped,
    this.activeSince,
    this.activeNetwork = TransportKind.none,
    this.bytesIn = 0,
    this.bytesOut = 0,
    this.blockedCount = 0,
    this.allowedCount = 0,
    this.loggingEnabled = false,
    this.statusMessage,
  });

  final FirewallTunnelState state;
  final DateTime? activeSince;
  final TransportKind activeNetwork;
  final int bytesIn;
  final int bytesOut;
  final int blockedCount;
  final int allowedCount;
  final bool loggingEnabled;
  final String? statusMessage;

  bool get isActive => state == FirewallTunnelState.active;

  FirewallStatus copyWith({
    FirewallTunnelState? state,
    DateTime? activeSince,
    TransportKind? activeNetwork,
    int? bytesIn,
    int? bytesOut,
    int? blockedCount,
    int? allowedCount,
    bool? loggingEnabled,
    String? statusMessage,
  }) {
    return FirewallStatus(
      state: state ?? this.state,
      activeSince: activeSince ?? this.activeSince,
      activeNetwork: activeNetwork ?? this.activeNetwork,
      bytesIn: bytesIn ?? this.bytesIn,
      bytesOut: bytesOut ?? this.bytesOut,
      blockedCount: blockedCount ?? this.blockedCount,
      allowedCount: allowedCount ?? this.allowedCount,
      loggingEnabled: loggingEnabled ?? this.loggingEnabled,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class TrafficFlow {
  const TrafficFlow({
    required this.timestamp,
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

  final DateTime timestamp;
  final AttributionKind attribution;
  final String? packageName;
  final String? appLabel;
  final List<String> sharedPackages;
  final String destinationIp;
  final int destinationPort;
  final String protocol;
  final String? domain;
  final int bytesOut;
  final int bytesIn;
  final FirewallPolicyAction action;
  final String reason;
}
