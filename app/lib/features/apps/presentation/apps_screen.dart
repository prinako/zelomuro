import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/entities/app_permission.dart';
import '../domain/entities/installed_app.dart';
import 'app_detail_screen.dart';
import 'apps_view_model.dart';
import 'widgets/app_icon_avatar.dart';
import 'widgets/permission_row.dart';

class AppsScreen extends ConsumerStatefulWidget {
  const AppsScreen({super.key});

  @override
  ConsumerState<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends ConsumerState<AppsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appsAsync = ref.watch(appsViewModelProvider);
    final viewModel = ref.read(appsViewModelProvider.notifier);

    return Scaffold(
      appBar: ZeloTopBar(title: l10n.appsTitle),
      body: appsAsync.when(
        loading: () => Center(
          child: Padding(
            padding: const EdgeInsets.all(ZelomuroSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: ZelomuroSpacing.md),
                Text(
                  l10n.appsLoading,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        error: (error, stackTrace) => ErrorState(
          title: l10n.appsErrorTitle,
          body: l10n.appsErrorBody,
          retryLabel: l10n.actionRetry,
          onRetry: viewModel.refresh,
        ),
        data: (data) => _AppsLoadedBody(
          data: data,
          searchController: _searchController,
          onRefresh: viewModel.refresh,
          onSearchChanged: viewModel.setSearchQuery,
          onClearSearch: () {
            _searchController.clear();
            viewModel.setSearchQuery('');
          },
          onShowSystemChanged: viewModel.setShowSystemApps,
          onSortChanged: viewModel.setSortMode,
          onToggleCategory: viewModel.toggleCategoryFilter,
        ),
      ),
    );
  }
}

class _AppsLoadedBody extends StatelessWidget {
  const _AppsLoadedBody({
    required this.data,
    required this.searchController,
    required this.onRefresh,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onShowSystemChanged,
    required this.onSortChanged,
    required this.onToggleCategory,
  });

  final AppsViewState data;
  final TextEditingController searchController;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<bool> onShowSystemChanged;
  final ValueChanged<AppsSortMode> onSortChanged;
  final ValueChanged<PermissionCategory> onToggleCategory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = data.visibleApps;
    final counts = data.grantCounts;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          CoverageNotice(
            text: l10n.appsCoverageNotice(data.inventory.totalCount),
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          CoverageNotice(
            icon: Icons.visibility_outlined,
            text: l10n.appsGrantDoesNotProveUse,
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          Text(l10n.appsSummaryTitle, style: textTheme.titleMedium),
          const SizedBox(height: ZelomuroSpacing.sm),
          Wrap(
            spacing: ZelomuroSpacing.sm,
            runSpacing: ZelomuroSpacing.sm,
            children: [
              for (final category in PermissionCategory.values)
                FilterChip(
                  selected: data.selectedCategory == category,
                  avatar: Icon(categoryIcon(category), size: 16),
                  label: Text(
                    '${localizedCategoryLabel(l10n, category)} · ${counts[category] ?? 0}',
                  ),
                  onSelected: (_) => onToggleCategory(category),
                ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.appsSearchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: data.searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: l10n.actionClearSearch,
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.close),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          Wrap(
            spacing: ZelomuroSpacing.sm,
            runSpacing: ZelomuroSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: data.showSystemApps,
                    onChanged: onShowSystemChanged,
                  ),
                  const SizedBox(width: ZelomuroSpacing.xs),
                  Flexible(
                    child: Text(
                      l10n.appsShowSystem,
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.actionRefresh,
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh),
                  ),
                  PopupMenuButton<AppsSortMode>(
                    initialValue: data.sortMode,
                    onSelected: onSortChanged,
                    tooltip: l10n.appsSortLabel,
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: AppsSortMode.nameAsc,
                        child: Text(l10n.appsSortName),
                      ),
                      PopupMenuItem(
                        value: AppsSortMode.sensitiveGrantsDesc,
                        child: Text(l10n.appsSortGrants),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ZelomuroSpacing.md,
                        vertical: ZelomuroSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: ZelomuroRadii.pill,
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.sort, size: 18),
                          const SizedBox(width: ZelomuroSpacing.xs),
                          Text(l10n.appsSortLabel, style: textTheme.labelLarge),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          Text(
            l10n.appsRefreshOnReturnNote,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          if (visible.isEmpty)
            EmptyState(icon: Icons.apps_outlined, title: l10n.appsEmpty)
          else
            for (final app in visible) ...[
              _AppListTile(
                app: app,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AppDetailScreen(
                        packageName: app.packageName,
                        initialApp: app,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
            ],
        ],
      ),
    );
  }
}

class _AppListTile extends StatelessWidget {
  const _AppListTile({required this.app, required this.onTap});

  final InstalledApp app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final grants = app.sensitiveGrantCount;

    return ZeloCard(
      variant: ZeloCardVariant.interactive,
      padding: const EdgeInsets.all(ZelomuroSpacing.md),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconAvatar(packageName: app.packageName, label: app.label),
          const SizedBox(width: ZelomuroSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.label, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  app.packageName,
                  style: ZelomuroTypography.mono(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ZelomuroSpacing.sm),
                Wrap(
                  spacing: ZelomuroSpacing.xs,
                  runSpacing: ZelomuroSpacing.xs,
                  children: [
                    if (app.isSystem)
                      StatusPill(
                        label: l10n.appsSystemBadge,
                        icon: Icons.memory_outlined,
                        tone: StatusPillTone.neutral,
                        compact: true,
                      ),
                    StatusPill(
                      label: grants == 0
                          ? l10n.appsNoSensitiveGrants
                          : l10n.appsGrantsCount(grants),
                      icon: grants == 0
                          ? Icons.shield_outlined
                          : Icons.key_outlined,
                      tone: grants == 0
                          ? StatusPillTone.neutral
                          : StatusPillTone.warning,
                      compact: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: ZelomuroSpacing.xs),
          Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
