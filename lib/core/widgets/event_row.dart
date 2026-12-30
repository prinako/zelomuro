import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';
import '../theme/typography.dart';
import 'status_pill.dart';
import 'zelo_card.dart';

/// Compact privacy event row separating observed, inferred, and OS-limit items.
class EventRow extends StatelessWidget {
  const EventRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.badgeIcon,
    required this.badgeTone,
    super.key,
    this.monospaceTitle = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final IconData badgeIcon;
  final StatusPillTone badgeTone;
  final bool monospaceTitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ZeloCard(
      variant: onTap != null
          ? ZeloCardVariant.interactive
          : ZeloCardVariant.elevated,
      padding: const EdgeInsets.all(ZelomuroSpacing.md),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: ZelomuroRadii.badge,
            ),
            child: Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: ZelomuroSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: monospaceTitle
                      ? ZelomuroTypography.mono(
                          color: scheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        )
                      : textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurface,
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
                const SizedBox(height: ZelomuroSpacing.sm),
                StatusPill(
                  label: badgeLabel,
                  icon: badgeIcon,
                  tone: badgeTone,
                  compact: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
