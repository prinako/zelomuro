import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/dimens.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/app_permission.dart';

String localizedCategoryLabel(
  AppLocalizations l10n,
  PermissionCategory category,
) {
  return switch (category) {
    PermissionCategory.camera => l10n.permCamera,
    PermissionCategory.microphone => l10n.permMicrophone,
    PermissionCategory.contacts => l10n.permContacts,
    PermissionCategory.photos => l10n.permPhotos,
    PermissionCategory.location => l10n.permLocation,
  };
}

IconData categoryIcon(PermissionCategory category) {
  return switch (category) {
    PermissionCategory.camera => Icons.photo_camera_outlined,
    PermissionCategory.microphone => Icons.mic_none_outlined,
    PermissionCategory.contacts => Icons.contacts_outlined,
    PermissionCategory.photos => Icons.photo_library_outlined,
    PermissionCategory.location => Icons.location_on_outlined,
  };
}

/// Permission row pairing icon + text + semantic tone with honest wording.
class PermissionRow extends StatelessWidget {
  const PermissionRow({required this.permission, super.key});

  final ReviewedPermission permission;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (
      String stateLabel,
      IconData stateIcon,
      StatusPillTone tone,
    ) = switch (permission.state) {
      PermissionState.allowed => (
        permission.detail == PermissionDetail.preciseLocation
            ? l10n.permStateAllowedPrecise
            : l10n.permStateAllowed,
        Icons.check_circle_outline,
        StatusPillTone.warning,
      ),
      PermissionState.limited => (
        switch (permission.detail) {
          PermissionDetail.selectedPhotosOnly => l10n.permStateLimitedPhotos,
          PermissionDetail.approximateLocation => l10n.permStateLimitedLocation,
          _ => l10n.permStateLimited,
        },
        Icons.adjust_outlined,
        StatusPillTone.primary,
      ),
      PermissionState.notAllowed => (
        l10n.permStateNotAllowed,
        Icons.block_outlined,
        StatusPillTone.neutral,
      ),
      PermissionState.notRequested => (
        l10n.permStateNotRequested,
        Icons.remove_circle_outline,
        StatusPillTone.neutral,
      ),
      PermissionState.unknown => (
        l10n.permStateUnknown,
        Icons.help_outline,
        StatusPillTone.neutral,
      ),
    };

    final extraDetail = switch (permission) {
      ReviewedPermission(hasBackgroundLocation: true) =>
        l10n.appDetailBackgroundLocation,
      ReviewedPermission(detail: PermissionDetail.legacyStorage) =>
        l10n.appDetailLegacyStorage,
      ReviewedPermission(state: PermissionState.notAllowed) =>
        l10n.permStateNotAllowedDetail,
      ReviewedPermission(state: PermissionState.unknown) =>
        l10n.permStateUnknownDetail,
      _ => null,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ZelomuroSpacing.lg,
        vertical: ZelomuroSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            categoryIcon(permission.category),
            size: 20,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: ZelomuroSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizedCategoryLabel(l10n, permission.category),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: ZelomuroSpacing.xs),
                StatusPill(
                  label: stateLabel,
                  icon: stateIcon,
                  tone: tone,
                  compact: true,
                ),
                if (extraDetail != null) ...[
                  const SizedBox(height: ZelomuroSpacing.xs),
                  Text(
                    extraDetail,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
