import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/entities/installed_app.dart';
import '../domain/entities/settings_launch_result.dart';
import 'apps_view_model.dart';
import 'widgets/app_icon_avatar.dart';
import 'widgets/permission_row.dart';

class AppDetailScreen extends ConsumerWidget {
  const AppDetailScreen({
    required this.packageName,
    super.key,
    this.initialApp,
  });

  final String packageName;
  final InstalledApp? initialApp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final appsAsync = ref.watch(appsViewModelProvider);
    final viewModel = ref.read(appsViewModelProvider.notifier);

    InstalledApp? currentApp;
    final loaded = appsAsync.asData?.value;
    if (loaded != null) {
      for (final app in loaded.inventory.apps) {
        if (app.packageName == packageName) {
          currentApp = app;
          break;
        }
      }
    } else {
      currentApp = initialApp;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(currentApp?.label ?? l10n.appDetailTitle),
        actions: [
          IconButton(
            tooltip: l10n.actionRefresh,
            onPressed: viewModel.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: currentApp == null
          ? EmptyState(
              icon: Icons.app_blocking_outlined,
              title: l10n.appDetailNotFound,
              action: FilledButton.icon(
                onPressed: viewModel.refresh,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10n.actionRefresh),
              ),
            )
          : _AppDetailBody(
              app: currentApp,
              onOpenAppSettings: () async {
                final result = await viewModel.openAppSettings(packageName);
                if (!context.mounted) {
                  return;
                }
                if (result == SettingsLaunchResult.packageNotFound) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.appDetailNotFound)),
                  );
                  await viewModel.refresh();
                } else if (result == SettingsLaunchResult.unavailable) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.appDetailSettingsUnavailable)),
                  );
                }
              },
              onOpenPrivacySettings: () async {
                final result = await viewModel.openPrivacySettings();
                if (!context.mounted) {
                  return;
                }
                if (result == SettingsLaunchResult.unavailable) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.appDetailSettingsUnavailable)),
                  );
                }
              },
            ),
    );
  }
}

class _AppDetailBody extends StatelessWidget {
  const _AppDetailBody({
    required this.app,
    required this.onOpenAppSettings,
    required this.onOpenPrivacySettings,
  });

  final InstalledApp app;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenPrivacySettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final dateFmt = DateFormat.yMMMd(localeName);

    final versionText = app.versionName != null && app.versionName!.isNotEmpty
        ? '${app.versionName} (${app.versionCode})'
        : '${l10n.appDetailVersionUnknown} (${app.versionCode})';

    return ListView(
      padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
      children: [
        ZeloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconAvatar(
                    packageName: app.packageName,
                    label: app.label,
                    size: 52,
                  ),
                  const SizedBox(width: ZelomuroSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.label, style: textTheme.headlineMedium),
                        const SizedBox(height: ZelomuroSpacing.xs),
                        Text(
                          app.packageName,
                          style: ZelomuroTypography.mono(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: ZelomuroSpacing.sm),
                        StatusPill(
                          label: app.isSystem
                              ? l10n.appDetailTypeSystem
                              : l10n.appDetailTypeUser,
                          icon: app.isSystem
                              ? Icons.memory_outlined
                              : Icons.person_outline,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ZelomuroSpacing.lg),
              const Divider(),
              const SizedBox(height: ZelomuroSpacing.md),
              _MetaRow(label: l10n.appDetailVersion, value: versionText),
              const SizedBox(height: ZelomuroSpacing.sm),
              _MetaRow(
                label: l10n.appDetailTargetSdk,
                value: 'API ${app.targetSdk}',
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
              _MetaRow(
                label: l10n.appDetailInstalled,
                value: dateFmt.format(app.firstInstallTime),
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
              _MetaRow(
                label: l10n.appDetailUpdated,
                value: dateFmt.format(app.lastUpdateTime),
              ),
            ],
          ),
        ),
        const SizedBox(height: ZelomuroSpacing.sectionGap),
        Text(l10n.appDetailPermissionsTitle, style: textTheme.titleMedium),
        const SizedBox(height: ZelomuroSpacing.sm),
        CoverageNotice(
          icon: Icons.visibility_outlined,
          text: l10n.appsGrantDoesNotProveUse,
        ),
        const SizedBox(height: ZelomuroSpacing.sm),
        ZeloCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < app.reviewedPermissions.length; i++) ...[
                PermissionRow(permission: app.reviewedPermissions[i]),
                if (i < app.reviewedPermissions.length - 1) const Divider(),
              ],
            ],
          ),
        ),
        const SizedBox(height: ZelomuroSpacing.lg),
        Text(
          l10n.appDetailPermissionsNote,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: ZelomuroSpacing.md),
        FilledButton.icon(
          onPressed: onOpenAppSettings,
          icon: const Icon(Icons.settings_outlined, size: 18),
          label: Text(l10n.actionOpenAndroidSettings),
        ),
        const SizedBox(height: ZelomuroSpacing.sm),
        OutlinedButton.icon(
          onPressed: onOpenPrivacySettings,
          icon: const Icon(Icons.privacy_tip_outlined, size: 18),
          label: Text(l10n.actionOpenPrivacySettings),
        ),
        const SizedBox(height: ZelomuroSpacing.md),
        CoverageNotice(
          icon: Icons.info_outline,
          text: l10n.appDetailPrivacyDashboardGuidance,
        ),
        const SizedBox(height: ZelomuroSpacing.xl),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: ZelomuroSpacing.md),
        Expanded(
          child: Text(
            value,
            style: ZelomuroTypography.mono(color: scheme.onSurface),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
