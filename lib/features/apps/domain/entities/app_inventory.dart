import 'installed_app.dart';

class AppInventory {
  const AppInventory({
    required this.sdkInt,
    required this.apps,
    required this.scannedAt,
  });

  final int sdkInt;
  final List<InstalledApp> apps;
  final DateTime scannedAt;

  int get totalCount => apps.length;
  int get systemCount => apps.where((a) => a.isSystem).length;
  int get userCount => apps.where((a) => !a.isSystem).length;
}
