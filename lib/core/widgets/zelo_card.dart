import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';

enum ZeloCardVariant {
  /// Standard tonal surface card with hairline `outlineVariant` border.
  elevated,

  /// Action card with slightly stronger `outline` border.
  action,

  /// Interactive tappable card with ink ripple.
  interactive,
}

/// Reusable Material 3 flat card matching Stitch DESIGN.md (elevation 0 + 1px border).
class ZeloCard extends StatelessWidget {
  const ZeloCard({
    required this.child,
    super.key,
    this.variant = ZeloCardVariant.elevated,
    this.padding = const EdgeInsets.all(ZelomuroSpacing.lg),
    this.onTap,
    this.backgroundColor,
    this.borderColor,
  });

  final Widget child;
  final ZeloCardVariant variant;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolvedBorder =
        borderColor ??
        switch (variant) {
          ZeloCardVariant.action => scheme.outline,
          ZeloCardVariant.elevated ||
          ZeloCardVariant.interactive => scheme.outlineVariant,
        };
    final resolvedBg = backgroundColor ?? scheme.surface;

    final shape = RoundedRectangleBorder(
      borderRadius: ZelomuroRadii.card,
      side: BorderSide(color: resolvedBorder),
    );

    if (onTap != null) {
      return Material(
        color: resolvedBg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
    }

    return Material(
      color: resolvedBg,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}
