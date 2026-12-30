import 'package:material_ui/material_ui.dart';

import 'dimens.dart';
import 'status_colors.dart';
import 'tokens.dart';
import 'typography.dart';

abstract final class ZelomuroTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: ZelomuroColors.lightPrimary,
      onPrimary: ZelomuroColors.lightOnPrimary,
      primaryContainer: ZelomuroColors.lightPrimaryContainer,
      onPrimaryContainer: ZelomuroColors.lightOnPrimaryContainer,
      secondary: ZelomuroColors.lightOnSurfaceVariant,
      onSecondary: ZelomuroColors.lightSurface,
      secondaryContainer: ZelomuroColors.lightSurfaceContainer,
      onSecondaryContainer: ZelomuroColors.lightOnSurfaceContainer,
      tertiary: ZelomuroColors.lightProtected,
      onTertiary: ZelomuroColors.lightOnProtected,
      tertiaryContainer: ZelomuroColors.lightProtectedContainer,
      onTertiaryContainer: ZelomuroColors.lightOnProtectedContainer,
      error: ZelomuroColors.lightDanger,
      onError: ZelomuroColors.lightOnDanger,
      errorContainer: ZelomuroColors.lightDangerContainer,
      onErrorContainer: ZelomuroColors.lightOnDangerContainer,
      surface: ZelomuroColors.lightSurface,
      onSurface: ZelomuroColors.lightOnSurface,
      surfaceContainerLowest: ZelomuroColors.lightSurface,
      surfaceContainerLow: ZelomuroColors.lightBackground,
      surfaceContainer: ZelomuroColors.lightSurfaceContainer,
      surfaceContainerHigh: ZelomuroColors.lightSurfaceVariant,
      surfaceContainerHighest: ZelomuroColors.lightSurfaceVariant,
      onSurfaceVariant: ZelomuroColors.lightOnSurfaceVariant,
      outline: ZelomuroColors.lightOutline,
      outlineVariant: ZelomuroColors.lightOutlineVariant,
    );
    return _build(
      colorScheme: scheme,
      scaffoldBackgroundColor: ZelomuroColors.lightBackground,
      statusColors: ZelomuroStatusColors.light,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: ZelomuroColors.darkPrimary,
      onPrimary: ZelomuroColors.darkOnPrimary,
      primaryContainer: ZelomuroColors.darkPrimaryContainer,
      onPrimaryContainer: ZelomuroColors.darkOnPrimaryContainer,
      secondary: ZelomuroColors.darkOnSurfaceVariant,
      onSecondary: ZelomuroColors.darkBackground,
      secondaryContainer: ZelomuroColors.darkSurfaceContainer,
      onSecondaryContainer: ZelomuroColors.darkOnSurfaceContainer,
      tertiary: ZelomuroColors.darkProtected,
      onTertiary: ZelomuroColors.darkOnProtected,
      tertiaryContainer: ZelomuroColors.darkProtectedContainer,
      onTertiaryContainer: ZelomuroColors.darkOnProtectedContainer,
      error: ZelomuroColors.darkDanger,
      onError: ZelomuroColors.darkOnDanger,
      errorContainer: ZelomuroColors.darkDangerContainer,
      onErrorContainer: ZelomuroColors.darkOnDangerContainer,
      surface: ZelomuroColors.darkSurface,
      onSurface: ZelomuroColors.darkOnSurface,
      surfaceContainerLowest: ZelomuroColors.darkBackground,
      surfaceContainerLow: ZelomuroColors.darkBackground,
      surfaceContainer: ZelomuroColors.darkSurfaceContainer,
      surfaceContainerHigh: ZelomuroColors.darkSurfaceVariant,
      surfaceContainerHighest: ZelomuroColors.darkSurfaceVariant,
      onSurfaceVariant: ZelomuroColors.darkOnSurfaceVariant,
      outline: ZelomuroColors.darkOutline,
      outlineVariant: ZelomuroColors.darkOutlineVariant,
    );
    return _build(
      colorScheme: scheme,
      scaffoldBackgroundColor: ZelomuroColors.darkBackground,
      statusColors: ZelomuroStatusColors.dark,
    );
  }

  static ThemeData _build({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required ZelomuroStatusColors statusColors,
  }) {
    final textTheme = ZelomuroTypography.textTheme(
      colorScheme.onSurface,
      colorScheme.onSurfaceVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      textTheme: textTheme,
      fontFamily: ZelomuroTypography.bodyFamily,
      extensions: [statusColors],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        shape: Border(bottom: BorderSide(color: colorScheme.outlineVariant)),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: ZelomuroRadii.card,
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: colorScheme.onPrimaryContainer);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final base = textTheme.labelSmall ?? const TextStyle(fontSize: 12);
          return base.copyWith(
            color: states.contains(WidgetState.selected)
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(
            horizontal: ZelomuroSpacing.lg,
            vertical: ZelomuroSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 44),
          side: BorderSide(color: colorScheme.outline),
          padding: const EdgeInsets.symmetric(
            horizontal: ZelomuroSpacing.lg,
            vertical: ZelomuroSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 40),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: ZelomuroSpacing.lg,
          vertical: ZelomuroSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: ZelomuroRadii.badge,
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: ZelomuroRadii.badge,
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: ZelomuroRadii.badge,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZelomuroRadii.xl),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(ZelomuroRadii.xl),
          ),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.surfaceContainerHigh,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: ZelomuroRadii.row,
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: colorScheme.outlineVariant),
        backgroundColor: colorScheme.surface,
        selectedColor: colorScheme.primaryContainer,
        labelStyle: textTheme.labelMedium,
      ),
    );
  }
}
