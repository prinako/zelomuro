import '../../apps/domain/entities/app_permission.dart';

enum EventOrigin { observed, inferred, gap }

enum TimelineEventKind {
  appInstalled,
  appUpdated,
  appRemoved,
  permissionChanged,
  trackerBlocked,
  monitoringGap,
}

class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.timestamp,
    required this.origin,
    required this.kind,
    required this.title,
    required this.summary,
    this.packageName,
    this.appLabel,
    this.domain,
    this.matchedRule,
    this.category,
    this.overridden = false,
    this.permissionCategory,
    this.previousPermissionState,
    this.currentPermissionState,
    this.gapReason,
    this.gapEndedAt,
  });

  final String id;
  final DateTime timestamp;
  final EventOrigin origin;
  final TimelineEventKind kind;
  final String title;
  final String summary;
  final String? packageName;
  final String? appLabel;
  final String? domain;
  final String? matchedRule;
  final String? category;
  final bool overridden;
  final PermissionCategory? permissionCategory;
  final PermissionState? previousPermissionState;
  final PermissionState? currentPermissionState;
  final String? gapReason;
  final DateTime? gapEndedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'timestampMs': timestamp.millisecondsSinceEpoch,
    'origin': origin.name,
    'kind': kind.name,
    'title': title,
    'summary': summary,
    'packageName': packageName,
    'appLabel': appLabel,
    'domain': domain,
    'matchedRule': matchedRule,
    'category': category,
    'overridden': overridden,
    'permissionCategory': permissionCategory?.name,
    'previousPermissionState': previousPermissionState?.name,
    'currentPermissionState': currentPermissionState?.name,
    'gapReason': gapReason,
    'gapEndedAtMs': gapEndedAt?.millisecondsSinceEpoch,
  };

  static TimelineEvent? fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final tsMs = json['timestampMs'];
    final originName = json['origin'];
    final kindName = json['kind'];
    final title = json['title'];
    final summary = json['summary'];
    if (id is! String ||
        tsMs is! int ||
        originName is! String ||
        kindName is! String ||
        title is! String ||
        summary is! String) {
      return null;
    }

    final origin = _byName(EventOrigin.values, originName);
    final kind = _byName(TimelineEventKind.values, kindName);
    if (origin == null || kind == null) {
      return null;
    }

    final gapEndedAtMs = json['gapEndedAtMs'];
    return TimelineEvent(
      id: id,
      timestamp: DateTime.fromMillisecondsSinceEpoch(tsMs),
      origin: origin,
      kind: kind,
      title: title,
      summary: summary,
      packageName: json['packageName'] as String?,
      appLabel: json['appLabel'] as String?,
      domain: json['domain'] as String?,
      matchedRule: json['matchedRule'] as String?,
      category: json['category'] as String?,
      overridden: json['overridden'] as bool? ?? false,
      permissionCategory: _byName(
        PermissionCategory.values,
        json['permissionCategory'] as String?,
      ),
      previousPermissionState: _byName(
        PermissionState.values,
        json['previousPermissionState'] as String?,
      ),
      currentPermissionState: _byName(
        PermissionState.values,
        json['currentPermissionState'] as String?,
      ),
      gapReason: json['gapReason'] as String?,
      gapEndedAt: gapEndedAtMs is int
          ? DateTime.fromMillisecondsSinceEpoch(gapEndedAtMs)
          : null,
    );
  }

  static T? _byName<T extends Enum>(List<T> values, String? name) {
    if (name == null) {
      return null;
    }
    for (final v in values) {
      if (v.name == name) {
        return v;
      }
    }
    return null;
  }
}
