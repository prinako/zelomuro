import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';

@immutable
class TrafficBucket {
  const TrafficBucket({
    required this.label,
    required this.downMb,
    required this.upMb,
    required this.blockedCount,
  });

  final String label;
  final double downMb;
  final double upMb;
  final int blockedCount;

  double get totalMb => downMb + upMb;
}

/// Interactive bar chart for the simulated Dashboard traffic preview.
class TrafficBarChart extends StatelessWidget {
  const TrafficBarChart({
    required this.buckets,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final List<TrafficBucket> buckets;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxVal = buckets
        .map((b) => b.totalMb)
        .fold<double>(1, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 112,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < buckets.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: (buckets[i].totalMb / maxVal).clamp(
                              0.08,
                              1.0,
                            ),
                            widthFactor: 1,
                            child: Semantics(
                              selected: i == selectedIndex,
                              button: true,
                              label: buckets[i].label,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: i == selectedIndex
                                      ? scheme.primary
                                      : scheme.surfaceContainerHigh,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(ZelomuroRadii.sm),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
