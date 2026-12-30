import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/event_row.dart';
import '../../../core/widgets/simulated_banner.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../../simulation/synthetic_activity.dart';

enum _ActivityFilter { all, observed, inferred, gaps }

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final events = kSimulatedActivityEvents.value.where((event) {
      return switch (_filter) {
        _ActivityFilter.all => true,
        _ActivityFilter.observed =>
          event.kind == SimulatedEventKind.observedBlocked ||
              event.kind == SimulatedEventKind.observedAllowed ||
              event.kind == SimulatedEventKind.observedPermChange,
        _ActivityFilter.inferred =>
          event.kind == SimulatedEventKind.inferredRisk,
        _ActivityFilter.gaps =>
          event.kind == SimulatedEventKind.monitoringGap ||
              event.kind == SimulatedEventKind.osLimit,
      };
    }).toList();

    return Scaffold(
      appBar: ZeloTopBar(title: l10n.activityTitle),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          const SimulatedBanner(key: Key('activity_simulated_banner')),
          const SizedBox(height: ZelomuroSpacing.md),
          CoverageNotice(
            icon: Icons.history_toggle_off_outlined,
            text: l10n.activityUnavailableNote,
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          Wrap(
            spacing: ZelomuroSpacing.sm,
            runSpacing: ZelomuroSpacing.sm,
            children: [
              for (final entry in [
                (_ActivityFilter.all, l10n.activityFilterAll),
                (_ActivityFilter.observed, l10n.activityFilterObserved),
                (_ActivityFilter.inferred, l10n.activityFilterInferred),
                (_ActivityFilter.gaps, l10n.activityFilterGaps),
              ])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _filter == entry.$1,
                  onSelected: (_) => setState(() => _filter = entry.$1),
                ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
          for (final event in events) ...[
            _buildEventRow(l10n, event),
            const SizedBox(height: ZelomuroSpacing.sm),
          ],
          const SizedBox(height: ZelomuroSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildEventRow(AppLocalizations l10n, SimulatedActivityEvent event) {
    final (
      IconData icon,
      String title,
      String sub,
      String badge,
      IconData badgeIcon,
      StatusPillTone tone,
    ) = switch (event.id) {
      'tracker' => (
        Icons.gpp_bad_outlined,
        l10n.simEventTrackerTitle,
        l10n.simEventTrackerSub,
        '${l10n.statusObserved} · ${l10n.statusBlocked}',
        Icons.block_outlined,
        StatusPillTone.danger,
      ),
      'spike' => (
        Icons.upload_outlined,
        l10n.simEventSpikeTitle,
        l10n.simEventSpikeSub,
        l10n.statusInferredRisk,
        Icons.analytics_outlined,
        StatusPillTone.warning,
      ),
      'gap' => (
        Icons.pause_circle_outline,
        l10n.simEventGapTitle,
        l10n.simEventGapSub,
        l10n.statusGap,
        Icons.pause_circle_outline,
        StatusPillTone.neutral,
      ),
      'system' => (
        Icons.info_outline,
        l10n.simEventSystemTitle,
        l10n.simEventSystemSub,
        l10n.statusOsLimit,
        Icons.lock_outline,
        StatusPillTone.neutral,
      ),
      'perm' => (
        Icons.location_on_outlined,
        l10n.simEventPermTitle,
        l10n.simEventPermSub,
        l10n.statusObserved,
        Icons.visibility_outlined,
        StatusPillTone.primary,
      ),
      _ => (
        Icons.check_circle_outline,
        l10n.simEventAllowedTitle,
        l10n.simEventAllowedSub,
        l10n.statusObserved,
        Icons.visibility_outlined,
        StatusPillTone.primary,
      ),
    };

    return EventRow(
      icon: icon,
      title: title,
      subtitle: sub,
      badgeLabel: badge,
      badgeIcon: badgeIcon,
      badgeTone: tone,
      monospaceTitle: event.monospaceTitle,
    );
  }
}
