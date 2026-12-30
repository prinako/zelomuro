enum StorageVaultHealth { ok, corrupted, keyError, ioError }

enum StorageRuleImportStatus {
  imported,
  cancelled,
  invalidFormat,
  invalidSignature,
  fileTooLarge,
  readError,
}

class StoredPreferences {
  const StoredPreferences({
    this.themeMode = 'system',
    this.localeCode,
    this.onboardingSeen = false,
    this.historyPaused = false,
    this.expiryHours = 24,
    this.maxHistoryEntries = 500,
    this.secureScreenEnabled = false,
    this.trackerBlockingEnabled = true,
    this.flowLoggingEnabled = false,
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

  StoredPreferences copyWith({
    String? themeMode,
    String? localeCode,
    bool clearLocale = false,
    bool? onboardingSeen,
    bool? historyPaused,
    int? expiryHours,
    int? maxHistoryEntries,
    bool? secureScreenEnabled,
    bool? trackerBlockingEnabled,
    bool? flowLoggingEnabled,
  }) {
    return StoredPreferences(
      themeMode: themeMode ?? this.themeMode,
      localeCode: clearLocale ? null : (localeCode ?? this.localeCode),
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
      historyPaused: historyPaused ?? this.historyPaused,
      expiryHours: expiryHours ?? this.expiryHours,
      maxHistoryEntries: maxHistoryEntries ?? this.maxHistoryEntries,
      secureScreenEnabled: secureScreenEnabled ?? this.secureScreenEnabled,
      trackerBlockingEnabled:
          trackerBlockingEnabled ?? this.trackerBlockingEnabled,
      flowLoggingEnabled: flowLoggingEnabled ?? this.flowLoggingEnabled,
    );
  }
}

class StorageVaultStatus {
  const StorageVaultStatus({
    this.encryptionActive = true,
    this.storageBytes = 0,
    this.health = StorageVaultHealth.ok,
    this.activeRuleListId = 'zelomuro-bundled-v1',
    this.usingImportedRules = false,
  });

  final bool encryptionActive;
  final int storageBytes;
  final StorageVaultHealth health;
  final String activeRuleListId;
  final bool usingImportedRules;
}

class StorageRuleImportOutcome {
  const StorageRuleImportOutcome({
    required this.status,
    required this.ruleCount,
    this.listId,
    this.errorDetail,
  });

  final StorageRuleImportStatus status;
  final int ruleCount;
  final String? listId;
  final String? errorDetail;
}
