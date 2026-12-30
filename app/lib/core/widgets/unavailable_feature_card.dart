import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/dimens.dart';
import 'status_pill.dart';
import 'zelo_card.dart';

/// Card explicitly communicating a feature that is not implemented yet.
/// Never uses emerald/protected styling.
class UnavailableFeatureCard extends StatelessWidget {
  const UnavailableFeatureCard({
    required this.title,
    required this.body,
    super.key,
    this.subtitle,
    this.icon = Icons.shield_outlined,
    this.pillLabel,
    this.disabledActionLabel,
    this.footnote,
  });

  final String title;
  final String? subtitle;
  final String body;
  final IconData icon;
  final String? pillLabel;
  final String? disabledActionLabel;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ZeloCard(
      variant: ZeloCardVariant.action,
      backgroundColor: scheme.surface,
      borderColor: scheme.outline,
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
                  color: scheme.surfaceContainer,
                  borderRadius: ZelomuroRadii.row,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Icon(icon, size: 24, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(width: ZelomuroSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusPill(
                      label: pillLabel ?? l10n.unavailableTag,
                      icon: Icons.schedule_outlined,
                      tone: StatusPillTone.neutral,
                      compact: true,
                    ),
                    const SizedBox(height: ZelomuroSpacing.sm),
                    Text(title, style: textTheme.titleLarge),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          Text(
            body,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (disabledActionLabel != null) ...[
            const SizedBox(height: ZelomuroSpacing.lg),
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.lock_outline, size: 18),
              label: Text(disabledActionLabel!),
            ),
          ],
          if (footnote != null) ...[
            const SizedBox(height: ZelomuroSpacing.sm),
            Text(
              footnote!,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
