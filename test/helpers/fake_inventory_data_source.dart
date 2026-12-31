import 'dart:typed_data';

import 'package:zelomuro/features/apps/data/inventory_platform_data_source.dart';
import 'package:zelomuro/features/apps/data/pigeon/inventory_api.g.dart';

/// Synthetic in-memory data source for unit and widget tests.
class FakeInventoryDataSource implements InventoryPlatformDataSource {
  FakeInventoryDataSource({
    this.inventory,
    this.shouldThrow = false,
    this.openAppSettingsResult = LaunchResult.opened,
    this.openPrivacySettingsResult = LaunchResult.opened,
    this.openPrivacyPolicyResult = LaunchResult.opened,
    this.iconBytes,
  });

  PlatformInventory? inventory;
  bool shouldThrow;
  LaunchResult openAppSettingsResult;
  LaunchResult openPrivacySettingsResult;
  LaunchResult openPrivacyPolicyResult;
  Uint8List? iconBytes;
  int loadCount = 0;
  int iconLoadCount = 0;
  int openPrivacyPolicyCalls = 0;

  @override
  Future<PlatformInventory> loadInventory() async {
    loadCount += 1;
    if (shouldThrow) {
      throw Exception('Simulated platform failure');
    }
    return inventory ??
        PlatformInventory(
          sdkInt: 35,
          apps: [
            PlatformApp(
              packageName: 'example.alpha.notes',
              label: 'Alpha Notes',
              versionName: '1.2.3',
              versionCode: 12,
              isSystem: false,
              targetSdk: 35,
              firstInstallTime: 1700000000000,
              lastUpdateTime: 1710000000000,
              permissions: [
                PlatformPermission(
                  name: 'android.permission.CAMERA',
                  granted: true,
                ),
                PlatformPermission(
                  name: 'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
                  granted: true,
                ),
              ],
            ),
            PlatformApp(
              packageName: 'example.beta.maps',
              label: 'Beta Maps',
              versionName: '2.0.0',
              versionCode: 20,
              isSystem: false,
              targetSdk: 35,
              firstInstallTime: 1700000000000,
              lastUpdateTime: 1715000000000,
              permissions: [
                PlatformPermission(
                  name: 'android.permission.ACCESS_FINE_LOCATION',
                  granted: true,
                ),
                PlatformPermission(
                  name: 'android.permission.ACCESS_BACKGROUND_LOCATION',
                  granted: true,
                ),
                PlatformPermission(
                  name: 'android.permission.RECORD_AUDIO',
                  granted: false,
                ),
              ],
            ),
            PlatformApp(
              packageName: 'example.system.core',
              label: 'Core Service',
              versionName: null,
              versionCode: 1,
              isSystem: true,
              targetSdk: 35,
              firstInstallTime: 1690000000000,
              lastUpdateTime: 1690000000000,
              permissions: const [],
            ),
          ],
        );
  }

  @override
  Future<Uint8List?> loadAppIcon(String packageName, int sizePx) async {
    iconLoadCount += 1;
    return iconBytes;
  }

  @override
  Future<LaunchResult> openAppSettings(String packageName) async {
    return openAppSettingsResult;
  }

  @override
  Future<LaunchResult> openPrivacySettings() async {
    return openPrivacySettingsResult;
  }

  @override
  Future<LaunchResult> openPrivacyPolicy() async {
    openPrivacyPolicyCalls += 1;
    return openPrivacyPolicyResult;
  }
}
