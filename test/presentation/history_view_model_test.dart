import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/apps/presentation/apps_view_model.dart';
import 'package:zelomuro/features/history/domain/history_store.dart';
import 'package:zelomuro/features/history/domain/timeline_event.dart';
import 'package:zelomuro/features/history/presentation/history_view_model.dart';
import 'package:zelomuro/features/storage/data/pigeon/storage_api.g.dart';
import 'package:zelomuro/features/storage/presentation/storage_view_model.dart';

import '../helpers/fake_inventory_data_source.dart';
import '../helpers/fake_storage_data_source.dart';

void main() {
  test('hydrates from vault, enforces retention during inactivity, and resets on wipe', () async {
    final now = DateTime.now();
    final seed = HistoryStore(
      maxEntries: 100,
      expiryDuration: const Duration(days: 30),
    );
    seed.addAll([
      TimelineEvent(
        id: 'old-event',
        timestamp: now.subtract(const Duration(days: 3)),
        origin: EventOrigin.observed,
        kind: TimelineEventKind.appInstalled,
        title: 'Old App',
        summary: 'old',
        packageName: 'example.old',
      ),
      TimelineEvent(
        id: 'recent-event',
        timestamp: now.subtract(const Duration(minutes: 15)),
        origin: EventOrigin.observed,
        kind: TimelineEventKind.appInstalled,
        title: 'Recent App',
        summary: 'recent',
        packageName: 'example.recent',
      ),
    ], now: now);

    final fakeStorage = FakeStorageDataSource(
      prefs: VaultPreferences(
        themeMode: 'system',
        onboardingSeen: true,
        historyPaused: false,
        expiryHours: 24,
        maxHistoryEntries: 500,
        secureScreenEnabled: false,
        trackerBlockingEnabled: true,
        flowLoggingEnabled: false,
      ),
    )..historyJson = seed.toJsonString();

    final container = ProviderContainer(
      overrides: [
        inventoryDataSourceProvider.overrideWithValue(
          FakeInventoryDataSource(),
        ),
        storageDataSourceProvider.overrideWithValue(fakeStorage),
      ],
    );
    addTearDown(container.dispose);

    // Reading provider triggers async hydration from encrypted vault.
    container.read(historyViewModelProvider);
    await container.read(storageViewModelProvider.future);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final hydrated = container.read(historyViewModelProvider);
    expect(hydrated.inventoryEvents.map((e) => e.id), ['recent-event']);
    // Stale entry must also be pruned from persisted vault JSON.
    expect(fakeStorage.historyJson, isNot(contains('old-event')));

    // Advance "clock" past 24h during inactivity and enforce pruneNow.
    container
        .read(historyViewModelProvider.notifier)
        .pruneNow(now: now.add(const Duration(hours: 25)));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(historyViewModelProvider).inventoryEvents, isEmpty);
    expect(fakeStorage.historyJson, '[]');

    // Pause persists into VaultPreferences.
    container.read(historyViewModelProvider.notifier).setPaused(true);
    await Future<void>.delayed(Duration.zero);
    expect(fakeStorage.prefs?.historyPaused, isTrue);

    // resetAfterWipe restores default unpaused empty state.
    container.read(historyViewModelProvider.notifier).resetAfterWipe();
    final afterWipe = container.read(historyViewModelProvider);
    expect(afterWipe.isPaused, isFalse);
    expect(afterWipe.inventoryEvents, isEmpty);
  });
}
