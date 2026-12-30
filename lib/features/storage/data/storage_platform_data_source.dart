import 'pigeon/storage_api.g.dart';

abstract interface class StoragePlatformDataSource {
  Future<VaultStatus> getVaultStatus();

  Future<VaultPreferences?> loadPreferences();

  Future<void> savePreferences(VaultPreferences prefs);

  Future<String?> loadHistoryJson();

  Future<void> saveHistoryJson(String json);

  Future<String?> loadFirewallStateJson();

  Future<void> saveFirewallStateJson(String json);

  Future<void> wipeAllData();

  Future<RuleImportResult> importSignedRuleFile();

  Future<RuleImportResult> resetToBundledRules();

  Future<void> setSecureScreenEnabled(bool enabled);
}

class PigeonStorageDataSource implements StoragePlatformDataSource {
  PigeonStorageDataSource({StorageHostApi? api})
    : _api = api ?? StorageHostApi();

  final StorageHostApi _api;

  @override
  Future<VaultStatus> getVaultStatus() => _api.getVaultStatus();

  @override
  Future<VaultPreferences?> loadPreferences() => _api.loadPreferences();

  @override
  Future<void> savePreferences(VaultPreferences prefs) =>
      _api.savePreferences(prefs);

  @override
  Future<String?> loadHistoryJson() => _api.loadHistoryJson();

  @override
  Future<void> saveHistoryJson(String json) => _api.saveHistoryJson(json);

  @override
  Future<String?> loadFirewallStateJson() => _api.loadFirewallStateJson();

  @override
  Future<void> saveFirewallStateJson(String json) =>
      _api.saveFirewallStateJson(json);

  @override
  Future<void> wipeAllData() => _api.wipeAllData();

  @override
  Future<RuleImportResult> importSignedRuleFile() =>
      _api.importSignedRuleFile();

  @override
  Future<RuleImportResult> resetToBundledRules() => _api.resetToBundledRules();

  @override
  Future<void> setSecureScreenEnabled(bool enabled) =>
      _api.setSecureScreenEnabled(enabled);
}
