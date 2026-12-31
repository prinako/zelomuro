import 'dart:collection';
import 'dart:typed_data';

import '../domain/entities/app_inventory.dart';
import '../domain/entities/app_permission.dart';
import '../domain/entities/installed_app.dart';
import '../domain/entities/settings_launch_result.dart';
import '../domain/permission_rules.dart';
import '../domain/repositories/inventory_repository.dart';
import 'inventory_platform_data_source.dart';
import 'pigeon/inventory_api.g.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl(
    this._dataSource, {
    this._maxCachedIcons = 128,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final InventoryPlatformDataSource _dataSource;
  final int _maxCachedIcons;
  final DateTime Function() _clock;
  final LinkedHashMap<String, Uint8List?> _iconCache = LinkedHashMap();

  @override
  Future<AppInventory> loadInventory() async {
    final platformInventory = await _dataSource.loadInventory();
    final apps = platformInventory.apps.map(_mapApp).toList(growable: false);
    return AppInventory(
      sdkInt: platformInventory.sdkInt,
      apps: apps,
      scannedAt: _clock(),
    );
  }

  @override
  Future<Uint8List?> loadAppIcon(String packageName, {int sizePx = 96}) async {
    final cacheKey = '$packageName@$sizePx';
    if (_iconCache.containsKey(cacheKey)) {
      final cached = _iconCache.remove(cacheKey);
      _iconCache[cacheKey] = cached;
      return cached;
    }

    final bytes = await _dataSource.loadAppIcon(packageName, sizePx);
    if (_iconCache.length >= _maxCachedIcons) {
      _iconCache.remove(_iconCache.keys.first);
    }
    _iconCache[cacheKey] = bytes;
    return bytes;
  }

  @override
  Future<SettingsLaunchResult> openAppSettings(String packageName) async {
    final result = await _dataSource.openAppSettings(packageName);
    return _mapLaunchResult(result);
  }

  @override
  Future<SettingsLaunchResult> openPrivacySettings() async {
    final result = await _dataSource.openPrivacySettings();
    return _mapLaunchResult(result);
  }

  @override
  Future<SettingsLaunchResult> openPrivacyPolicy() async {
    final result = await _dataSource.openPrivacyPolicy();
    return _mapLaunchResult(result);
  }

  InstalledApp _mapApp(PlatformApp dto) {
    final raw = dto.permissions
        .map((p) => RawPermission(name: p.name, granted: p.granted))
        .toList(growable: false);

    return InstalledApp(
      packageName: dto.packageName,
      label: dto.label,
      versionName: dto.versionName,
      versionCode: dto.versionCode,
      isSystem: dto.isSystem,
      targetSdk: dto.targetSdk,
      firstInstallTime: DateTime.fromMillisecondsSinceEpoch(
        dto.firstInstallTime,
      ),
      lastUpdateTime: DateTime.fromMillisecondsSinceEpoch(dto.lastUpdateTime),
      reviewedPermissions: PermissionRules.evaluateAll(raw),
    );
  }

  SettingsLaunchResult _mapLaunchResult(LaunchResult result) {
    return switch (result) {
      LaunchResult.opened => SettingsLaunchResult.opened,
      LaunchResult.packageNotFound => SettingsLaunchResult.packageNotFound,
      LaunchResult.unavailable => SettingsLaunchResult.unavailable,
    };
  }
}
