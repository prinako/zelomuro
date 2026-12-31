import 'dart:typed_data';

import 'pigeon/inventory_api.g.dart';

abstract interface class InventoryPlatformDataSource {
  Future<PlatformInventory> loadInventory();

  Future<Uint8List?> loadAppIcon(String packageName, int sizePx);

  Future<LaunchResult> openAppSettings(String packageName);

  Future<LaunchResult> openPrivacySettings();

  Future<LaunchResult> openPrivacyPolicy();
}

class PigeonInventoryDataSource implements InventoryPlatformDataSource {
  PigeonInventoryDataSource({InventoryHostApi? api})
    : _api = api ?? InventoryHostApi();

  final InventoryHostApi _api;

  @override
  Future<PlatformInventory> loadInventory() => _api.loadInventory();

  @override
  Future<Uint8List?> loadAppIcon(String packageName, int sizePx) =>
      _api.loadAppIcon(packageName, sizePx);

  @override
  Future<LaunchResult> openAppSettings(String packageName) =>
      _api.openAppSettings(packageName);

  @override
  Future<LaunchResult> openPrivacySettings() => _api.openPrivacySettings();

  @override
  Future<LaunchResult> openPrivacyPolicy() => _api.openPrivacyPolicy();
}
