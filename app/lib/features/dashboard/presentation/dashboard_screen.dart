import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/widgets/attention_card.dart';
import '../../../core/widgets/event_row.dart';
import '../../../core/widgets/metric_tile.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/simulated_banner.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/traffic_bar_chart.dart';
import '../../../core/widgets/unavailable_feature_card.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../../simulation/synthetic_dashboard.dart';
import '../../apps/presentation/apps_view_model.dart';
import '../../shell/presentation/shell_view_model.dart';
import 'dashboard_view_model.dart';

/// Dashboard screen derived from Stitch Concept 1 ("Sentinel Shield").
///
/// Protection hero truthfully reports that the local firewall is unavailable.
/// "Monitored apps" displays the real in-memory Android inventory count.
/// All traffic, tracker, attention, and event sections are marked as simulated.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final appsAsync = ref.watch(appsViewModelProvider);
    final dashState = ref.watch(dashboardViewModelProvider);
    final dashVm = ref.read(dashboardViewModelProvider.notifier);
    final shellVm = ref.read(shellViewModelProvider.notifier);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final numFmt = NumberFormat.decimalPattern(localeTag);

    final sim = kSimulatedDashboard.value;
    final buckets = sim.bucketsByRange[dashState.range] ?? const [];
    final safeIdx = buckets.isEmpty
        ? 0
        : dashState.selectedBarIndex.clamp(0, buckets.length - 1);
    final selectedBucket = buckets.isNotEmpty ? buckets[safeIdx] : null;

    final monitoredValue = appsAsync.when(
      data: (data) => numFmt.format(data.inventory.totalCount),
      loading: () => '—',
      error: (_, _) => '—',
    );
    final monitoredSubtitle = appsAsync.when(
      data: (data) =>
          l10n.dashboardMetricMonitoredSubtitle(data.inventory.systemCount),
      loading: () => l10n.dashboardMetricMonitoredLoading,
      error: (_, _) => l10n.dashboardMetricMonitoredError,
    );

    return Scaffold(
      appBar: const ZeloTopBar(),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          UnavailableFeatureCard(
            key: const Key('dashboard_protection_hero'),
            icon: Icons.gpp_maybe_outlined,
            pillLabel: l10n.comingInMilestone2,
            title: l10n.dashboardProtectionTitle,
            subtitle: l10n.dashboardProtectionSubtitle,
            body: l10n.dashboardProtectionBody,
            disabledActionLabel: l10n.dashboardEnableProtection,
            footnote: l10n.dashboardProtectionUnavailableNote,
          ),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumn = constraints.maxWidth >= 320;
              final tileWidth = twoColumn
                  ? (constraints.maxWidth - ZelomuroSpacing.sm) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: ZelomuroSpacing.sm,
                runSpacing: ZelomuroSpacing.sm,
                children: [
                  SizedBox(
                    width: tileWidth,
                    child: MetricTile(
                      label: l10n.dashboardMetricMonitored,
                      value: monitoredValue,
                      icon: Icons.apps_outlined,
                      subtitle: monitoredSubtitle,
                      badgeText: l10n.dashboardMetricMonitoredReal,
                      badgeTone: StatusPillTone.primary,
                      onTap: () => shellVm.selectTab(ShellTab.apps),
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: MetricTile(
                      label: l10n.dashboardMetricBlocked,
                      value: numFmt.format(sim.blockedCount),
                      icon: Icons.block_outlined,
                      badgeText: l10n.simulatedTag,
                      badgeTone: StatusPillTone.simulated,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: MetricTile(
                      label: l10n.dashboardMetricTrackers,
                      value: numFmt.format(sim.trackerCount),
                      icon: Icons.visibility_off_outlined,
                      badgeText: l10n.simulatedTag,
                      badgeTone: StatusPillTone.simulated,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: MetricTile(
                      label: l10n.dashboardMetricTraffic,
                      value: sim.trafficDown,
                      icon: Icons.swap_vert_outlined,
                      subtitle: '${sim.trafficUp} ↑',
                      badgeText: l10n.simulatedTag,
                      badgeTone: StatusPillTone.simulated,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          const SimulatedBanner(key: Key('dashboard_simulated_banner')),
          const SizedBox(height: ZelomuroSpacing.lg),
          ZeloCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: ZelomuroSpacing.sm,
                  runSpacing: ZelomuroSpacing.sm,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.dashboardTrafficTitle,
                      style: textTheme.titleMedium,
                    ),
                    StatusPill(
                      label: l10n.simulatedTag,
                      icon: Icons.science_outlined,
                      tone: StatusPillTone.simulated,
                      compact: true,
                    ),
                  ],
                ),
                if (selectedBucket != null) ...[
                  const SizedBox(height: ZelomuroSpacing.xs),
                  Text(
                    l10n.dashboardTrafficCaption(
                      selectedBucket.label,
                      '${selectedBucket.downMb.toStringAsFixed(0)} MB',
                      '${selectedBucket.upMb.toStringAsFixed(1)} MB',
                      selectedBucket.blockedCount,
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(height: ZelomuroSpacing.md),
                Wrap(
                  spacing: ZelomuroSpacing.xs,
                  children: [
                    for (final entry in [
                      (TrafficRange.oneHour, l10n.dashboardRange1h),
                      (TrafficRange.sixHours, l10n.dashboardRange6h),
                      (TrafficRange.twentyFourHours, l10n.dashboardRange24h),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: dashState.range == entry.$1,
                        onSelected: (_) => dashVm.selectRange(entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: ZelomuroSpacing.md),
                TrafficBarChart(
                  buckets: buckets,
                  selectedIndex: safeIdx,
                  onSelected: dashVm.selectBar,
                ),
                const SizedBox(height: ZelomuroSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        buckets.isNotEmpty ? buckets.first.label : '',
                        style: textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.dashboardTapBarHint,
                        style: textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        buckets.isNotEmpty
                            ? buckets.last.label
                            : l10n.dashboardNow,
                        style: textTheme.bodySmall,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          SectionHeader(title: l10n.dashboardAttentionTitle, count: 2),
          const SizedBox(height: ZelomuroSpacing.sm),
          AttentionCard(
            icon: Icons.forum_outlined,
            appName: l10n.simAttnSocialTitle,
            packageName: 'example.luminary.social',
            badgeLabel: l10n.statusInferredRisk,
            badgeIcon: Icons.analytics_outlined,
            badgeTone: StatusPillTone.warning,
            description: l10n.simAttnSocialDetail,
            actionLabel: l10n.actionInspectApp,
            onAction: () => shellVm.selectTab(ShellTab.apps),
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          AttentionCard(
            icon: Icons.shopping_bag_outlined,
            appName: l10n.simAttnShopTitle,
            packageName: 'example.quickcart.shop',
            badgeLabel: l10n.statusObserved,
            badgeIcon: Icons.visibility_outlined,
            badgeTone: StatusPillTone.primary,
            description: l10n.simAttnShopDetail,
            actionLabel: l10n.actionReviewRules,
            onAction: () => shellVm.selectTab(ShellTab.firewall),
          ),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          SectionHeader(title: l10n.dashboardRecentEventsTitle, count: 3),
          const SizedBox(height: ZelomuroSpacing.sm),
          EventRow(
            icon: Icons.gpp_bad_outlined,
            title: l10n.simEventTrackerTitle,
            subtitle: l10n.simEventTrackerSub,
            badgeLabel: '${l10n.statusObserved} · ${l10n.statusBlocked}',
            badgeIcon: Icons.block_outlined,
            badgeTone: StatusPillTone.danger,
            monospaceTitle: true,
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          EventRow(
            icon: Icons.upload_outlined,
            title: l10n.simEventSpikeTitle,
            subtitle: l10n.simEventSpikeSub,
            badgeLabel: l10n.statusInferredRisk,
            badgeIcon: Icons.analytics_outlined,
            badgeTone: StatusPillTone.warning,
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          EventRow(
            icon: Icons.info_outline,
            title: l10n.simEventSystemTitle,
            subtitle: l10n.simEventSystemSub,
            badgeLabel: l10n.statusOsLimit,
            badgeIcon: Icons.lock_outline,
            badgeTone: StatusPillTone.neutral,
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
        ],
      ),
    );
  }
}
