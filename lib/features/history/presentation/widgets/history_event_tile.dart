import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/zelo_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/timeline_event.dart';

/// Displays an explainable timeline event (observed, inferred, alert, or gap)
/// with clear origin labeling and reversible undo action on tracker alerts.
class HistoryEventTile extends StatelessWidget {
  const HistoryEventTile({
    required this.event,
    super.key,
    this.onAllowDomain,
    this.onReblockDomain,
  });

  final TimelineEvent event;
  final ValueChanged<String>? onAllowDomain;
  final ValueChanged<String>? onReblockDomain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timeStr = DateFormat.Hms().format(event.timestamp);

    final (
      IconData icon,
      String title,
      String subtitle,
      String badge,
      StatusPillTone tone,
      IconData badgeIcon,
    ) = switch (event.kind) {
      TimelineEventKind.trackerBlocked => (
        Icons.gpp_bad_outlined,
        event.domain ?? event.title,
        event.overridden
            ? l10n.m3AlertOverriddenNote(event.matchedRule ?? '')
            : l10n.m3AlertBlockedExplanation(event.matchedRule ?? ''),
        event.overridden
            ? l10n.fwRuleAllowed
            : '${l10n.statusObserved} · ${l10n.statusBlocked}',
        event.overridden ? StatusPillTone.primary : StatusPillTone.danger,
        event.overridden ? Icons.check_circle_outline : Icons.block_outlined,
      ),
      TimelineEventKind.monitoringGap => (
        Icons.pause_circle_outline,
        event.gapReason == 'vpn_revoked'
            ? l10n.m3GapRevoked
            : l10n.m3GapStopped,
        event.gapEndedAt != null
            ? '$timeStr → ${DateFormat.Hms().format(event.gapEndedAt!)}'
            : '$timeStr · ${l10n.m3GapOngoing}',
        l10n.statusGap,
        StatusPillTone.neutral,
        Icons.pause_circle_outline,
      ),
      TimelineEventKind.appInstalled => (
        Icons.download_done_outlined,
        '${l10n.m3EventInstalled}: ${event.title}',
        event.summary,
        l10n.statusObserved,
        StatusPillTone.primary,
        Icons.visibility_outlined,
      ),
      TimelineEventKind.appUpdated => (
        Icons.system_update_outlined,
        '${l10n.m3EventUpdated}: ${event.title}',
        event.summary,
        l10n.statusObserved,
        StatusPillTone.primary,
        Icons.visibility_outlined,
      ),
      TimelineEventKind.appRemoved => (
        Icons.delete_outline,
        '${l10n.m3EventRemoved}: ${event.title}',
        event.summary,
        l10n.statusObserved,
        StatusPillTone.neutral,
        Icons.visibility_outlined,
      ),
      TimelineEventKind.permissionChanged => (
        Icons.key_outlined,
        '${l10n.m3EventPermissionChanged}: ${event.title}',
        event.summary,
        l10n.statusInferredRisk,
        StatusPillTone.warning,
        Icons.analytics_outlined,
      ),
    };

    final isTracker = event.kind == TimelineEventKind.trackerBlocked;

    return ZeloCard(
      padding: const EdgeInsets.all(ZelomuroSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: scheme.onSurfaceVariant),
              const SizedBox(width: ZelomuroSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: isTracker
                          ? ZelomuroTypography.mono(
                              color: scheme.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            )
                          : textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ZelomuroSpacing.xs),
              Text(
                timeStr,
                style: ZelomuroTypography.mono(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          if (isTracker) ...[
            const SizedBox(height: ZelomuroSpacing.xs),
            Text(
              l10n.m3AlertUncertaintyNote,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: ZelomuroSpacing.sm),
          Wrap(
            spacing: ZelomuroSpacing.sm,
            runSpacing: ZelomuroSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(
                label: badge,
                icon: badgeIcon,
                tone: tone,
                compact: true,
              ),
              if (event.appLabel != null && isTracker)
                StatusPill(
                  label: event.appLabel!,
                  icon: Icons.apps_outlined,
                  tone: StatusPillTone.neutral,
                  compact: true,
                ),
              if (isTracker && event.domain != null)
                event.overridden
                    ? TextButton(
                        onPressed: onReblockDomain != null
                            ? () => onReblockDomain!(event.domain!)
                            : null,
                        child: Text(l10n.m3ReblockDomain),
                      )
                    : OutlinedButton(
                        onPressed: onAllowDomain != null
                            ? () => onAllowDomain!(event.domain!)
                            : null,
                        child: Text(l10n.m3AllowDomain),
                      ),
            ],
          ),
        ],
      ),
    );
  }
}
