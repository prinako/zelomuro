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
}
