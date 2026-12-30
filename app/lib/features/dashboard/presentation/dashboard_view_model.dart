import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../simulation/synthetic_dashboard.dart';

@immutable
class DashboardState {
  const DashboardState({
    this.range = TrafficRange.twentyFourHours,
    this.selectedBarIndex = 4,
  });

  final TrafficRange range;
  final int selectedBarIndex;

  DashboardState copyWith({TrafficRange? range, int? selectedBarIndex}) {
    return DashboardState(
      range: range ?? this.range,
      selectedBarIndex: selectedBarIndex ?? this.selectedBarIndex,
    );
  }
}

class DashboardViewModel extends Notifier<DashboardState> {
  @override
  DashboardState build() => const DashboardState();

  void selectRange(TrafficRange range) {
    final buckets = kSimulatedDashboard.value.bucketsByRange[range] ?? const [];
    state = DashboardState(
      range: range,
      selectedBarIndex: buckets.isNotEmpty ? buckets.length - 2 : 0,
    );
  }

  void selectBar(int index) {
    state = state.copyWith(selectedBarIndex: index);
  }
}

final dashboardViewModelProvider =
    NotifierProvider<DashboardViewModel, DashboardState>(
      DashboardViewModel.new,
    );
