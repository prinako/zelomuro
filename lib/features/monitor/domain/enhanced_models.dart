import 'dart:convert';

/// Operating modes for Zelomuro's local VPN engine.
enum EnhancedVpnMode {
  fullFirewall('FULL_FIREWALL'),
  dnsOnly('DNS_ONLY');

  const EnhancedVpnMode(this.wireValue);
  final String wireValue;

  static EnhancedVpnMode fromWire(String value) {
    return EnhancedVpnMode.values.firstWhere(
      (e) => e.wireValue == value,
      orElse: () => EnhancedVpnMode.fullFirewall,
    );
  }
}

/// Connection backends supported for Enhanced Mode (Android 11+).
enum ConnectionBackend {
  wireless('wireless'),
  network('network'),
  shizuku('shizuku'),
  root('root');

  const ConnectionBackend(this.wireValue);
  final String wireValue;

  static ConnectionBackend fromWire(String value) {
    return ConnectionBackend.values.firstWhere(
      (e) => e.wireValue == value,
      orElse: () => ConnectionBackend.wireless,
    );
  }
}

enum MonitorRange {
  session(0),
  today(1),
  week(2),
  month(3);

  const MonitorRange(this.id);
  final int id;
}

class TrendBucket {
  const TrendBucket({
    required this.startMs,
    required this.total,
    required this.background,
    required this.hasCoverage,
  });

  final int startMs;
  final int total;
  final int background;
  final bool hasCoverage;

  factory TrendBucket.fromJson(Map<String, dynamic> json) => TrendBucket(
    startMs: (json['start_ms'] as num?)?.toInt() ?? 0,
    total: (json['total'] as num?)?.toInt() ?? 0,
    background: (json['background'] as num?)?.toInt() ?? 0,
    hasCoverage: json['has_coverage'] as bool? ?? false,
  );
}

class HeatmapCell {
  const HeatmapCell({
    required this.dayIndex,
    required this.hour,
    required this.count,
    required this.attentionCount,
  });

  final int dayIndex;
  final int hour;
  final int count;
  final int attentionCount;

  factory HeatmapCell.fromJson(Map<String, dynamic> json) => HeatmapCell(
    dayIndex: (json['day_index'] as num?)?.toInt() ?? 0,
    hour: (json['hour'] as num?)?.toInt() ?? 0,
    count: (json['count'] as num?)?.toInt() ?? 0,
    attentionCount: (json['attention_count'] as num?)?.toInt() ?? 0,
  );
}

class AppActivitySummary {
  const AppActivitySummary({
    required this.uid,
    required this.pkg,
    required this.total,
    required this.background,
    required this.rejected,
    required this.bytesSent,
    required this.bytesReceived,
    required this.isRoutineSystem,
  });

  final int uid;
  final String pkg;
  final int total;
  final int background;
  final int rejected;
  final int bytesSent;
  final int bytesReceived;
  final bool isRoutineSystem;

  factory AppActivitySummary.fromJson(Map<String, dynamic> json) =>
      AppActivitySummary(
        uid: (json['uid'] as num?)?.toInt() ?? 0,
        pkg: json['pkg'] as String? ?? '',
        total: (json['total'] as num?)?.toInt() ?? 0,
        background: (json['background'] as num?)?.toInt() ?? 0,
        rejected: (json['rejected'] as num?)?.toInt() ?? 0,
        bytesSent: (json['bytes_sent'] as num?)?.toInt() ?? 0,
        bytesReceived: (json['bytes_received'] as num?)?.toInt() ?? 0,
        isRoutineSystem: json['is_routine_system'] as bool? ?? false,
      );
}

class GroupActivitySummary {
  const GroupActivitySummary({
    required this.groupId,
    required this.total,
    required this.background,
    required this.appCount,
  });

  final String groupId;
  final int total;
  final int background;
  final int appCount;

  factory GroupActivitySummary.fromJson(Map<String, dynamic> json) =>
      GroupActivitySummary(
        groupId: json['group_id'] as String? ?? 'other',
        total: (json['total'] as num?)?.toInt() ?? 0,
        background: (json['background'] as num?)?.toInt() ?? 0,
        appCount: (json['app_count'] as num?)?.toInt() ?? 0,
      );
}

class AttentionFinding {
  const AttentionFinding({
    required this.ruleId,
    required this.uid,
    required this.pkg,
    required this.detail,
    required this.countOrBytes,
    required this.notify,
    required this.firstT,
    required this.lastT,
  });

  final String ruleId;
  final int uid;
  final String pkg;
  final String detail;
  final int countOrBytes;
  final bool notify;
  final int firstT;
  final int lastT;

  factory AttentionFinding.fromJson(Map<String, dynamic> json) =>
      AttentionFinding(
        ruleId: json['rule_id'] as String? ?? '',
        uid: (json['uid'] as num?)?.toInt() ?? 0,
        pkg: json['pkg'] as String? ?? '',
        detail: json['detail'] as String? ?? '',
        countOrBytes: (json['count_or_bytes'] as num?)?.toInt() ?? 0,
        notify: json['notify'] as bool? ?? false,
        firstT: (json['first_t'] as num?)?.toInt() ?? 0,
        lastT: (json['last_t'] as num?)?.toInt() ?? 0,
      );
}

class MonitorOverviewReport {
  const MonitorOverviewReport({
    required this.totalAccesses,
    required this.backgroundAccesses,
    required this.averagePerBucket,
    required this.peakBucket,
    required this.trends,
    required this.heatmap,
    required this.topApps,
    required this.byGroup,
    required this.attention,
  });

  final int totalAccesses;
  final int backgroundAccesses;
  final double averagePerBucket;
  final int peakBucket;
  final List<TrendBucket> trends;
  final List<HeatmapCell> heatmap;
  final List<AppActivitySummary> topApps;
  final List<GroupActivitySummary> byGroup;
  final List<AttentionFinding> attention;

  static const empty = MonitorOverviewReport(
    totalAccesses: 0,
    backgroundAccesses: 0,
    averagePerBucket: 0,
    peakBucket: 0,
    trends: [],
    heatmap: [],
    topApps: [],
    byGroup: [],
    attention: [],
  );

  factory MonitorOverviewReport.fromJsonString(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return MonitorOverviewReport(
        totalAccesses: (map['total_accesses'] as num?)?.toInt() ?? 0,
        backgroundAccesses: (map['background_accesses'] as num?)?.toInt() ?? 0,
        averagePerBucket: (map['average_per_bucket'] as num?)?.toDouble() ?? 0,
        peakBucket: (map['peak_bucket'] as num?)?.toInt() ?? 0,
        trends: (map['trends'] as List<dynamic>? ?? [])
            .map((e) => TrendBucket.fromJson(e as Map<String, dynamic>))
            .toList(),
        heatmap: (map['heatmap'] as List<dynamic>? ?? [])
            .map((e) => HeatmapCell.fromJson(e as Map<String, dynamic>))
            .toList(),
        topApps: (map['top_apps'] as List<dynamic>? ?? [])
            .map((e) => AppActivitySummary.fromJson(e as Map<String, dynamic>))
            .toList(),
        byGroup: (map['by_group'] as List<dynamic>? ?? [])
            .map(
              (e) => GroupActivitySummary.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
        attention: (map['attention'] as List<dynamic>? ?? [])
            .map((e) => AttentionFinding.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {
      return empty;
    }
  }
}

class DnsLogEntry {
  const DnsLogEntry({
    required this.timestampMs,
    required this.uid,
    required this.packageName,
    required this.domain,
    required this.qtype,
    required this.rcode,
    required this.answers,
  });

  final int timestampMs;
  final int uid;
  final String? packageName;
  final String domain;
  final int qtype;
  final int rcode;
  final List<String> answers;

  factory DnsLogEntry.fromJson(Map<String, dynamic> json) => DnsLogEntry(
    timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
    uid: (json['uid'] as num?)?.toInt() ?? -1,
    packageName: json['packageName'] as String?,
    domain: json['domain'] as String? ?? '',
    qtype: (json['qtype'] as num?)?.toInt() ?? 1,
    rcode: (json['rcode'] as num?)?.toInt() ?? 0,
    answers: (json['answers'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
  );
}

class AppComponentInfo {
  const AppComponentInfo({
    required this.type,
    required this.name,
    required this.exported,
    required this.enabled,
    required this.boot,
  });

  final String type;
  final String name;
  final bool exported;
  final bool enabled;
  final bool boot;

  factory AppComponentInfo.fromJson(Map<String, dynamic> json) =>
      AppComponentInfo(
        type: json['type'] as String? ?? '',
        name: json['name'] as String? ?? '',
        exported: json['exported'] as bool? ?? false,
        enabled: json['enabled'] as bool? ?? true,
        boot: json['boot'] as bool? ?? false,
      );
}

class AppProfileData {
  const AppProfileData({
    required this.packageName,
    required this.versionName,
    required this.versionCode,
    required this.minSdk,
    required this.targetSdk,
    required this.firstInstallTime,
    required this.lastUpdateTime,
    required this.installer,
    required this.source,
    required this.baseApkBytes,
    required this.totalApkBytes,
    required this.splitCount,
    required this.certSha256,
    required this.sameSignerApps,
    required this.nativeLibs,
    required this.components,
  });

  final String packageName;
  final String versionName;
  final int versionCode;
  final int minSdk;
  final int targetSdk;
  final int firstInstallTime;
  final int lastUpdateTime;
  final String installer;
  final String source;
  final int baseApkBytes;
  final int totalApkBytes;
  final int splitCount;
  final String certSha256;
  final List<String> sameSignerApps;
  final List<String> nativeLibs;
  final List<AppComponentInfo> components;

  factory AppProfileData.fromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return AppProfileData(
      packageName: map['packageName'] as String? ?? '',
      versionName: map['versionName'] as String? ?? '',
      versionCode: (map['versionCode'] as num?)?.toInt() ?? 0,
      minSdk: (map['minSdk'] as num?)?.toInt() ?? 0,
      targetSdk: (map['targetSdk'] as num?)?.toInt() ?? 0,
      firstInstallTime: (map['firstInstallTime'] as num?)?.toInt() ?? 0,
      lastUpdateTime: (map['lastUpdateTime'] as num?)?.toInt() ?? 0,
      installer: map['installer'] as String? ?? 'unknown',
      source: map['source'] as String? ?? 'sideloaded',
      baseApkBytes: (map['baseApkBytes'] as num?)?.toInt() ?? 0,
      totalApkBytes: (map['totalApkBytes'] as num?)?.toInt() ?? 0,
      splitCount: (map['splitCount'] as num?)?.toInt() ?? 0,
      certSha256: map['certSha256'] as String? ?? '',
      sameSignerApps: (map['sameSignerApps'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      nativeLibs: (map['nativeLibs'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      components: (map['components'] as List<dynamic>? ?? [])
          .map((e) => AppComponentInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class OwnedChangeEntry {
  const OwnedChangeEntry({
    required this.pkg,
    required this.uid,
    required this.action,
    required this.target,
    required this.timestampMs,
  });

  final String pkg;
  final int uid;
  final String action;
  final String target;
  final int timestampMs;

  factory OwnedChangeEntry.fromJson(Map<String, dynamic> json) =>
      OwnedChangeEntry(
        pkg: json['pkg'] as String? ?? '',
        uid: (json['uid'] as num?)?.toInt() ?? -1,
        action: json['action'] as String? ?? '',
        target: json['target'] as String? ?? '',
        timestampMs: (json['t'] as num?)?.toInt() ?? 0,
      );
}

/// Complete catalog of Jiumi's 25 capabilities grouped into 4 sections.
class CapabilityDef {
  const CapabilityDef({
    required this.id,
    required this.section,
    required this.readOnly,
  });

  final String id;
  final String section; // common | background | special | system
  final bool readOnly;

  static const List<CapabilityDef> all25 = [
    // Common (12)
    CapabilityDef(id: 'location', section: 'common', readOnly: false),
    CapabilityDef(id: 'camera', section: 'common', readOnly: false),
    CapabilityDef(id: 'microphone', section: 'common', readOnly: false),
    CapabilityDef(id: 'contacts', section: 'common', readOnly: false),
    CapabilityDef(id: 'photos', section: 'common', readOnly: false),
    CapabilityDef(id: 'phone', section: 'common', readOnly: false),
    CapabilityDef(id: 'sms', section: 'common', readOnly: false),
    CapabilityDef(id: 'calendar', section: 'common', readOnly: false),
    CapabilityDef(id: 'nearby_devices', section: 'common', readOnly: false),
    CapabilityDef(id: 'notifications', section: 'common', readOnly: false),
    CapabilityDef(id: 'health', section: 'common', readOnly: false),
    CapabilityDef(id: 'clipboard', section: 'common', readOnly: false),
    // Background & Network (5)
    CapabilityDef(id: 'network', section: 'background', readOnly: false),
    CapabilityDef(id: 'run_background', section: 'background', readOnly: false),
    CapabilityDef(
      id: 'battery_exemption',
      section: 'background',
      readOnly: false,
    ),
    CapabilityDef(id: 'exact_alarm', section: 'background', readOnly: false),
    CapabilityDef(id: 'boot_start', section: 'background', readOnly: false),
    // Special (6)
    CapabilityDef(id: 'overlay', section: 'special', readOnly: false),
    CapabilityDef(id: 'install_packages', section: 'special', readOnly: false),
    CapabilityDef(id: 'all_files', section: 'special', readOnly: false),
    CapabilityDef(id: 'usage_stats', section: 'special', readOnly: false),
    CapabilityDef(id: 'write_settings', section: 'special', readOnly: false),
    CapabilityDef(
      id: 'full_screen_intent',
      section: 'special',
      readOnly: false,
    ),
    // System (2, read-only)
    CapabilityDef(id: 'accessibility', section: 'system', readOnly: true),
    CapabilityDef(
      id: 'notification_listener',
      section: 'system',
      readOnly: true,
    ),
  ];
}

class EnhancedSnapshot {
  const EnhancedSnapshot({
    required this.enhancedSupported,
    required this.activeMethod,
    required this.monitoringState,
    required this.executionIdentity,
    required this.vpnMode,
    required this.dnsLoggingEnabled,
    required this.rustLoaded,
    required this.shizukuAlive,
    required this.shizukuGranted,
    required this.pairingStatus,
    required this.networkAdbPort,
    required this.allowPreinstalledUninstall,
    required this.autoRefreezeEnabled,
    required this.expertModeEnabled,
    required this.showSummaryInNotification,
    required this.attentionAlertsEnabled,
    this.sessionStartMs,
    this.lastPairingPort,
    this.lastConnectPort,
  });

  final bool enhancedSupported;
  final ConnectionBackend activeMethod;
  final String monitoringState;
  final String executionIdentity;
  final EnhancedVpnMode vpnMode;
  final bool dnsLoggingEnabled;
  final bool rustLoaded;
  final bool shizukuAlive;
  final bool shizukuGranted;
  final String pairingStatus;
  final int networkAdbPort;
  final bool allowPreinstalledUninstall;
  final bool autoRefreezeEnabled;
  final bool expertModeEnabled;
  final bool showSummaryInNotification;
  final bool attentionAlertsEnabled;
  final int? sessionStartMs;
  final int? lastPairingPort;
  final int? lastConnectPort;

  static const fallback = EnhancedSnapshot(
    enhancedSupported: false,
    activeMethod: ConnectionBackend.wireless,
    monitoringState: 'stopped',
    executionIdentity: 'shell',
    vpnMode: EnhancedVpnMode.fullFirewall,
    dnsLoggingEnabled: false,
    rustLoaded: false,
    shizukuAlive: false,
    shizukuGranted: false,
    pairingStatus: 'idle',
    networkAdbPort: 5555,
    allowPreinstalledUninstall: false,
    autoRefreezeEnabled: false,
    expertModeEnabled: false,
    showSummaryInNotification: false,
    attentionAlertsEnabled: true,
  );
}

class EnhancedOpResult {
  const EnhancedOpResult({
    required this.ok,
    required this.message,
    this.jsonPayload,
  });

  final bool ok;
  final String message;
  final String? jsonPayload;
}
