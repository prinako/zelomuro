import '../domain/entities/vault_models.dart';
import '../domain/repositories/storage_repository.dart';
import 'pigeon/storage_api.g.dart';
import 'storage_platform_data_source.dart';

class StorageRepositoryImpl implements StorageRepository {
  StorageRepositoryImpl(this._dataSource);

  final StoragePlatformDataSource _dataSource;

  @override
  Future<StorageVaultStatus> getVaultStatus() async {
    final s = await _dataSource.getVaultStatus();
    return StorageVaultStatus(
      encryptionActive: s.encryptionActive,
      storageBytes: s.storageBytes,
      health: switch (s.health) {
        VaultHealth.ok => StorageVaultHealth.ok,
        VaultHealth.corrupted => StorageVaultHealth.corrupted,
        VaultHealth.keyError => StorageVaultHealth.keyError,
        VaultHealth.ioError => StorageVaultHealth.ioError,
      },
      activeRuleListId: s.activeRuleListId,
      usingImportedRules: s.usingImportedRules,
    );
  }

  @override
  Future<StoredPreferences?> loadPreferences() async {
    final p = await _dataSource.loadPreferences();
    if (p == null) {
      return null;
    }
    return StoredPreferences(
      themeMode: p.themeMode,
      localeCode: p.localeCode,
      onboardingSeen: p.onboardingSeen,
      historyPaused: p.historyPaused,
      expiryHours: p.expiryHours,
      maxHistoryEntries: p.maxHistoryEntries,
      secureScreenEnabled: p.secureScreenEnabled,
      trackerBlockingEnabled: p.trackerBlockingEnabled,
      flowLoggingEnabled: p.flowLoggingEnabled,
    );
  }

  @override
  Future<void> savePreferences(StoredPreferences prefs) {
    return _dataSource.savePreferences(
      VaultPreferences(
        themeMode: prefs.themeMode,
        localeCode: prefs.localeCode,
        onboardingSeen: prefs.onboardingSeen,
        historyPaused: prefs.historyPaused,
        expiryHours: prefs.expiryHours,
        maxHistoryEntries: prefs.maxHistoryEntries,
        secureScreenEnabled: prefs.secureScreenEnabled,
        trackerBlockingEnabled: prefs.trackerBlockingEnabled,
        flowLoggingEnabled: prefs.flowLoggingEnabled,
      ),
    );
  }

  @override
  Future<String?> loadHistoryJson() => _dataSource.loadHistoryJson();

  @override
  Future<void> saveHistoryJson(String json) =>
      _dataSource.saveHistoryJson(json);

  @override
  Future<String?> loadFirewallStateJson() =>
      _dataSource.loadFirewallStateJson();

  @override
  Future<void> saveFirewallStateJson(String json) =>
      _dataSource.saveFirewallStateJson(json);

  @override
  Future<void> wipeAllData() => _dataSource.wipeAllData();

  @override
  Future<StorageRuleImportOutcome> importSignedRuleFile() async {
    return _mapImport(await _dataSource.importSignedRuleFile());
  }

  @override
  Future<StorageRuleImportOutcome> resetToBundledRules() async {
    return _mapImport(await _dataSource.resetToBundledRules());
  }

  @override
  Future<void> setSecureScreenEnabled(bool enabled) =>
      _dataSource.setSecureScreenEnabled(enabled);

  StorageRuleImportOutcome _mapImport(RuleImportResult r) {
    return StorageRuleImportOutcome(
      status: switch (r.status) {
        RuleImportStatus.imported => StorageRuleImportStatus.imported,
        RuleImportStatus.cancelled => StorageRuleImportStatus.cancelled,
        RuleImportStatus.invalidFormat => StorageRuleImportStatus.invalidFormat,
        RuleImportStatus.invalidSignature =>
          StorageRuleImportStatus.invalidSignature,
        RuleImportStatus.fileTooLarge => StorageRuleImportStatus.fileTooLarge,
        RuleImportStatus.readError => StorageRuleImportStatus.readError,
      },
      ruleCount: r.ruleCount,
      listId: r.listId,
      errorDetail: r.errorDetail,
    );
  }
}
