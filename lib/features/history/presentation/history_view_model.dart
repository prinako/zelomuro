import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../apps/domain/entities/app_inventory.dart';
import '../../apps/presentation/apps_view_model.dart';
import '../../firewall/domain/entities/firewall_models.dart';
import '../../storage/presentation/storage_view_model.dart';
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
  bool _hydrated = false;
  bool _clearedBeforeHydrate = false;

  @override
  HistoryViewState build() {
    ref.listen<AsyncValue<StorageViewState>>(storageViewModelProvider, (
      prev,
      next,
    ) {
      final prefs = next.asData?.value.prefs;
      if (prefs == null) {
        return;
      }
      final prevPrefs = prev?.asData?.value.prefs;
      final retentionChanged =
          prevPrefs == null ||
          prevPrefs.expiryHours != prefs.expiryHours ||
          prevPrefs.maxHistoryEntries != prefs.maxHistoryEntries;
      final pausedChanged =
          prevPrefs == null || prevPrefs.historyPaused != prefs.historyPaused;

      if (pausedChanged) {
        _store.setPaused(prefs.historyPaused);
        if (state.isPaused != prefs.historyPaused) {
          state = state.copyWith(isPaused: prefs.historyPaused);
        }
      }
      if (retentionChanged) {
        final pruned = _store.updateRetention(
          maxEntries: prefs.maxHistoryEntries,
          expiryDuration: Duration(hours: prefs.expiryHours),
        );
        if (pruned) {
          state = state.copyWith(inventoryEvents: _store.allNewestFirst());
          if (_hydrated) {
            unawaited(_persist());
          }
        }
      }
    });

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
        unawaited(_persist());
      }
    });

    final initial = ref.read(appsViewModelProvider).asData?.value.inventory;
    _lastInventory = initial;
    _hydrated = false;
    _clearedBeforeHydrate = false;
    unawaited(_hydrate());
    return const HistoryViewState();
  }

  Future<void> _hydrate() async {
    try {
      final storageState = await ref.read(storageViewModelProvider.future);
      if (!ref.mounted) {
        return;
      }
      final prefs = storageState.prefs;
      _store.setPaused(prefs.historyPaused);
      _store.updateRetention(
        maxEntries: prefs.maxHistoryEntries,
        expiryDuration: Duration(hours: prefs.expiryHours),
      );
      if (_clearedBeforeHydrate) {
        _hydrated = true;
        state = state.copyWith(
          isPaused: prefs.historyPaused,
          inventoryEvents: _store.allNewestFirst(),
        );
        return;
      }
      final raw = await ref.read(storageRepositoryProvider).loadHistoryJson();
      if (!ref.mounted) {
        return;
      }
      var shouldPersist = false;
      if (raw != null && raw.isNotEmpty) {
        final preLiveEvents = _store.allNewestFirst();
        final pruned = _store.loadFromJsonString(raw);
        if (preLiveEvents.isNotEmpty) {
          final existingIds = _store.allNewestFirst().map((e) => e.id).toSet();
          final unseenLive = preLiveEvents
              .where((e) => !existingIds.contains(e.id))
              .toList();
          if (unseenLive.isNotEmpty) {
            _store.addAll(unseenLive);
            shouldPersist = true;
          }
        }
        if (pruned) {
          shouldPersist = true;
        }
      }
      _hydrated = true;
      state = state.copyWith(
        isPaused: prefs.historyPaused,
        inventoryEvents: _store.allNewestFirst(),
      );
      if (shouldPersist) {
        await _persist();
      }
    } catch (_) {
      _hydrated = true;
    }
  }

  Future<void> _persist() async {
    try {
      await ref
          .read(storageRepositoryProvider)
          .saveHistoryJson(_store.toJsonString());
      await ref.read(storageViewModelProvider.notifier).refreshStatus();
    } catch (_) {
      // Storage failure is surfaced via VaultHealth on next status read.
    }
  }

  /// Enforces retention expiry/limit immediately (including during inactivity).
  void pruneNow({DateTime? now}) {
    final pruned = _store.prune(now: now);
    if (pruned) {
      state = state.copyWith(inventoryEvents: _store.allNewestFirst());
      unawaited(_persist());
    }
  }

  void setPaused(bool paused) {
    _store.setPaused(paused);
    state = state.copyWith(isPaused: paused);
    unawaited(
      ref.read(storageViewModelProvider.notifier).setHistoryPaused(paused),
    );
  }

  void clearHistory() {
    _clearedBeforeHydrate = true;
    _store.clear();
    state = state.copyWith(inventoryEvents: const []);
    unawaited(_persist());
  }

  void resetAfterWipe() {
    _clearedBeforeHydrate = true;
    _hydrated = true;
    _lastInventory = null;
    _store.clear();
    _store.setPaused(false);
    _store.updateRetention(
      maxEntries: 500,
      expiryDuration: const Duration(hours: 24),
    );
    state = const HistoryViewState();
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
