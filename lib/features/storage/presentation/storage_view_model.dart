import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/storage_platform_data_source.dart';
import '../data/storage_repository_impl.dart';
import '../domain/entities/vault_models.dart';
import '../domain/repositories/storage_repository.dart';

@immutable
class StorageViewState {
  const StorageViewState({
    this.status = const StorageVaultStatus(),
    this.prefs = const StoredPreferences(),
  });

  final StorageVaultStatus status;
  final StoredPreferences prefs;

  StorageViewState copyWith({
    StorageVaultStatus? status,
    StoredPreferences? prefs,
  }) {
    return StorageViewState(
      status: status ?? this.status,
      prefs: prefs ?? this.prefs,
    );
  }
}

final storageDataSourceProvider = Provider<StoragePlatformDataSource>(
  (ref) => PigeonStorageDataSource(),
);

final storageRepositoryProvider = Provider<StorageRepository>(
  (ref) => StorageRepositoryImpl(ref.watch(storageDataSourceProvider)),
);

class StorageViewModel extends AsyncNotifier<StorageViewState> {
  @override
  Future<StorageViewState> build() async {
    final repo = ref.watch(storageRepositoryProvider);
    final status = await repo.getVaultStatus();
    final prefs = await repo.loadPreferences() ?? const StoredPreferences();
    if (prefs.secureScreenEnabled) {
      await repo.setSecureScreenEnabled(true);
    }
    return StorageViewState(status: status, prefs: prefs);
  }

  Future<void> updatePreferences(StoredPreferences next) async {
    final repo = ref.read(storageRepositoryProvider);
    await repo.savePreferences(next);
    final status = await repo.getVaultStatus();
    state = AsyncData(StorageViewState(status: status, prefs: next));
  }

  Future<void> setExpiryHours(int hours) async {
    final current = state.asData?.value.prefs ?? const StoredPreferences();
    await updatePreferences(current.copyWith(expiryHours: hours));
  }

  Future<void> setMaxHistoryEntries(int limit) async {
    final current = state.asData?.value.prefs ?? const StoredPreferences();
    await updatePreferences(current.copyWith(maxHistoryEntries: limit));
  }

  Future<void> setHistoryPaused(bool paused) async {
    final current = state.asData?.value.prefs ?? const StoredPreferences();
    await updatePreferences(current.copyWith(historyPaused: paused));
  }

  Future<void> setSecureScreenEnabled(bool enabled) async {
    final repo = ref.read(storageRepositoryProvider);
    await repo.setSecureScreenEnabled(enabled);
    final current = state.asData?.value.prefs ?? const StoredPreferences();
    await updatePreferences(current.copyWith(secureScreenEnabled: enabled));
  }

  Future<void> markOnboardingSeen() async {
    final current = state.asData?.value.prefs ?? const StoredPreferences();
    if (current.onboardingSeen) {
      return;
    }
    await updatePreferences(current.copyWith(onboardingSeen: true));
  }

  Future<void> refreshStatus() async {
    final repo = ref.read(storageRepositoryProvider);
    final status = await repo.getVaultStatus();
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(current.copyWith(status: status));
    }
  }

  Future<void> wipeAllData() async {
    final repo = ref.read(storageRepositoryProvider);
    await repo.wipeAllData();
    await repo.setSecureScreenEnabled(false);
    final status = await repo.getVaultStatus();
    state = AsyncData(
      StorageViewState(status: status, prefs: const StoredPreferences()),
    );
  }

  Future<StorageRuleImportOutcome> importSignedRuleFile() async {
    final repo = ref.read(storageRepositoryProvider);
    final outcome = await repo.importSignedRuleFile();
    await refreshStatus();
    return outcome;
  }

  Future<StorageRuleImportOutcome> resetToBundledRules() async {
    final repo = ref.read(storageRepositoryProvider);
    final outcome = await repo.resetToBundledRules();
    await refreshStatus();
    return outcome;
  }
}

final storageViewModelProvider =
    AsyncNotifierProvider<StorageViewModel, StorageViewState>(
      StorageViewModel.new,
    );
