import 'package:material_ui/material_ui.dart';

/// Spacing, radius, and motion tokens from Stitch DESIGN.md.
abstract final class ZelomuroSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double sectionGap = 20;
  static const double pageMargin = 16;
}

abstract final class ZelomuroRadii {
  static const double sm = 6;
  static const double base = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 9999;

  static final BorderRadius card = BorderRadius.circular(lg);
  static final BorderRadius row = BorderRadius.circular(md);
  static final BorderRadius badge = BorderRadius.circular(base);
  static final BorderRadius pill = BorderRadius.circular(full);
}

abstract final class ZelomuroMotion {
  static const Duration stateChange = Duration(milliseconds: 150);
  static const Duration surfaceEnter = Duration(milliseconds: 240);
  static const Duration surfaceExit = Duration(milliseconds: 160);

  static const Curve stateCurve = Curves.easeOut;
  static const Curve enterCurve = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve exitCurve = Cubic(0.3, 0.0, 1.0, 1.0);
}
