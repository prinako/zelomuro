import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../apps/domain/entities/app_inventory.dart';
import '../../apps/presentation/apps_view_model.dart';
import '../../firewall/domain/entities/firewall_models.dart';
import '../domain/history_store.dart';
import '../domain/inventory_diff_engine.dart';
import '../domain/timeline_event.dart';

enum TimelineFilter { all, observed, inferred, alerts, gaps }

@immutable
class HistoryViewState {
  const HistoryViewState({
    this.inventoryEvents = const [],
    this.isPaused = false,
    this.searchQuery = '',
    this.filter = TimelineFilter.all,
  });

  final List<TimelineEvent> inventoryEvents;
  final bool isPaused;
  final String searchQuery;
  final TimelineFilter filter;

  HistoryViewState copyWith({
    List<TimelineEvent>? inventoryEvents,
    bool? isPaused,
    String? searchQuery,
    TimelineFilter? filter,
  }) {
    return HistoryViewState(
      inventoryEvents: inventoryEvents ?? this.inventoryEvents,
      isPaused: isPaused ?? this.isPaused,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
    );
  }
}

class HistoryViewModel extends Notifier<HistoryViewState> {
  final HistoryStore _store = HistoryStore();
  AppInventory? _lastInventory;

  @override
  HistoryViewState build() {
    ref.listen<AsyncValue<AppsViewState>>(appsViewModelProvider, (prev, next) {
      final currentInventory = next.asData?.value.inventory;
      if (currentInventory == null) {
        return;
      }
      if (_lastInventory != null &&
          identical(_lastInventory, currentInventory)) {
        return;
      }
      final diffs = InventoryDiffEngine.diff(_lastInventory, currentInventory);
      _lastInventory = currentInventory;
      if (diffs.isNotEmpty && !_store.isPaused) {
        _store.addAll(diffs, now: currentInventory.scannedAt);
        state = state.copyWith(inventoryEvents: _store.allNewestFirst());
      }
    });

    final initial = ref.read(appsViewModelProvider).asData?.value.inventory;
    _lastInventory = initial;
    return const HistoryViewState();
  }

  void setPaused(bool paused) {
    _store.setPaused(paused);
    state = state.copyWith(isPaused: paused);
  }

  void clearHistory() {
    _store.clear();
    state = state.copyWith(inventoryEvents: const []);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setFilter(TimelineFilter filter) {
    state = state.copyWith(filter: filter);
  }
}

final historyViewModelProvider =
    NotifierProvider<HistoryViewModel, HistoryViewState>(HistoryViewModel.new);

/// Combines inventory diff events, explainable tracker alerts, and monitoring
/// gaps into one reverse-chronological timeline.
List<TimelineEvent> combineTimelineEvents({
  required List<TimelineEvent> inventoryEvents,
  required List<TrackerAlert> alerts,
  required List<MonitoringGap> gaps,
  String query = '',
  TimelineFilter filter = TimelineFilter.all,
  String? packageName,
}) {
  final combined = <TimelineEvent>[
    ...inventoryEvents,
    for (final alert in alerts)
      TimelineEvent(
        id: 'alert:${alert.id}',
        timestamp: alert.timestamp,
        origin: EventOrigin.observed,
        kind: TimelineEventKind.trackerBlocked,
        packageName: alert.packageName,
        appLabel: alert.appLabel,
        title: alert.domain,
        summary: alert.matchedRule,
        domain: alert.domain,
        matchedRule: alert.matchedRule,
        category: alert.category,
        overridden: alert.overridden,
      ),
    for (final gap in gaps)
      TimelineEvent(
        id: 'gap:${gap.startedAt.millisecondsSinceEpoch}:${gap.reason}',
        timestamp: gap.startedAt,
        origin: EventOrigin.gap,
        kind: TimelineEventKind.monitoringGap,
        title: gap.reason,
        summary: gap.reason,
        gapReason: gap.reason,
        gapEndedAt: gap.endedAt,
      ),
  ];

  final q = query.trim().toLowerCase();
  final filtered = combined.where((event) {
    if (packageName != null && event.packageName != packageName) {
      return false;
    }
    switch (filter) {
      case TimelineFilter.all:
        break;
      case TimelineFilter.observed:
        if (event.origin != EventOrigin.observed) return false;
      case TimelineFilter.inferred:
        if (event.origin != EventOrigin.inferred) return false;
      case TimelineFilter.alerts:
        if (event.kind != TimelineEventKind.trackerBlocked) return false;
      case TimelineFilter.gaps:
        if (event.origin != EventOrigin.gap) return false;
    }
    if (q.isNotEmpty) {
      final hay = [
        event.title,
        event.summary,
        event.packageName ?? '',
        event.appLabel ?? '',
        event.domain ?? '',
        event.category ?? '',
      ].join(' ').toLowerCase();
      if (!hay.contains(q)) {
        return false;
      }
    }
    return true;
  }).toList();

  filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
  return filtered;
}
