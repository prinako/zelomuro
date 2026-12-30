import 'package:material_ui/material_ui.dart';

/// Bundled local typography matching Stitch DESIGN.md.
/// Uses Metrophobic (display/headline), Geist (UI/body/label), and Geist Mono.
abstract final class ZelomuroTypography {
  static const String displayFamily = 'Metrophobic';
  static const String bodyFamily = 'Geist';
  static const String monoFamily = 'GeistMono';

  static TextStyle mono({
    Color? color,
    double fontSize = 12,
    double height = 16 / 12,
    FontWeight fontWeight = FontWeight.w400,
    bool tabular = true,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontSize: fontSize,
      height: height,
      fontWeight: fontWeight,
      letterSpacing: 0,
      color: color,
      fontVariations: [FontVariation.weight(fontWeight.value.toDouble())],
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextTheme textTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: displayFamily,
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.25,
        color: onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displayMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.25,
        color: onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: onSurface,
        fontVariations: const [FontVariation.weight(600)],
      ),
      titleMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: onSurface,
        fontVariations: const [FontVariation.weight(600)],
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: onSurface,
        fontVariations: const [FontVariation.weight(400)],
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: onSurface,
        fontVariations: const [FontVariation.weight(400)],
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.1,
        color: onSurfaceVariant,
        fontVariations: const [FontVariation.weight(400)],
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: onSurface,
        fontVariations: const [FontVariation.weight(500)],
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: onSurface,
        fontVariations: const [FontVariation.weight(500)],
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.3,
        color: onSurfaceVariant,
        fontVariations: const [FontVariation.weight(500)],
      ),
    );
  }
}
