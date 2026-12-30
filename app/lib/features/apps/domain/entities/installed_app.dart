import 'app_permission.dart';

class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.label,
    required this.versionCode,
    required this.isSystem,
    required this.targetSdk,
    required this.firstInstallTime,
    required this.lastUpdateTime,
    required this.reviewedPermissions,
    this.versionName,
  });

  final String packageName;
  final String label;
  final String? versionName;
  final int versionCode;
  final bool isSystem;
  final int targetSdk;
  final DateTime firstInstallTime;
  final DateTime lastUpdateTime;
  final List<ReviewedPermission> reviewedPermissions;

  int get sensitiveGrantCount =>
      reviewedPermissions.where((p) => p.isGrantedOrLimited).length;

  ReviewedPermission? permissionFor(PermissionCategory category) {
    for (final perm in reviewedPermissions) {
      if (perm.category == category) {
        return perm;
      }
    }
    return null;
  }
}
