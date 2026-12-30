import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/storage/data/pigeon/storage_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/online/prinako/zelomuro/storage/StorageApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'online.prinako.zelomuro.storage'),
  ),
)
enum VaultHealth { ok, corrupted, keyError, ioError }

enum RuleImportStatus {
  imported,
  cancelled,
  invalidFormat,
  invalidSignature,
  fileTooLarge,
  readError,
}

class VaultPreferences {
  const VaultPreferences({
    required this.themeMode,
    required this.onboardingSeen,
    required this.historyPaused,
    required this.expiryHours,
    required this.maxHistoryEntries,
    required this.secureScreenEnabled,
    required this.trackerBlockingEnabled,
    required this.flowLoggingEnabled,
    this.localeCode,
  });

  final String themeMode;
  final String? localeCode;
  final bool onboardingSeen;
  final bool historyPaused;
  final int expiryHours;
  final int maxHistoryEntries;
  final bool secureScreenEnabled;
  final bool trackerBlockingEnabled;
  final bool flowLoggingEnabled;
}

class VaultStatus {
  const VaultStatus({
    required this.encryptionActive,
    required this.storageBytes,
    required this.health,
    required this.activeRuleListId,
    required this.usingImportedRules,
  });

  final bool encryptionActive;
  final int storageBytes;
  final VaultHealth health;
  final String activeRuleListId;
  final bool usingImportedRules;
}

class RuleImportResult {
  const RuleImportResult({
    required this.status,
    required this.ruleCount,
    this.listId,
    this.errorDetail,
  });

  final RuleImportStatus status;
  final int ruleCount;
  final String? listId;
  final String? errorDetail;
}

@HostApi()
abstract class StorageHostApi {
  VaultStatus getVaultStatus();

  VaultPreferences? loadPreferences();

  void savePreferences(VaultPreferences prefs);

  String? loadHistoryJson();

  void saveHistoryJson(String json);

  String? loadFirewallStateJson();

  void saveFirewallStateJson(String json);

  void wipeAllData();

  @async
  RuleImportResult importSignedRuleFile();

  RuleImportResult resetToBundledRules();

  void setSecureScreenEnabled(bool enabled);
}
