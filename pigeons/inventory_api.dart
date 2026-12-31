import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/apps/data/pigeon/inventory_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/online/prinako/zelomuro/inventory/InventoryApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'online.prinako.zelomuro.inventory'),
  ),
)
class PlatformPermission {
  const PlatformPermission({required this.name, required this.granted});

  final String name;
  final bool granted;
}

class PlatformApp {
  const PlatformApp({
    required this.packageName,
    required this.label,
    required this.versionCode,
    required this.isSystem,
    required this.targetSdk,
    required this.firstInstallTime,
    required this.lastUpdateTime,
    required this.permissions,
    this.versionName,
  });

  final String packageName;
  final String label;
  final String? versionName;
  final int versionCode;
  final bool isSystem;
  final int targetSdk;
  final int firstInstallTime;
  final int lastUpdateTime;
  final List<PlatformPermission> permissions;
}

class PlatformInventory {
  const PlatformInventory({required this.sdkInt, required this.apps});

  final int sdkInt;
  final List<PlatformApp> apps;
}

enum LaunchResult { opened, packageNotFound, unavailable }

@HostApi()
abstract class InventoryHostApi {
  @async
  PlatformInventory loadInventory();

  Uint8List? loadAppIcon(String packageName, int sizePx);

  LaunchResult openAppSettings(String packageName);

  LaunchResult openPrivacySettings();

  LaunchResult openPrivacyPolicy();
}
