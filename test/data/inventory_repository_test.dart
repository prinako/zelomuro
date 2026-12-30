import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/apps/data/inventory_repository_impl.dart';
import 'package:zelomuro/features/apps/data/pigeon/inventory_api.g.dart';
import 'package:zelomuro/features/apps/domain/entities/app_permission.dart';
import 'package:zelomuro/features/apps/domain/entities/settings_launch_result.dart';

import '../helpers/fake_inventory_data_source.dart';

void main() {
  test('maps platform inventory DTOs into domain entities', () async {
    final fake = FakeInventoryDataSource();
    final now = DateTime.utc(2026, 12, 30);
    final repo = InventoryRepositoryImpl(fake, clock: () => now);

    final inventory = await repo.loadInventory();
    expect(inventory.sdkInt, 35);
    expect(inventory.scannedAt, now);
    expect(inventory.totalCount, 3);
    expect(inventory.systemCount, 1);
    expect(inventory.userCount, 2);

    final alpha = inventory.apps.firstWhere(
      (a) => a.packageName == 'example.alpha.notes',
    );
    expect(
      alpha.permissionFor(PermissionCategory.camera)?.state,
      PermissionState.allowed,
    );
    expect(
      alpha.permissionFor(PermissionCategory.photos)?.state,
      PermissionState.limited,
    );
  });

  test('caches app icons in memory with LRU bound', () async {
    final fake = FakeInventoryDataSource(iconBytes: Uint8List.fromList([1, 2]));
    final repo = InventoryRepositoryImpl(fake, maxCachedIcons: 2);

    await repo.loadAppIcon('example.a');
    await repo.loadAppIcon('example.a');
    expect(fake.iconLoadCount, 1);

    await repo.loadAppIcon('example.b');
    await repo.loadAppIcon('example.c'); // evicts example.a
    await repo.loadAppIcon('example.a');
    expect(fake.iconLoadCount, 4);
  });

  test('maps LaunchResult values accurately', () async {
    final fake = FakeInventoryDataSource(
      openAppSettingsResult: LaunchResult.packageNotFound,
      openPrivacySettingsResult: LaunchResult.unavailable,
    );
    final repo = InventoryRepositoryImpl(fake);

    expect(
      await repo.openAppSettings('example.missing'),
      SettingsLaunchResult.packageNotFound,
    );
    expect(await repo.openPrivacySettings(), SettingsLaunchResult.unavailable);
  });
}
