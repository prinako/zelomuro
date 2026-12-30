import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';

/// Tabular numeric count badge from Stitch `badge-numeric`.
class CountBadge extends StatelessWidget {
  const CountBadge({
    required this.count,
    super.key,
    this.backgroundColor,
    this.foregroundColor,
  });

  final int count;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = backgroundColor ?? scheme.primaryContainer;
    final fg = foregroundColor ?? scheme.onPrimaryContainer;

    return Container(
      constraints: const BoxConstraints(minWidth: 24, minHeight: 22),
      padding: const EdgeInsets.symmetric(
        horizontal: ZelomuroSpacing.sm,
        vertical: 2,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: ZelomuroRadii.pill),
      child: Text(
        '$count',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
