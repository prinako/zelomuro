import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Semantic status colors adapted automatically between light and dark themes.
@immutable
class ZelomuroStatusColors extends ThemeExtension<ZelomuroStatusColors> {
  const ZelomuroStatusColors({
    required this.protected,
    required this.onProtected,
    required this.protectedContainer,
    required this.onProtectedContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.danger,
    required this.onDanger,
    required this.dangerContainer,
    required this.onDangerContainer,
  });

  final Color protected;
  final Color onProtected;
  final Color protectedContainer;
  final Color onProtectedContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color danger;
  final Color onDanger;
  final Color dangerContainer;
  final Color onDangerContainer;

  static const ZelomuroStatusColors light = ZelomuroStatusColors(
    protected: ZelomuroColors.lightProtected,
    onProtected: ZelomuroColors.lightOnProtected,
    protectedContainer: ZelomuroColors.lightProtectedContainer,
    onProtectedContainer: ZelomuroColors.lightOnProtectedContainer,
    warning: ZelomuroColors.lightWarning,
    onWarning: ZelomuroColors.lightOnWarning,
    warningContainer: ZelomuroColors.lightWarningContainer,
    onWarningContainer: ZelomuroColors.lightOnWarningContainer,
    danger: ZelomuroColors.lightDanger,
    onDanger: ZelomuroColors.lightOnDanger,
    dangerContainer: ZelomuroColors.lightDangerContainer,
    onDangerContainer: ZelomuroColors.lightOnDangerContainer,
  );

  static const ZelomuroStatusColors dark = ZelomuroStatusColors(
    protected: ZelomuroColors.darkProtected,
    onProtected: ZelomuroColors.darkOnProtected,
    protectedContainer: ZelomuroColors.darkProtectedContainer,
    onProtectedContainer: ZelomuroColors.darkOnProtectedContainer,
    warning: ZelomuroColors.darkWarning,
    onWarning: ZelomuroColors.darkOnWarning,
    warningContainer: ZelomuroColors.darkWarningContainer,
    onWarningContainer: ZelomuroColors.darkOnWarningContainer,
    danger: ZelomuroColors.darkDanger,
    onDanger: ZelomuroColors.darkOnDanger,
    dangerContainer: ZelomuroColors.darkDangerContainer,
    onDangerContainer: ZelomuroColors.darkOnDangerContainer,
  );

  @override
  ZelomuroStatusColors copyWith({
    Color? protected,
    Color? onProtected,
    Color? protectedContainer,
    Color? onProtectedContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? danger,
    Color? onDanger,
    Color? dangerContainer,
    Color? onDangerContainer,
  }) {
    return ZelomuroStatusColors(
      protected: protected ?? this.protected,
      onProtected: onProtected ?? this.onProtected,
      protectedContainer: protectedContainer ?? this.protectedContainer,
      onProtectedContainer: onProtectedContainer ?? this.onProtectedContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      onDangerContainer: onDangerContainer ?? this.onDangerContainer,
    );
  }

  @override
  ZelomuroStatusColors lerp(
    covariant ThemeExtension<ZelomuroStatusColors>? other,
    double t,
  ) {
    if (other is! ZelomuroStatusColors) {
      return this;
    }
    return ZelomuroStatusColors(
      protected: Color.lerp(protected, other.protected, t)!,
      onProtected: Color.lerp(onProtected, other.onProtected, t)!,
      protectedContainer: Color.lerp(
        protectedContainer,
        other.protectedContainer,
        t,
      )!,
      onProtectedContainer: Color.lerp(
        onProtectedContainer,
        other.onProtectedContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      dangerContainer: Color.lerp(dangerContainer, other.dangerContainer, t)!,
      onDangerContainer: Color.lerp(
        onDangerContainer,
        other.onDangerContainer,
        t,
      )!,
    );
  }
}

extension ZelomuroStatusColorsContext on BuildContext {
  ZelomuroStatusColors get statusColors =>
      Theme.of(this).extension<ZelomuroStatusColors>() ??
      ZelomuroStatusColors.dark;
}
