import '../../apps/domain/entities/app_inventory.dart';
import '../../apps/domain/entities/installed_app.dart';
import 'timeline_event.dart';

/// Pure-Dart diff engine comparing consecutive in-memory [AppInventory] scans.
///
/// Honest semantics:
/// - Never reconstructs events before monitoring began: when [previous] is null,
///   returns an empty list.
/// - Installs, updates, and removals are labeled [EventOrigin.observed].
/// - Permission changes between scans are labeled [EventOrigin.inferred] because
///   Zelomuro only sees snapshots, not the exact moment a grant changed.
abstract final class InventoryDiffEngine {
  static List<TimelineEvent> diff(
    AppInventory? previous,
    AppInventory current,
  ) {
    if (previous == null) {
      return const [];
    }

    final events = <TimelineEvent>[];
    final prevByPkg = <String, InstalledApp>{
      for (final app in previous.apps) app.packageName: app,
    };
    final currByPkg = <String, InstalledApp>{
      for (final app in current.apps) app.packageName: app,
    };
    final ts = current.scannedAt;

    for (final app in current.apps) {
      final prev = prevByPkg[app.packageName];
      if (prev == null) {
        events.add(
          TimelineEvent(
            id: 'inst:${app.packageName}:${ts.millisecondsSinceEpoch}',
            timestamp: ts,
            origin: EventOrigin.observed,
            kind: TimelineEventKind.appInstalled,
            packageName: app.packageName,
            appLabel: app.label,
            title: app.label,
            summary: app.versionName ?? '${app.versionCode}',
          ),
        );
        continue;
      }

      if (prev.versionCode != app.versionCode ||
          prev.lastUpdateTime != app.lastUpdateTime) {
        events.add(
          TimelineEvent(
            id: 'upd:${app.packageName}:${ts.millisecondsSinceEpoch}',
            timestamp: ts,
            origin: EventOrigin.observed,
            kind: TimelineEventKind.appUpdated,
            packageName: app.packageName,
            appLabel: app.label,
            title: app.label,
            summary:
                '${prev.versionName ?? prev.versionCode} → ${app.versionName ?? app.versionCode}',
          ),
        );
      }

      for (final currPerm in app.reviewedPermissions) {
        final prevPerm = prev.permissionFor(currPerm.category);
        if (prevPerm != null && prevPerm.state != currPerm.state) {
          events.add(
            TimelineEvent(
              id: 'perm:${app.packageName}:${currPerm.category.name}:${ts.millisecondsSinceEpoch}',
              timestamp: ts,
              origin: EventOrigin.inferred,
              kind: TimelineEventKind.permissionChanged,
              packageName: app.packageName,
              appLabel: app.label,
              title: app.label,
              summary:
                  '${currPerm.category.name}: ${prevPerm.state.name} → ${currPerm.state.name}',
              permissionCategory: currPerm.category,
              previousPermissionState: prevPerm.state,
              currentPermissionState: currPerm.state,
            ),
          );
        }
      }
    }

    for (final prev in previous.apps) {
      if (!currByPkg.containsKey(prev.packageName)) {
        events.add(
          TimelineEvent(
            id: 'rem:${prev.packageName}:${ts.millisecondsSinceEpoch}',
            timestamp: ts,
            origin: EventOrigin.observed,
            kind: TimelineEventKind.appRemoved,
            packageName: prev.packageName,
            appLabel: prev.label,
            title: prev.label,
            summary: prev.packageName,
          ),
        );
      }
    }

    return events;
  }
}
