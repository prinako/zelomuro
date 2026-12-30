import 'entities/app_permission.dart';

/// Pure-Dart mapping from Android manifest permission flags to reviewed categories.
///
/// Honest semantics:
/// - "allowed" means the permission is currently granted in PackageManager.
/// - "limited" means Android grants partial access (selected photos, coarse location).
/// - "notAllowed" covers both denied and "ask every time" (not observable distinctly).
/// - "unknown" is returned when permission metadata is missing or malformed.
abstract final class PermissionRules {
  static const String camera = 'android.permission.CAMERA';
  static const String recordAudio = 'android.permission.RECORD_AUDIO';
  static const String readContacts = 'android.permission.READ_CONTACTS';
  static const String writeContacts = 'android.permission.WRITE_CONTACTS';
  static const String readMediaImages = 'android.permission.READ_MEDIA_IMAGES';
  static const String readMediaVideo = 'android.permission.READ_MEDIA_VIDEO';
  static const String readMediaVisualUserSelected =
      'android.permission.READ_MEDIA_VISUAL_USER_SELECTED';
  static const String readExternalStorage =
      'android.permission.READ_EXTERNAL_STORAGE';
  static const String accessFineLocation =
      'android.permission.ACCESS_FINE_LOCATION';
  static const String accessCoarseLocation =
      'android.permission.ACCESS_COARSE_LOCATION';
  static const String accessBackgroundLocation =
      'android.permission.ACCESS_BACKGROUND_LOCATION';

  static List<ReviewedPermission> evaluateAll(
    List<RawPermission>? rawPermissions,
  ) {
    if (rawPermissions == null) {
      return [
        for (final category in PermissionCategory.values)
          ReviewedPermission(
            category: category,
            state: PermissionState.unknown,
          ),
      ];
    }

    final map = <String, bool>{};
    for (final perm in rawPermissions) {
      final name = perm.name.trim();
      if (name.isEmpty) {
        continue;
      }
      // If a permission appears more than once, treat it as granted if any entry is granted.
      map[name] = (map[name] ?? false) || perm.granted;
    }

    return [
      _evaluateSimple(PermissionCategory.camera, map, const [camera]),
      _evaluateSimple(PermissionCategory.microphone, map, const [recordAudio]),
      _evaluateSimple(PermissionCategory.contacts, map, const [
        readContacts,
        writeContacts,
      ]),
      _evaluatePhotos(map),
      _evaluateLocation(map),
    ];
  }

  static ReviewedPermission _evaluateSimple(
    PermissionCategory category,
    Map<String, bool> map,
    List<String> keys,
  ) {
    var requested = false;
    var granted = false;
    for (final key in keys) {
      if (map.containsKey(key)) {
        requested = true;
        if (map[key] == true) {
          granted = true;
        }
      }
    }
    if (!requested) {
      return ReviewedPermission(
        category: category,
        state: PermissionState.notRequested,
      );
    }
    return ReviewedPermission(
      category: category,
      state: granted ? PermissionState.allowed : PermissionState.notAllowed,
    );
  }

  static ReviewedPermission _evaluatePhotos(Map<String, bool> map) {
    final fullKeys = [readMediaImages, readMediaVideo];
    final hasFullRequest = fullKeys.any(map.containsKey);
    final hasFullGrant = fullKeys.any((k) => map[k] == true);
    final hasSelectedRequest = map.containsKey(readMediaVisualUserSelected);
    final hasSelectedGrant = map[readMediaVisualUserSelected] == true;
    final hasLegacyRequest = map.containsKey(readExternalStorage);
    final hasLegacyGrant = map[readExternalStorage] == true;

    if (hasFullGrant) {
      return const ReviewedPermission(
        category: PermissionCategory.photos,
        state: PermissionState.allowed,
      );
    }
    if (hasSelectedGrant) {
      return const ReviewedPermission(
        category: PermissionCategory.photos,
        state: PermissionState.limited,
        detail: PermissionDetail.selectedPhotosOnly,
      );
    }
    if (hasLegacyGrant) {
      return const ReviewedPermission(
        category: PermissionCategory.photos,
        state: PermissionState.allowed,
        detail: PermissionDetail.legacyStorage,
      );
    }
    if (hasFullRequest || hasSelectedRequest || hasLegacyRequest) {
      return const ReviewedPermission(
        category: PermissionCategory.photos,
        state: PermissionState.notAllowed,
      );
    }
    return const ReviewedPermission(
      category: PermissionCategory.photos,
      state: PermissionState.notRequested,
    );
  }

  static ReviewedPermission _evaluateLocation(Map<String, bool> map) {
    final hasFineRequest = map.containsKey(accessFineLocation);
    final hasFineGrant = map[accessFineLocation] == true;
    final hasCoarseRequest = map.containsKey(accessCoarseLocation);
    final hasCoarseGrant = map[accessCoarseLocation] == true;
    final hasBgRequest = map.containsKey(accessBackgroundLocation);
    final hasBgGrant = map[accessBackgroundLocation] == true;

    if (hasFineGrant) {
      return ReviewedPermission(
        category: PermissionCategory.location,
        state: PermissionState.allowed,
        detail: PermissionDetail.preciseLocation,
        hasBackgroundLocation: hasBgGrant,
      );
    }
    if (hasCoarseGrant) {
      return ReviewedPermission(
        category: PermissionCategory.location,
        state: PermissionState.limited,
        detail: PermissionDetail.approximateLocation,
        hasBackgroundLocation: hasBgGrant,
      );
    }
    if (hasFineRequest || hasCoarseRequest || hasBgRequest) {
      return ReviewedPermission(
        category: PermissionCategory.location,
        state: PermissionState.notAllowed,
        detail: hasBgGrant
            ? PermissionDetail.backgroundLocation
            : PermissionDetail.none,
        hasBackgroundLocation: hasBgGrant,
      );
    }
    return const ReviewedPermission(
      category: PermissionCategory.location,
      state: PermissionState.notRequested,
    );
  }
}
