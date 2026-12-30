import 'timeline_event.dart';

/// Bounded, pauseable in-memory store for observed/inferred inventory events.
class HistoryStore {
  HistoryStore({
    this.maxEntries = 500,
    this.expiryDuration = const Duration(hours: 24),
  });

  final int maxEntries;
  final Duration expiryDuration;

  final List<TimelineEvent> _events = [];
  bool _paused = false;

  bool get isPaused => _paused;

  void setPaused(bool value) {
    _paused = value;
  }

  void addAll(List<TimelineEvent> incoming, {DateTime? now}) {
    if (_paused || incoming.isEmpty) {
      return;
    }
    _events.addAll(incoming);
    prune(now: now ?? DateTime.now());
  }

  void prune({DateTime? now}) {
    final cutoff = (now ?? DateTime.now()).subtract(expiryDuration);
    _events.removeWhere((e) => e.timestamp.isBefore(cutoff));
    if (_events.length > maxEntries) {
      _events.removeRange(0, _events.length - maxEntries);
    }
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
