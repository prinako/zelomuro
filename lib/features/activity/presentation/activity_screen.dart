import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_switch_tile.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../firewall/domain/entities/firewall_models.dart';
import '../../firewall/presentation/firewall_view_model.dart';

enum _FlowFilter { all, allowed, blocked, unknown }

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  _FlowFilter _filter = _FlowFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final fwAsync = ref.watch(firewallViewModelProvider);
    final fwVm = ref.read(firewallViewModelProvider.notifier);
    final fwState = fwAsync.asData?.value ?? const FirewallViewState();
    final loggingEnabled = fwState.status.loggingEnabled;

    final filtered = fwState.flows.where((flow) {
      return switch (_filter) {
        _FlowFilter.all => true,
        _FlowFilter.allowed => flow.action == FirewallPolicyAction.allow,
        _FlowFilter.blocked => flow.action == FirewallPolicyAction.block,
        _FlowFilter.unknown => flow.attribution != AttributionKind.app,
      };
    }).toList();

    return Scaffold(
      appBar: ZeloTopBar(title: l10n.activityTitle),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          Text(l10n.flowLogTitle, style: textTheme.titleMedium),
          const SizedBox(height: ZelomuroSpacing.sm),
          ZeloCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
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
                        onPressed: fwVm.refreshFlows,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(l10n.actionRefresh),
                      ),
                      TextButton.icon(
                        onPressed: fwState.flows.isEmpty
                            ? null
                            : fwVm.clearFlows,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(l10n.flowLogClear),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          CoverageNotice(
            icon: Icons.history_toggle_off_outlined,
            text: l10n.flowLogHistoryLimitNote,
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          Wrap(
            spacing: ZelomuroSpacing.sm,
            runSpacing: ZelomuroSpacing.sm,
            children: [
              for (final entry in [
                (_FlowFilter.all, l10n.flowLogFilterAll),
                (_FlowFilter.allowed, l10n.flowLogFilterAllowed),
                (_FlowFilter.blocked, l10n.flowLogFilterBlocked),
                (_FlowFilter.unknown, l10n.flowLogFilterUnknown),
              ])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _filter == entry.$1,
                  onSelected: (_) => setState(() => _filter = entry.$1),
                ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          if (!loggingEnabled && fwState.flows.isEmpty)
            EmptyState(
              icon: Icons.visibility_off_outlined,
              title: l10n.flowLogDisabledState,
              subtitle: l10n.flowLogDisabledSub,
            )
          else if (filtered.isEmpty)
            EmptyState(
              icon: Icons.timeline_outlined,
              title: l10n.flowLogEmptyState,
              subtitle: l10n.flowLogEmptySub,
            )
          else
            for (final flow in filtered) ...[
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
            '$reasonText · ${formatByteCount(flow.bytesOut)} ↑',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
