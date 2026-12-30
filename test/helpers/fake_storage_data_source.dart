import 'package:zelomuro/features/storage/data/pigeon/storage_api.g.dart';
import 'package:zelomuro/features/storage/data/storage_platform_data_source.dart';

class FakeStorageDataSource implements StoragePlatformDataSource {
  FakeStorageDataSource({VaultStatus? status, this.prefs, this.importResult})
    : _status =
          status ??
          VaultStatus(
            encryptionActive: true,
            storageBytes: 256,
            health: VaultHealth.ok,
            activeRuleListId: 'zelomuro-bundled-v1',
            usingImportedRules: false,
          );

  VaultStatus _status;
  VaultPreferences? prefs;
  String? historyJson;
  String? firewallStateJson;
  RuleImportResult? importResult;
  bool secureScreenEnabled = false;
  int wipeCalls = 0;

  @override
  Future<VaultStatus> getVaultStatus() async => _status;

  @override
  Future<VaultPreferences?> loadPreferences() async => prefs;

  @override
  Future<void> savePreferences(VaultPreferences next) async {
    prefs = next;
  }

  @override
  Future<String?> loadHistoryJson() async => historyJson;

  @override
  Future<void> saveHistoryJson(String json) async {
    historyJson = json;
  }

  @override
  Future<String?> loadFirewallStateJson() async => firewallStateJson;

  @override
  Future<void> saveFirewallStateJson(String json) async {
    firewallStateJson = json;
  }

  @override
  Future<void> wipeAllData() async {
    wipeCalls += 1;
    prefs = null;
    historyJson = null;
    firewallStateJson = null;
    _status = VaultStatus(
      encryptionActive: true,
      storageBytes: 0,
      health: VaultHealth.ok,
      activeRuleListId: 'zelomuro-bundled-v1',
      usingImportedRules: false,
    );
  }

  @override
  Future<RuleImportResult> importSignedRuleFile() async {
    return importResult ??
        RuleImportResult(
          status: RuleImportStatus.invalidSignature,
          ruleCount: 0,
          errorDetail: 'signature_mismatch',
        );
  }

  @override
  Future<RuleImportResult> resetToBundledRules() async {
    _status = VaultStatus(
      encryptionActive: true,
      storageBytes: _status.storageBytes,
      health: VaultHealth.ok,
      activeRuleListId: 'zelomuro-bundled-v1',
      usingImportedRules: false,
    );
    return RuleImportResult(
      status: RuleImportStatus.imported,
      ruleCount: 26,
      listId: 'zelomuro-bundled-v1',
    );
  }

  @override
  Future<void> setSecureScreenEnabled(bool enabled) async {
    secureScreenEnabled = enabled;
  }
}
