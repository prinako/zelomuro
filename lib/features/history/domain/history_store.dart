import 'dart:convert';

import 'timeline_event.dart';

/// Bounded, pauseable store for observed/inferred inventory events with
/// dynamic retention enforcement and JSON serialization for encrypted storage.
class HistoryStore {
  HistoryStore({
    this.maxEntries = 500,
    this.expiryDuration = const Duration(hours: 24),
  });

  int maxEntries;
  Duration expiryDuration;

  final List<TimelineEvent> _events = [];
  bool _paused = false;

  bool get isPaused => _paused;

  void setPaused(bool value) {
    _paused = value;
  }

  /// Updates retention limits and immediately prunes expired/excess entries.
  /// Returns true if any entries were removed.
  bool updateRetention({
    required int maxEntries,
    required Duration expiryDuration,
    DateTime? now,
  }) {
    this.maxEntries = maxEntries < 0 ? 0 : maxEntries;
    this.expiryDuration = expiryDuration;
    return prune(now: now);
  }

  void addAll(List<TimelineEvent> incoming, {DateTime? now}) {
    if (_paused || incoming.isEmpty) {
      return;
    }
    _events.addAll(incoming);
    prune(now: now ?? DateTime.now());
  }

  /// Removes expired and excess entries. Returns true if any entries were removed.
  bool prune({DateTime? now}) {
    final before = _events.length;
    final cutoff = (now ?? DateTime.now()).subtract(expiryDuration);
    _events.removeWhere((e) => e.timestamp.isBefore(cutoff));
    if (_events.length > maxEntries) {
      _events.removeRange(0, _events.length - maxEntries);
    }
    return _events.length != before;
  }

  String toJsonString() {
    return jsonEncode([for (final e in _events) e.toJson()]);
  }

  /// Replaces in-memory events from a JSON array and immediately enforces
  /// retention limits. Returns true if loading pruned or skipped stale/bad data.
  bool loadFromJsonString(String raw, {DateTime? now}) {
    final decoded = () {
      try {
        return jsonDecode(raw);
      } catch (_) {
        return null;
      }
    }();
    if (decoded is! List) {
      return false;
    }
    var skippedMalformed = false;
    final loaded = <TimelineEvent>[];
    for (final item in decoded) {
      if (item is Map) {
        final parsed = TimelineEvent.fromJson(
          item.map((k, v) => MapEntry(k.toString(), v)),
        );
        if (parsed != null) {
          loaded.add(parsed);
        } else {
          skippedMalformed = true;
        }
      } else {
        skippedMalformed = true;
      }
    }
    _events
      ..clear()
      ..addAll(loaded);
    final pruned = prune(now: now);
    return pruned || skippedMalformed;
  }

  List<TimelineEvent> allNewestFirst() =>
      _events.reversed.toList(growable: false);

  List<TimelineEvent> filter({
    String query = '',
    EventOrigin? origin,
    String? packageName,
  }) {
    final q = query.trim().toLowerCase();
    return _events.reversed
        .where((event) {
          if (origin != null && event.origin != origin) {
            return false;
          }
          if (packageName != null && event.packageName != packageName) {
            return false;
          }
          if (q.isNotEmpty) {
            final hay = [
              event.title,
              event.summary,
              event.packageName ?? '',
              event.appLabel ?? '',
              event.domain ?? '',
            ].join(' ').toLowerCase();
            if (!hay.contains(q)) {
              return false;
            }
          }
          return true;
        })
        .toList(growable: false);
  }

  void clear() {
    _events.clear();
  }

  int get length => _events.length;
}
