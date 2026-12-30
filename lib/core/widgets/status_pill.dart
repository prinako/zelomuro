import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';
import '../theme/status_colors.dart';

enum StatusPillTone { neutral, primary, protected, warning, danger, simulated }

/// Semantic pill that always pairs color with an icon and text label.
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    required this.icon,
    super.key,
    this.tone = StatusPillTone.neutral,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final StatusPillTone tone;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = context.statusColors;

    final (Color bg, Color fg, Color? border) = switch (tone) {
      StatusPillTone.neutral => (
        scheme.surfaceContainer,
        scheme.onSurfaceVariant,
        scheme.outlineVariant,
      ),
      StatusPillTone.primary => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        null,
      ),
      StatusPillTone.protected => (
        status.protectedContainer,
        status.onProtectedContainer,
        null,
      ),
      StatusPillTone.warning => (
        status.warningContainer,
        status.onWarningContainer,
        null,
      ),
      StatusPillTone.danger => (
        status.dangerContainer,
        status.onDangerContainer,
        null,
      ),
      StatusPillTone.simulated => (
        scheme.surfaceContainer,
        scheme.onSurfaceVariant,
        scheme.outline,
      ),
    };

    return Semantics(
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? ZelomuroSpacing.sm : 10,
          vertical: compact ? 3 : ZelomuroSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: ZelomuroRadii.pill,
          border: border != null ? Border.all(color: border) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 13 : 14, color: fg),
            const SizedBox(width: ZelomuroSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: fg, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
