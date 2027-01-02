import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_switch_tile.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../firewall/domain/entities/firewall_models.dart';
import '../../firewall/presentation/firewall_view_model.dart';
import '../../history/presentation/history_view_model.dart';
import '../../history/presentation/widgets/history_event_tile.dart';
import '../../monitor/presentation/enhanced_view_model.dart';
import '../../monitor/presentation/permissions_center_screen.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final fwAsync = ref.watch(firewallViewModelProvider);
    final fwVm = ref.read(firewallViewModelProvider.notifier);
    final histState = ref.watch(historyViewModelProvider);
    final histVm = ref.read(historyViewModelProvider.notifier);

    final fwState = fwAsync.asData?.value ?? const FirewallViewState();
    final loggingEnabled = fwState.status.loggingEnabled;

    final timeline = combineTimelineEvents(
      inventoryEvents: histState.inventoryEvents,
      alerts: fwState.alerts,
      gaps: fwState.gaps,
      query: histState.searchQuery,
      filter: histState.filter,
    );

    final query = histState.searchQuery.trim().toLowerCase();
    final matchingFlows = query.isEmpty
        ? fwState.flows
        : fwState.flows.where((f) {
            final hay = [
              f.destinationIp,
              f.domain ?? '',
              f.appLabel ?? '',
              f.packageName ?? '',
            ].join(' ').toLowerCase();
            return hay.contains(query);
          }).toList();

    return Scaffold(
      appBar: ZeloTopBar(title: l10n.activityTitle),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          ZeloCard(
            padding: const EdgeInsets.all(ZelomuroSpacing.sm),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.security_outlined),
              title: Text(l10n.permissionsCenterTitle),
              subtitle: Text(
                l10n.permAppsAllowedCount(
                  ref
                          .watch(enhancedViewModelProvider)
                          .asData
                          ?.value
                          .ownedChanges
                          .length ??
                      0,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PermissionsCenterView(),
                ),
              ),
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          ZeloCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ZeloSwitchTile(
                  key: const Key('history_pause_toggle'),
                  title: l10n.settingsHistoryPause,
                  subtitle: l10n.m3PauseHistorySub,
                  value: histState.isPaused,
                  onChanged: histVm.setPaused,
                ),
                const Divider(),
                ZeloSwitchTile(
                  key: const Key('flow_log_toggle'),
                  title: l10n.flowLogEnable,
                  subtitle: l10n.flowLogEnableSub,
                  value: loggingEnabled,
                  onChanged: fwVm.setFlowLoggingEnabled,
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(ZelomuroSpacing.sm),
                  child: Wrap(
                    spacing: ZelomuroSpacing.sm,
                    runSpacing: ZelomuroSpacing.xs,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          histVm.pruneNow();
                          fwVm.refreshFlows();
                        },
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(l10n.actionRefresh),
                      ),
                      TextButton.icon(
                        onPressed: timeline.isEmpty && fwState.flows.isEmpty
                            ? null
                            : () async {
                                histVm.clearHistory();
                                await fwVm.clearAlerts();
                                await fwVm.clearFlows();
                              },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(l10n.m3ClearHistory),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          CoverageNotice(
            icon: Icons.enhanced_encryption_outlined,
            text: l10n.m4EncryptedPersistenceNote,
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          TextField(
            key: const Key('activity_search_field'),
            controller: _searchController,
            onChanged: histVm.setSearchQuery,
            decoration: InputDecoration(
              hintText: l10n.m3TimelineSearchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: histState.searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: l10n.actionClearSearch,
                      onPressed: () {
                        _searchController.clear();
                        histVm.setSearchQuery('');
                      },
                      icon: const Icon(Icons.close),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          Wrap(
            spacing: ZelomuroSpacing.sm,
            runSpacing: ZelomuroSpacing.sm,
            children: [
              for (final entry in [
                (TimelineFilter.all, l10n.activityFilterAll),
                (TimelineFilter.observed, l10n.activityFilterObserved),
                (TimelineFilter.inferred, l10n.activityFilterInferred),
                (TimelineFilter.alerts, l10n.m3FilterAlerts),
                (TimelineFilter.gaps, l10n.activityFilterGaps),
              ])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: histState.filter == entry.$1,
                  onSelected: (_) => histVm.setFilter(entry.$1),
                ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          SectionHeader(title: l10n.m3TimelineTitle, count: timeline.length),
          const SizedBox(height: ZelomuroSpacing.sm),
          if (timeline.isEmpty)
            EmptyState(
              icon: Icons.timeline_outlined,
              title: l10n.m3HistoryEmpty,
              subtitle: l10n.m3HistoryEmptySub,
            )
          else
            for (final event in timeline) ...[
              HistoryEventTile(
                event: event,
                onAllowDomain: fwVm.allowDomain,
                onReblockDomain: fwVm.removeDomainOverride,
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
            ],
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          Text(l10n.flowLogTitle, style: textTheme.titleMedium),
          const SizedBox(height: ZelomuroSpacing.sm),
          if (!loggingEnabled && matchingFlows.isEmpty)
            EmptyState(
              icon: Icons.visibility_off_outlined,
              title: l10n.flowLogDisabledState,
              subtitle: l10n.flowLogDisabledSub,
            )
          else if (matchingFlows.isEmpty)
            EmptyState(
              icon: Icons.swap_vert_outlined,
              title: l10n.flowLogEmptyState,
              subtitle: l10n.flowLogEmptySub,
            )
          else
            for (final flow in matchingFlows) ...[
              _FlowCard(flow: flow),
              const SizedBox(height: ZelomuroSpacing.sm),
            ],
          const SizedBox(height: ZelomuroSpacing.lg),
        ],
      ),
    );
  }
}

class _FlowCard extends StatelessWidget {
  const _FlowCard({required this.flow});

  final TrafficFlow flow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timeStr = DateFormat.Hms().format(flow.timestamp);

    final (
      String ownerLabel,
      StatusPillTone ownerTone,
      IconData ownerIcon,
    ) = switch (flow.attribution) {
      AttributionKind.app => (
        flow.appLabel ?? flow.packageName ?? l10n.flowAttributionUnknown,
        StatusPillTone.primary,
        Icons.apps_outlined,
      ),
      AttributionKind.sharedUid => (
        l10n.flowAttributionShared(flow.sharedPackages.length),
        StatusPillTone.warning,
        Icons.group_work_outlined,
      ),
      AttributionKind.unsupportedApi => (
        l10n.flowAttributionUnsupported,
        StatusPillTone.neutral,
        Icons.lock_outline,
      ),
      AttributionKind.unknown => (
        l10n.flowAttributionUnknown,
        StatusPillTone.neutral,
        Icons.help_outline,
      ),
    };

    final reasonText = switch (flow.reason) {
      'user_rule_block' => l10n.flowReasonUserBlock,
      'shared_uid_rule_block' => l10n.flowReasonSharedBlock,
      'tracker_rule_block' => l10n.m3TrackerCardTitle,
      'default_allow' => l10n.flowReasonDefaultAllow,
      'unknown_uid_allowed' => l10n.flowReasonUnknownAllow,
      'shared_uid_allowed' => l10n.flowReasonSharedAllow,
      'api_attribution_limit' => l10n.flowReasonApiLimit,
      'rule_invalidated_reinstall' => l10n.flowReasonReinstallReset,
      _ => flow.reason,
    };

    final isBlocked = flow.action == FirewallPolicyAction.block;

    return ZeloCard(
      padding: const EdgeInsets.all(ZelomuroSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${flow.destinationIp}:${flow.destinationPort}',
                  style: ZelomuroTypography.mono(
                    color: scheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '$timeStr · ${flow.protocol}',
                style: ZelomuroTypography.mono(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.xs),
          Text(
            flow.domain ?? l10n.flowDomainUnavailable,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          Wrap(
            spacing: ZelomuroSpacing.xs,
            runSpacing: ZelomuroSpacing.xs,
            children: [
              StatusPill(
                label: isBlocked ? l10n.fwRuleBlocked : l10n.fwRuleAllowed,
                icon: isBlocked
                    ? Icons.block_outlined
                    : Icons.check_circle_outline,
                tone: isBlocked
                    ? StatusPillTone.danger
                    : StatusPillTone.neutral,
                compact: true,
              ),
              StatusPill(
                label: ownerLabel,
                icon: ownerIcon,
                tone: ownerTone,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.xs),
          Text(
            '$reasonText · ${isBlocked ? l10n.trafficFlowBlockedBytes(formatByteCount(flow.bytesOut)) : l10n.trafficFlowForwardedBytes(formatByteCount(flow.bytesOut))}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
