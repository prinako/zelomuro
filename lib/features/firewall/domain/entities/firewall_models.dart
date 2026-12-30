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
    this.bytesBlocked = 0,
    this.blockedCount = 0,
    this.allowedCount = 0,
    this.unidentifiedCount = 0,
    this.perAppAttributionSupported = true,
    this.loggingEnabled = false,
    this.statusMessage,
  });

  final FirewallTunnelState state;
  final DateTime? activeSince;
  final TransportKind activeNetwork;
  final int bytesIn;
  final int bytesOut;
  final int bytesBlocked;
  final int blockedCount;
  final int allowedCount;
  final int unidentifiedCount;
  final bool perAppAttributionSupported;
  final bool loggingEnabled;
  final String? statusMessage;

  bool get isActive => state == FirewallTunnelState.active;

  int get bytesAttemptedOut => bytesOut + bytesBlocked;

  FirewallStatus copyWith({
    FirewallTunnelState? state,
    DateTime? activeSince,
    TransportKind? activeNetwork,
    int? bytesIn,
    int? bytesOut,
    int? bytesBlocked,
    int? blockedCount,
    int? allowedCount,
    int? unidentifiedCount,
    bool? perAppAttributionSupported,
    bool? loggingEnabled,
    String? statusMessage,
  }) {
    return FirewallStatus(
      state: state ?? this.state,
      activeSince: activeSince ?? this.activeSince,
      activeNetwork: activeNetwork ?? this.activeNetwork,
      bytesIn: bytesIn ?? this.bytesIn,
      bytesOut: bytesOut ?? this.bytesOut,
      bytesBlocked: bytesBlocked ?? this.bytesBlocked,
      blockedCount: blockedCount ?? this.blockedCount,
      allowedCount: allowedCount ?? this.allowedCount,
      unidentifiedCount: unidentifiedCount ?? this.unidentifiedCount,
      perAppAttributionSupported:
          perAppAttributionSupported ?? this.perAppAttributionSupported,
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

class TrackerStatus {
  const TrackerStatus({
    this.bundledRuleCount = 0,
    this.trackerBlockingEnabled = true,
    this.blockedTrackerCount = 0,
    this.allowedDomainOverrides = const [],
  });

  final int bundledRuleCount;
  final bool trackerBlockingEnabled;
  final int blockedTrackerCount;
  final List<String> allowedDomainOverrides;

  TrackerStatus copyWith({
    int? bundledRuleCount,
    bool? trackerBlockingEnabled,
    int? blockedTrackerCount,
    List<String>? allowedDomainOverrides,
  }) {
    return TrackerStatus(
      bundledRuleCount: bundledRuleCount ?? this.bundledRuleCount,
      trackerBlockingEnabled:
          trackerBlockingEnabled ?? this.trackerBlockingEnabled,
      blockedTrackerCount: blockedTrackerCount ?? this.blockedTrackerCount,
      allowedDomainOverrides:
          allowedDomainOverrides ?? this.allowedDomainOverrides,
    );
  }
}

class TrackerAlert {
  const TrackerAlert({
    required this.id,
    required this.timestamp,
    required this.domain,
    required this.matchedRule,
    required this.category,
    required this.attribution,
    required this.sharedPackages,
    required this.overridden,
    this.packageName,
    this.appLabel,
  });

  final String id;
  final DateTime timestamp;
  final String domain;
  final String matchedRule;
  final String category;
  final AttributionKind attribution;
  final String? packageName;
  final String? appLabel;
  final List<String> sharedPackages;
  final bool overridden;

  TrackerAlert copyWith({bool? overridden}) {
    return TrackerAlert(
      id: id,
      timestamp: timestamp,
      domain: domain,
      matchedRule: matchedRule,
      category: category,
      attribution: attribution,
      packageName: packageName,
      appLabel: appLabel,
      sharedPackages: sharedPackages,
      overridden: overridden ?? this.overridden,
    );
  }
}

class MonitoringGap {
  const MonitoringGap({
    required this.startedAt,
    required this.reason,
    this.endedAt,
  });

  final DateTime startedAt;
  final DateTime? endedAt;
  final String reason;
}
