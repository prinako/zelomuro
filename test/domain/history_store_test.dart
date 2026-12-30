import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/history/domain/history_store.dart';
import 'package:zelomuro/features/history/domain/timeline_event.dart';

TimelineEvent _event(String id, DateTime ts, {String? pkg}) {
  return TimelineEvent(
    id: id,
    timestamp: ts,
    origin: EventOrigin.observed,
    kind: TimelineEventKind.appInstalled,
    title: 'App $id',
    summary: 'summary $id',
    packageName: pkg,
  );
}

void main() {
  test('respects pause, bounded capacity, expiry, filter, and clear', () {
    final now = DateTime.utc(2026, 12, 30, 12);
    final store = HistoryStore(
      maxEntries: 2,
      expiryDuration: const Duration(hours: 24),
    );

    store.setPaused(true);
    store.addAll([_event('paused', now)], now: now);
    expect(store.length, 0);

    store.setPaused(false);
    store.addAll([
      _event('old', now.subtract(const Duration(hours: 30))),
      _event('1', now.subtract(const Duration(minutes: 5)), pkg: 'example.one'),
      _event('2', now.subtract(const Duration(minutes: 2)), pkg: 'example.two'),
      _event('3', now, pkg: 'example.three'),
    ], now: now);

    expect(store.length, 2);
    expect(store.allNewestFirst().map((e) => e.id), ['3', '2']);
    expect(store.filter(packageName: 'example.two').map((e) => e.id), ['2']);
    expect(store.filter(query: 'app 3').map((e) => e.id), ['3']);

    store.clear();
    expect(store.length, 0);
  });

  test('updateRetention immediately prunes expired and excess entries', () {
    final now = DateTime.utc(2026, 12, 30, 12);
    final store = HistoryStore(
      maxEntries: 10,
      expiryDuration: const Duration(days: 7),
    );
    store.addAll([
      _event('expired', now.subtract(const Duration(hours: 30))),
      _event('keep1', now.subtract(const Duration(hours: 2))),
      _event('keep2', now.subtract(const Duration(hours: 1))),
      _event('keep3', now),
    ], now: now);
    expect(store.length, 4);

    final pruned = store.updateRetention(
      maxEntries: 2,
      expiryDuration: const Duration(hours: 24),
      now: now,
    );
    expect(pruned, isTrue);
    expect(store.allNewestFirst().map((e) => e.id), ['keep3', 'keep2']);
  });

  test('round-trips JSON and prunes stale entries on load', () {
    final now = DateTime.utc(2026, 12, 30, 12);
    final writer = HistoryStore(
      maxEntries: 10,
      expiryDuration: const Duration(days: 30),
    );
    writer.addAll([
      _event('stale', now.subtract(const Duration(days: 10))),
      _event('fresh', now.subtract(const Duration(minutes: 10)), pkg: 'a.b'),
    ], now: now);
    final raw = writer.toJsonString();

    final reader = HistoryStore(
      maxEntries: 10,
      expiryDuration: const Duration(hours: 24),
    );
    final pruned = reader.loadFromJsonString(raw, now: now);
    expect(pruned, isTrue);
    expect(reader.allNewestFirst().map((e) => e.id), ['fresh']);
  });
}
