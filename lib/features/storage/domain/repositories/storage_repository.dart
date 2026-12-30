import '../entities/vault_models.dart';

abstract interface class StorageRepository {
  Future<StorageVaultStatus> getVaultStatus();

  Future<StoredPreferences?> loadPreferences();

  Future<void> savePreferences(StoredPreferences prefs);

  Future<String?> loadHistoryJson();

  Future<void> saveHistoryJson(String json);

  Future<String?> loadFirewallStateJson();

  Future<void> saveFirewallStateJson(String json);

  Future<void> wipeAllData();

  Future<StorageRuleImportOutcome> importSignedRuleFile();

  Future<StorageRuleImportOutcome> resetToBundledRules();

  Future<void> setSecureScreenEnabled(bool enabled);
}
