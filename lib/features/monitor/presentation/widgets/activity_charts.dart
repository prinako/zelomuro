import 'package:material_ui/material_ui.dart';
import 'package:zelomuro/features/monitor/domain/enhanced_models.dart';

/// Material 3 interactive trend bar/line chart showing total and background accesses.
/// Buckets with no coverage are rendered subtly dashed/empty so gaps stay honest.
class ActivityTrendChart extends StatelessWidget {
  const ActivityTrendChart({
    super.key,
    required this.buckets,
    this.height = 120,
  });

  final List<TrendBucket> buckets;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _TrendPainter(
          buckets: buckets,
          primary: scheme.primary,
          bgSeries: scheme.tertiary,
          trackColor: scheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.buckets,
    required this.primary,
    required this.bgSeries,
    required this.trackColor,
  });

  final List<TrendBucket> buckets;
  final Color primary;
  final Color bgSeries;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) {
      final paint = Paint()
        ..color = trackColor
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(0, size.height - 8),
        Offset(size.width, size.height - 8),
        paint,
      );
      return;
    }
    final maxVal = buckets
        .map((b) => b.total)
        .fold<int>(1, (a, b) => a > b ? a : b);
    const gap = 3.0;
    final barWidth =
        ((size.width - gap * (buckets.length - 1)) / buckets.length).clamp(
          2.0,
          24.0,
        );
    final bgPaint = Paint()..color = bgSeries.withValues(alpha: 0.75);
    final totalPaint = Paint()..color = primary.withValues(alpha: 0.85);
    final emptyPaint = Paint()..color = trackColor;

    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final x = i * (barWidth + gap);
      if (!b.hasCoverage) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, size.height - 4, barWidth, 4),
            const Radius.circular(2),
          ),
          emptyPaint,
        );
        continue;
      }
      final totalH = (b.total / maxVal) * (size.height - 8);
      final bgH = (b.background / maxVal) * (size.height - 8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - totalH, barWidth, totalH),
          const Radius.circular(3),
        ),
        totalPaint,
      );
      if (bgH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, size.height - bgH, barWidth, bgH),
            const Radius.circular(3),
          ),
          bgPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.buckets != buckets || oldDelegate.primary != primary;
}

/// 24-hour attention heatmap grid highlighting days/hours with spikes or anomalies.
class AttentionHeatmap extends StatelessWidget {
  const AttentionHeatmap({super.key, required this.cells, this.days = 7});

  final List<HeatmapCell> cells;
  final int days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final map = <String, HeatmapCell>{
      for (final c in cells) '${c.dayIndex}_${c.hour}': c,
    };
    final maxCount = cells
        .map((c) => c.count)
        .fold<int>(1, (a, b) => a > b ? a : b);

    return Column(
      children: List.generate(days, (day) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: Row(
            children: List.generate(24, (hour) {
              final cell = map['${day}_$hour'];
              Color color = scheme.surfaceContainerHighest.withValues(
                alpha: 0.4,
              );
              if (cell != null && cell.count > 0) {
                final intensity = (cell.count / maxCount).clamp(0.2, 1.0);
                color = cell.attentionCount > 0
                    ? scheme.error.withValues(alpha: intensity)
                    : scheme.primary.withValues(alpha: intensity);
              }
              return Expanded(
                child: Container(
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}
