import '../core/widgets/traffic_bar_chart.dart';
import 'simulated.dart';

enum TrafficRange { oneHour, sixHours, twentyFourHours }

class SyntheticDashboardData {
  const SyntheticDashboardData({
    required this.blockedCount,
    required this.trackerCount,
    required this.trafficDown,
    required this.trafficUp,
    required this.bucketsByRange,
  });

  final int blockedCount;
  final int trackerCount;
  final String trafficDown;
  final String trafficUp;
  final Map<TrafficRange, List<TrafficBucket>> bucketsByRange;
}

const Simulated<SyntheticDashboardData> kSimulatedDashboard = Simulated(
  SyntheticDashboardData(
    blockedCount: 1284,
    trackerCount: 19,
    trafficDown: '1.84 GB',
    trafficUp: '142.8 MB',
    bucketsByRange: {
      TrafficRange.oneHour: [
        TrafficBucket(label: '-50m', downMb: 12, upMb: 2.4, blockedCount: 4),
        TrafficBucket(label: '-40m', downMb: 18, upMb: 3.1, blockedCount: 7),
        TrafficBucket(label: '-30m', downMb: 9, upMb: 1.5, blockedCount: 3),
        TrafficBucket(label: '-20m', downMb: 26, upMb: 5.2, blockedCount: 11),
        TrafficBucket(label: '-10m', downMb: 14, upMb: 2.0, blockedCount: 5),
        TrafficBucket(label: 'Now', downMb: 20, upMb: 3.8, blockedCount: 8),
      ],
      TrafficRange.sixHours: [
        TrafficBucket(label: '-5h', downMb: 42, upMb: 6.1, blockedCount: 19),
        TrafficBucket(label: '-4h', downMb: 68, upMb: 9.4, blockedCount: 31),
        TrafficBucket(label: '-3h', downMb: 54, upMb: 7.2, blockedCount: 24),
        TrafficBucket(label: '-2h', downMb: 84, upMb: 12.0, blockedCount: 48),
        TrafficBucket(label: '-1h', downMb: 49, upMb: 6.8, blockedCount: 21),
        TrafficBucket(label: 'Now', downMb: 38, upMb: 5.4, blockedCount: 16),
      ],
      TrafficRange.twentyFourHours: [
        TrafficBucket(label: '00:00', downMb: 22, upMb: 4.0, blockedCount: 12),
        TrafficBucket(label: '04:00', downMb: 14, upMb: 2.8, blockedCount: 9),
        TrafficBucket(label: '08:00', downMb: 64, upMb: 9.1, blockedCount: 34),
        TrafficBucket(label: '12:00', downMb: 92, upMb: 13.5, blockedCount: 52),
        TrafficBucket(label: '16:00', downMb: 84, upMb: 12.0, blockedCount: 48),
        TrafficBucket(label: '20:00', downMb: 58, upMb: 8.6, blockedCount: 29),
      ],
    },
  ),
);
