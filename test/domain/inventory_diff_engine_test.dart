import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/apps/domain/entities/app_inventory.dart';
import 'package:zelomuro/features/apps/domain/entities/app_permission.dart';
import 'package:zelomuro/features/apps/domain/entities/installed_app.dart';
import 'package:zelomuro/features/history/domain/inventory_diff_engine.dart';
import 'package:zelomuro/features/history/domain/timeline_event.dart';

InstalledApp _app({
  required String pkg,
  required String label,
  int versionCode = 1,
  String versionName = '1.0.0',
  PermissionState cameraState = PermissionState.notRequested,
}) {
  return InstalledApp(
    packageName: pkg,
    label: label,
    versionCode: versionCode,
    versionName: versionName,
    isSystem: false,
    targetSdk: 35,
    firstInstallTime: DateTime.utc(2026, 1, 1),
    lastUpdateTime: DateTime.utc(2026, 1, versionCode),
    reviewedPermissions: [
      ReviewedPermission(
        category: PermissionCategory.camera,
        state: cameraState,
      ),
    ],
  );
}

void main() {
  test('first scan emits zero events (no retroactive reconstruction)', () {
    final first = AppInventory(
      sdkInt: 35,
      apps: [_app(pkg: 'example.a', label: 'Alpha')],
      scannedAt: DateTime.utc(2026, 12, 30, 12),
    );
    expect(InventoryDiffEngine.diff(null, first), isEmpty);
  });

  test('detects observed install, update, removal and inferred perm diff', () {
    final prev = AppInventory(
      sdkInt: 35,
      apps: [
        _app(pkg: 'example.stay', label: 'Stay', versionCode: 1),
        _app(pkg: 'example.removed', label: 'Removed'),
      ],
      scannedAt: DateTime.utc(2026, 12, 30, 12),
    );
    final curr = AppInventory(
      sdkInt: 35,
      apps: [
        _app(
          pkg: 'example.stay',
          label: 'Stay',
          versionCode: 2,
          versionName: '2.0.0',
          cameraState: PermissionState.allowed,
        ),
        _app(pkg: 'example.added', label: 'Added'),
      ],
      scannedAt: DateTime.utc(2026, 12, 30, 12, 5),
    );

    final events = InventoryDiffEngine.diff(prev, curr);
    final kinds = events.map((e) => e.kind).toSet();
    expect(kinds, {
      TimelineEventKind.appInstalled,
      TimelineEventKind.appUpdated,
      TimelineEventKind.appRemoved,
      TimelineEventKind.permissionChanged,
    });

    final permEvent = events.firstWhere(
      (e) => e.kind == TimelineEventKind.permissionChanged,
    );
    expect(permEvent.origin, EventOrigin.inferred);

    final installEvent = events.firstWhere(
      (e) => e.kind == TimelineEventKind.appInstalled,
    );
    expect(installEvent.origin, EventOrigin.observed);
  });
}
