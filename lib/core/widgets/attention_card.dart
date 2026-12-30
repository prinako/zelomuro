import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';
import '../theme/typography.dart';
import 'status_pill.dart';
import 'zelo_card.dart';

/// Action card matching Stitch `card-action` for "Requires Attention" items.
class AttentionCard extends StatelessWidget {
  const AttentionCard({
    required this.icon,
    required this.appName,
    required this.packageName,
    required this.badgeLabel,
    required this.badgeIcon,
    required this.badgeTone,
    required this.description,
    required this.actionLabel,
    super.key,
    this.onAction,
  });

  final IconData icon;
  final String appName;
  final String packageName;
  final String badgeLabel;
  final IconData badgeIcon;
  final StatusPillTone badgeTone;
  final String description;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ZeloCard(
      variant: ZeloCardVariant.action,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: ZelomuroRadii.row,
                ),
                child: Icon(icon, size: 20, color: scheme.onSurface),
              ),
              const SizedBox(width: ZelomuroSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appName, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      packageName,
                      style: ZelomuroTypography.mono(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          StatusPill(
            label: badgeLabel,
            icon: badgeIcon,
            tone: badgeTone,
            compact: true,
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          Text(
            description,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
