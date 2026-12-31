import 'dart:typed_data';

import '../entities/app_inventory.dart';
import '../entities/settings_launch_result.dart';

abstract interface class InventoryRepository {
  Future<AppInventory> loadInventory();

  Future<Uint8List?> loadAppIcon(String packageName, {int sizePx = 96});

  Future<SettingsLaunchResult> openAppSettings(String packageName);

  Future<SettingsLaunchResult> openPrivacySettings();

  Future<SettingsLaunchResult> openPrivacyPolicy();
}
