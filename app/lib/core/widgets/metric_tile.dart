import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';
import 'status_pill.dart';
import 'zelo_card.dart';

/// Compact KPI card matching Stitch `card-elevated` metric tiles.
class MetricTile extends StatelessWidget {
  const MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    super.key,
    this.subtitle,
    this.badgeText,
    this.badgeTone = StatusPillTone.neutral,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? subtitle;
  final String? badgeText;
  final StatusPillTone badgeTone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ZeloCard(
      variant: onTap != null
          ? ZeloCardVariant.interactive
          : ZeloCardVariant.elevated,
      onTap: onTap,
      padding: const EdgeInsets.all(ZelomuroSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: ZelomuroSpacing.xs),
              Icon(icon, size: 18, color: scheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          Text(
            value,
            style: textTheme.displayMedium?.copyWith(
              color: scheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: ZelomuroSpacing.xs),
            Text(
              subtitle!,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (badgeText != null) ...[
            const SizedBox(height: ZelomuroSpacing.sm),
            StatusPill(
              label: badgeText!,
              icon: badgeTone == StatusPillTone.simulated
                  ? Icons.science_outlined
                  : Icons.verified_outlined,
              tone: badgeTone,
              compact: true,
            ),
          ],
        ],
      ),
    );
  }
}
