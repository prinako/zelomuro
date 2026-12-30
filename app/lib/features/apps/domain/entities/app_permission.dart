enum PermissionCategory { camera, microphone, contacts, photos, location }

enum PermissionState { allowed, limited, notAllowed, notRequested, unknown }

enum PermissionDetail {
  none,
  preciseLocation,
  approximateLocation,
  backgroundLocation,
  selectedPhotosOnly,
  legacyStorage,
}

class ReviewedPermission {
  const ReviewedPermission({
    required this.category,
    required this.state,
    this.detail = PermissionDetail.none,
    this.hasBackgroundLocation = false,
  });

  final PermissionCategory category;
  final PermissionState state;
  final PermissionDetail detail;
  final bool hasBackgroundLocation;

  /// True when the app holds full or limited access.
  bool get isGrantedOrLimited =>
      state == PermissionState.allowed || state == PermissionState.limited;
}

class RawPermission {
  const RawPermission({required this.name, required this.granted});

  final String name;
  final bool granted;
}
