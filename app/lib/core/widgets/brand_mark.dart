import 'package:material_ui/material_ui.dart';

/// Minimalist shield-and-wall emblem for Zelomuro.
/// Mirrors the Android adaptive launcher icon vector.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      image: true,
      label: 'Zelomuro',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _BrandMarkPainter(
            fill: const Color(0xFF151E30),
            stroke: scheme.brightness == Brightness.dark
                ? const Color(0xFF3B82F6)
                : scheme.primary,
            wallColor: const Color(0xFFF8FAFC),
            capstoneColor: const Color(0xFF10B981),
          ),
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  _BrandMarkPainter({
    required this.fill,
    required this.stroke,
    required this.wallColor,
    required this.capstoneColor,
  });

  final Color fill;
  final Color stroke;
  final Color wallColor;
  final Color capstoneColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 108.0;
    final sy = size.height / 108.0;

    Offset p(double x, double y) => Offset(x * sx, y * sy);

    final shield = Path()
      ..moveTo(54 * sx, 14 * sy)
      ..lineTo(88 * sx, 28 * sy)
      ..lineTo(88 * sx, 54 * sy)
      ..cubicTo(88 * sx, 76 * sy, 73 * sx, 92 * sy, 54 * sx, 98 * sy)
      ..cubicTo(35 * sx, 92 * sy, 20 * sx, 76 * sy, 20 * sx, 54 * sy)
      ..lineTo(20 * sx, 28 * sy)
      ..close();

    canvas.drawPath(
      shield,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      shield,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5 * sx
        ..strokeJoin = StrokeJoin.round,
    );

    final wallPaint = Paint()
      ..color = wallColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2 * sx
      ..strokeCap = StrokeCap.round;

    // Horizontal courses
    canvas.drawLine(p(35, 44), p(73, 44), wallPaint);
    canvas.drawLine(p(35, 56), p(73, 56), wallPaint);
    canvas.drawLine(p(35, 68), p(73, 68), wallPaint);
    // Staggered brick joints
    canvas.drawLine(p(54, 44), p(54, 56), wallPaint);
    canvas.drawLine(p(44, 56), p(44, 68), wallPaint);
    canvas.drawLine(p(64, 56), p(64, 68), wallPaint);
    canvas.drawLine(p(54, 68), p(54, 80), wallPaint);

    // Capstone accent bar (brand motif, not a status indicator)
    canvas.drawLine(
      p(44, 33),
      p(64, 33),
      Paint()
        ..color = capstoneColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.4 * sx
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return fill != oldDelegate.fill ||
        stroke != oldDelegate.stroke ||
        wallColor != oldDelegate.wallColor ||
        capstoneColor != oldDelegate.capstoneColor;
  }
}
