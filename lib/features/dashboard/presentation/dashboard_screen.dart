import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/metric_tile.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_switch_tile.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../apps/presentation/apps_view_model.dart';
import '../../firewall/domain/entities/firewall_models.dart';
import '../../firewall/presentation/firewall_view_model.dart';
import '../../firewall/presentation/widgets/firewall_consent_dialog.dart';
import '../../history/domain/timeline_event.dart';
import '../../history/presentation/widgets/history_event_tile.dart';
import '../../monitor/domain/enhanced_models.dart';
import '../../monitor/presentation/enhanced_view_model.dart';
import '../../monitor/presentation/permissions_center_screen.dart';
import '../../monitor/presentation/widgets/activity_charts.dart';
import '../../shell/presentation/shell_view_model.dart';

/// Live Dashboard backed by real app inventory (M1) and local VpnService state (M2).
///
/// Emerald/protected styling is shown ONLY when [FirewallTunnelState.active].
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final appsAsync = ref.watch(appsViewModelProvider);
    final fwAsync = ref.watch(firewallViewModelProvider);
    final fwVm = ref.read(firewallViewModelProvider.notifier);
    final shellVm = ref.read(shellViewModelProvider.notifier);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final numFmt = NumberFormat.decimalPattern(localeTag);

    final fwState = fwAsync.asData?.value ?? const FirewallViewState();
    final status = fwState.status;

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
          _ProtectionHeroCard(
            key: const Key('dashboard_protection_hero'),
            status: status,
            blockedRuleCount: fwState.blockedRuleCount,
            onStart: () async {
              final consented = await showFirewallConsentDialog(context);
              if (!consented || !context.mounted) {
                return;
              }
              final outcome = await fwVm.startFirewall();
              if (!context.mounted) {
                return;
              }
              if (outcome == FirewallStartOutcome.permissionDenied) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.fwPermissionDenied)),
                );
              } else if (outcome == FirewallStartOutcome.failed) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(l10n.fwStartFailed)));
              }
            },
            onStop: fwVm.stopFirewall,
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
                      value: numFmt.format(status.blockedCount),
                      icon: Icons.block_outlined,
                      subtitle: l10n.fwActiveRulesCount(
                        fwState.blockedRuleCount,
                      ),
                      badgeText: l10n.dashboardMetricLiveBadge,
                      badgeTone: StatusPillTone.neutral,
                      onTap: () => shellVm.selectTab(ShellTab.firewall),
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: MetricTile(
                      label: l10n.dashboardMetricAllowed,
                      value: numFmt.format(status.allowedCount),
                      icon: Icons.check_circle_outline,
                      badgeText: l10n.dashboardMetricLiveBadge,
                      badgeTone: StatusPillTone.neutral,
                      onTap: () => shellVm.selectTab(ShellTab.activity),
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: MetricTile(
                      key: const Key('dashboard_traffic_tile'),
                      label: l10n.dashboardMetricSessionTraffic,
                      value: l10n.trafficStatsReceived(
                        formatByteCount(status.bytesIn),
                      ),
                      icon: Icons.swap_vert_outlined,
                      subtitle:
                          '${l10n.trafficStatsForwarded(formatByteCount(status.bytesOut))} · ${l10n.trafficStatsBlocked(formatByteCount(status.bytesBlocked))} · ${l10n.trafficStatsAttempted(formatByteCount(status.bytesAttemptedOut))}',
                      badgeText: l10n.dashboardMetricLiveBadge,
                      badgeTone: StatusPillTone.neutral,
                      onTap: () => shellVm.selectTab(ShellTab.activity),
                    ),
                  ),
                ],
              );
            },
          ),
          if (!status.perAppAttributionSupported) ...[
            const SizedBox(height: ZelomuroSpacing.md),
            CoverageNotice(
              key: const Key('dashboard_unsupported_api_notice'),
              icon: Icons.lock_outline,
              title: l10n.fwUnsupportedApiTitle,
              text: l10n.fwUnsupportedApiBody,
            ),
          ],
          if (status.unidentifiedCount > 0) ...[
            const SizedBox(height: ZelomuroSpacing.md),
            CoverageNotice(
              key: const Key('dashboard_unidentified_notice'),
              icon: Icons.help_outline,
              text: l10n.fwUnidentifiedTrafficNotice(status.unidentifiedCount),
            ),
          ],
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          ZeloCard(
            key: const Key('dashboard_tracker_card'),
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ZeloSwitchTile(
                  leading: Icon(
                    Icons.visibility_off_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: l10n.m3TrackerCardTitle,
                  subtitle:
                      '${l10n.m3TrackerRulesLoaded(fwState.trackerStatus.bundledRuleCount)} · ${l10n.m3TrackerBlockedCount(fwState.trackerStatus.blockedTrackerCount)}',
                  value: fwState.trackerStatus.trackerBlockingEnabled,
                  onChanged: fwVm.setTrackerBlockingEnabled,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    ZelomuroSpacing.lg,
                    0,
                    ZelomuroSpacing.lg,
                    ZelomuroSpacing.md,
                  ),
                  child: Text(
                    l10n.m3TrackerToggleSub,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          SectionHeader(
            title: l10n.m3AlertsTitle,
            count: fwState.alerts.length,
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          if (fwState.alerts.isEmpty)
            ZeloCard(
              padding: const EdgeInsets.all(ZelomuroSpacing.md),
              child: Text(
                l10n.m3AlertsEmpty,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final alert in fwState.alerts.take(3)) ...[
              HistoryEventTile(
                event: TimelineEvent(
                  id: 'dash-alert:${alert.id}',
                  timestamp: alert.timestamp,
                  origin: EventOrigin.observed,
                  kind: TimelineEventKind.trackerBlocked,
                  packageName: alert.packageName,
                  appLabel: alert.appLabel,
                  title: alert.domain,
                  summary: alert.matchedRule,
                  domain: alert.domain,
                  matchedRule: alert.matchedRule,
                  category: alert.category,
                  overridden: alert.overridden,
                ),
                onAllowDomain: fwVm.allowDomain,
                onReblockDomain: fwVm.removeDomainOverride,
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
            ],
          const SizedBox(height: ZelomuroSpacing.md),
          const _EnhancedMonitorDashboardCard(),
          const SizedBox(height: ZelomuroSpacing.md),
          CoverageNotice(
            icon: Icons.info_outline,
            title: l10n.firewallDisclosureTitle,
            text: l10n.firewallDisclosureBody,
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
        ],
      ),
    );
  }
}

class _ProtectionHeroCard extends StatelessWidget {
  const _ProtectionHeroCard({
    required this.status,
    required this.blockedRuleCount,
    required this.onStart,
    required this.onStop,
    super.key,
  });

  final FirewallStatus status;
  final int blockedRuleCount;
  final VoidCallback onStart;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final statusColors = context.statusColors;
    final textTheme = Theme.of(context).textTheme;

    final isActive = status.state == FirewallTunnelState.active;
    final isBusy =
        status.state == FirewallTunnelState.starting ||
        status.state == FirewallTunnelState.stopping;
    final isWarning =
        status.state == FirewallTunnelState.revoked ||
        status.state == FirewallTunnelState.error;

    final Color bg = isActive
        ? statusColors.protectedContainer
        : isWarning
        ? statusColors.warningContainer
        : scheme.surface;
    final Color fg = isActive
        ? statusColors.onProtectedContainer
        : isWarning
        ? statusColors.onWarningContainer
        : scheme.onSurface;
    final Color border = isActive
        ? statusColors.protected
        : isWarning
        ? statusColors.warning
        : scheme.outline;

    final (
      String title,
      String subtitle,
      IconData icon,
      StatusPillTone tone,
    ) = switch (status.state) {
      FirewallTunnelState.active => (
        l10n.fwStateActive,
        l10n.fwHeroActiveSubtitle,
        Icons.verified_user_outlined,
        StatusPillTone.protected,
      ),
      FirewallTunnelState.starting => (
        l10n.fwStateStarting,
        l10n.fwHeroStartingSubtitle,
        Icons.sync_outlined,
        StatusPillTone.primary,
      ),
      FirewallTunnelState.stopping => (
        l10n.fwStateStopping,
        l10n.fwHeroStoppingSubtitle,
        Icons.sync_outlined,
        StatusPillTone.neutral,
      ),
      FirewallTunnelState.revoked => (
        l10n.fwStateRevoked,
        l10n.fwHeroRevokedSubtitle,
        Icons.gpp_maybe_outlined,
        StatusPillTone.warning,
      ),
      FirewallTunnelState.error => (
        l10n.fwStateError,
        l10n.fwHeroErrorSubtitle,
        Icons.error_outline,
        StatusPillTone.warning,
      ),
      FirewallTunnelState.stopped => (
        l10n.fwStateStopped,
        l10n.fwHeroStoppedSubtitle,
        Icons.shield_outlined,
        StatusPillTone.neutral,
      ),
    };

    final networkLabel = switch (status.activeNetwork) {
      TransportKind.wifi => l10n.fwNetworkWifi,
      TransportKind.cellular => l10n.fwNetworkCellular,
      TransportKind.other => l10n.fwNetworkOther,
      TransportKind.none => l10n.fwNetworkNone,
    };

    return ZeloCard(
      variant: ZeloCardVariant.action,
      backgroundColor: bg,
      borderColor: border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isActive
                      ? statusColors.protected.withValues(alpha: 0.16)
                      : scheme.surfaceContainer,
                  borderRadius: ZelomuroRadii.row,
                ),
                child: Icon(icon, size: 24, color: fg),
              ),
              const SizedBox(width: ZelomuroSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusPill(
                      label: title,
                      icon: icon,
                      tone: tone,
                      compact: true,
                    ),
                    const SizedBox(height: ZelomuroSpacing.sm),
                    Text(
                      title,
                      style: textTheme.titleLarge?.copyWith(color: fg),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: isActive || isWarning
                            ? fg
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          Text(
            isActive
                ? l10n.dashboardFirewallBodyOn
                : l10n.dashboardFirewallBodyOff,
            style: textTheme.bodyMedium?.copyWith(
              color: isActive || isWarning ? fg : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          Wrap(
            spacing: ZelomuroSpacing.sm,
            runSpacing: ZelomuroSpacing.xs,
            children: [
              Text(
                l10n.fwNetworkLabel(networkLabel),
                style: textTheme.bodySmall?.copyWith(
                  color: isActive || isWarning ? fg : scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '· ${l10n.fwActiveRulesCount(blockedRuleCount)}',
                style: textTheme.bodySmall?.copyWith(
                  color: isActive || isWarning ? fg : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          if (isActive)
            OutlinedButton.icon(
              onPressed: isBusy ? null : onStop,
              icon: const Icon(Icons.stop_circle_outlined, size: 18),
              label: Text(l10n.fwStopAction),
            )
          else
            FilledButton.icon(
              onPressed: isBusy ? null : onStart,
              icon: const Icon(Icons.play_arrow_outlined, size: 18),
              label: Text(l10n.fwStartAction),
            ),
        ],
      ),
    );
  }
}

class _EnhancedMonitorDashboardCard extends ConsumerWidget {
  const _EnhancedMonitorDashboardCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final enhAsync = ref.watch(enhancedViewModelProvider);
    final textTheme = Theme.of(context).textTheme;

    return enhAsync.maybeWhen(
      orElse: () => const SizedBox.shrink(),
      data: (state) {
        final running = state.status.monitoringState == 'running';
        final report = state.overview;
        return ZeloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.enhancedMonitorCardTitle,
                      style: textTheme.titleMedium,
                    ),
                  ),
                  StatusPill(
                    label: running
                        ? l10n.enhancedMonitorRunning
                        : l10n.enhancedMonitorStopped,
                    icon: running
                        ? Icons.radar_outlined
                        : Icons.pause_circle_outline,
                    tone: running
                        ? StatusPillTone.protected
                        : StatusPillTone.neutral,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
              Wrap(
                spacing: ZelomuroSpacing.xs,
                children: [
                  for (final r in MonitorRange.values)
                    ChoiceChip(
                      label: Text(switch (r) {
                        MonitorRange.session =>
                          l10n.enhancedMonitorRangeSession,
                        MonitorRange.today => l10n.enhancedMonitorRangeToday,
                        MonitorRange.week => l10n.enhancedMonitorRangeWeek,
                        MonitorRange.month => l10n.enhancedMonitorRangeMonth,
                      }),
                      selected: state.range == r,
                      onSelected: (_) => ref
                          .read(enhancedViewModelProvider.notifier)
                          .setRange(r),
                    ),
                ],
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
              ActivityTrendChart(buckets: report.trends, height: 88),
              const SizedBox(height: ZelomuroSpacing.sm),
              Text(
                l10n.enhancedMonitorHeatmapTitle,
                style: textTheme.labelMedium,
              ),
              const SizedBox(height: ZelomuroSpacing.xs),
              AttentionHeatmap(cells: report.heatmap),
              const SizedBox(height: ZelomuroSpacing.sm),
              Text(
                report.attention.isEmpty
                    ? l10n.enhancedMonitorNoAnomalies
                    : '${l10n.enhancedMonitorAttentionTitle}: ${report.attention.length}',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
              Wrap(
                spacing: ZelomuroSpacing.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: state.status.enhancedSupported
                        ? () => ref
                              .read(enhancedViewModelProvider.notifier)
                              .toggleMonitoring()
                        : null,
                    icon: Icon(
                      running ? Icons.stop : Icons.play_arrow,
                      size: 18,
                    ),
                    label: Text(
                      running
                          ? l10n.monitorStopAction
                          : l10n.monitorStartAction,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PermissionsCenterView(),
                      ),
                    ),
                    icon: const Icon(Icons.security_outlined, size: 18),
                    label: Text(l10n.enhancedMonitorOpenPermissions),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
