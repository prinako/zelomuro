import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/apps/domain/entities/app_permission.dart';
import 'package:zelomuro/features/apps/domain/permission_rules.dart';

void main() {
  ReviewedPermission findCategory(
    List<ReviewedPermission> list,
    PermissionCategory category,
  ) {
    return list.firstWhere((p) => p.category == category);
  }

  group('PermissionRules', () {
    test('returns unknown for all categories when metadata is null', () {
      final result = PermissionRules.evaluateAll(null);
      expect(result.length, PermissionCategory.values.length);
      for (final item in result) {
        expect(item.state, PermissionState.unknown);
      }
    });

    test('returns notRequested for empty permission list', () {
      final result = PermissionRules.evaluateAll(const []);
      for (final item in result) {
        expect(item.state, PermissionState.notRequested);
      }
    });

    test('camera and microphone distinguish allowed vs notAllowed', () {
      final result = PermissionRules.evaluateAll(const [
        RawPermission(name: PermissionRules.camera, granted: true),
        RawPermission(name: PermissionRules.recordAudio, granted: false),
      ]);
      expect(
        findCategory(result, PermissionCategory.camera).state,
        PermissionState.allowed,
      );
      expect(
        findCategory(result, PermissionCategory.microphone).state,
        PermissionState.notAllowed,
      );
    });

    test('contacts is allowed if read OR write is granted', () {
      final result = PermissionRules.evaluateAll(const [
        RawPermission(name: PermissionRules.readContacts, granted: false),
        RawPermission(name: PermissionRules.writeContacts, granted: true),
      ]);
      expect(
        findCategory(result, PermissionCategory.contacts).state,
        PermissionState.allowed,
      );
    });

    test('photos marks selected-only access as limited', () {
      final result = PermissionRules.evaluateAll(const [
        RawPermission(name: PermissionRules.readMediaImages, granted: false),
        RawPermission(
          name: PermissionRules.readMediaVisualUserSelected,
          granted: true,
        ),
      ]);
      final photos = findCategory(result, PermissionCategory.photos);
      expect(photos.state, PermissionState.limited);
      expect(photos.detail, PermissionDetail.selectedPhotosOnly);
    });

    test('photos reports full allowed when media images granted', () {
      final result = PermissionRules.evaluateAll(const [
        RawPermission(name: PermissionRules.readMediaImages, granted: true),
        RawPermission(
          name: PermissionRules.readMediaVisualUserSelected,
          granted: true,
        ),
      ]);
      final photos = findCategory(result, PermissionCategory.photos);
      expect(photos.state, PermissionState.allowed);
      expect(photos.detail, PermissionDetail.none);
    });

    test('photos notes legacy storage grant', () {
      final result = PermissionRules.evaluateAll(const [
        RawPermission(name: PermissionRules.readExternalStorage, granted: true),
      ]);
      final photos = findCategory(result, PermissionCategory.photos);
      expect(photos.state, PermissionState.allowed);
      expect(photos.detail, PermissionDetail.legacyStorage);
    });

    test('location distinguishes precise, coarse limited, and background', () {
      final precise = findCategory(
        PermissionRules.evaluateAll(const [
          RawPermission(
            name: PermissionRules.accessFineLocation,
            granted: true,
          ),
          RawPermission(
            name: PermissionRules.accessCoarseLocation,
            granted: true,
          ),
          RawPermission(
            name: PermissionRules.accessBackgroundLocation,
            granted: true,
          ),
        ]),
        PermissionCategory.location,
      );
      expect(precise.state, PermissionState.allowed);
      expect(precise.detail, PermissionDetail.preciseLocation);
      expect(precise.hasBackgroundLocation, isTrue);

      final approx = findCategory(
        PermissionRules.evaluateAll(const [
          RawPermission(
            name: PermissionRules.accessFineLocation,
            granted: false,
          ),
          RawPermission(
            name: PermissionRules.accessCoarseLocation,
            granted: true,
          ),
        ]),
        PermissionCategory.location,
      );
      expect(approx.state, PermissionState.limited);
      expect(approx.detail, PermissionDetail.approximateLocation);
      expect(approx.hasBackgroundLocation, isFalse);
    });

    test('ignores blank permission entries', () {
      final result = PermissionRules.evaluateAll(const [
        RawPermission(name: '   ', granted: true),
      ]);
      for (final item in result) {
        expect(item.state, PermissionState.notRequested);
      }
    });
  });
}
