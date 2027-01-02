import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/app_preferences_view_model.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_switch_tile.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../firewall/presentation/firewall_view_model.dart';
import '../../history/presentation/history_view_model.dart';
import '../../monitor/presentation/connection_setup_screen.dart';
import '../../monitor/presentation/enhanced_view_model.dart';
import '../../onboarding/presentation/onboarding_screen.dart';
import '../../storage/domain/entities/vault_models.dart';
import '../../storage/presentation/storage_view_model.dart';
import 'about_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final prefs = ref.watch(appPreferencesProvider);
    final prefsVm = ref.read(appPreferencesProvider.notifier);
    final histState = ref.watch(historyViewModelProvider);
    final histVm = ref.read(historyViewModelProvider.notifier);
    final fwAsync = ref.watch(firewallViewModelProvider);
    final fwVm = ref.read(firewallViewModelProvider.notifier);
    final fwState = fwAsync.asData?.value ?? const FirewallViewState();
    final storageAsync = ref.watch(storageViewModelProvider);
    final storageVm = ref.read(storageViewModelProvider.notifier);
    final storageState = storageAsync.asData?.value ?? const StorageViewState();
    final overrides = fwState.trackerStatus.allowedDomainOverrides;

    final (
      String healthLabel,
      StatusPillTone healthTone,
      IconData healthIcon,
    ) = switch (storageState.status.health) {
      StorageVaultHealth.ok => (
        l10n.m4VaultHealthOk,
        StatusPillTone.protected,
        Icons.verified_outlined,
      ),
      StorageVaultHealth.corrupted => (
        l10n.m4VaultHealthCorrupted,
        StatusPillTone.danger,
        Icons.error_outline,
      ),
      StorageVaultHealth.keyError => (
        l10n.m4VaultHealthKeyError,
        StatusPillTone.danger,
        Icons.key_off_outlined,
      ),
      StorageVaultHealth.ioError => (
        l10n.m4VaultHealthIoError,
        StatusPillTone.warning,
        Icons.warning_amber_outlined,
      ),
    };

    return Scaffold(
      appBar: ZeloTopBar(title: l10n.settingsTitle),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          Text(l10n.settingsAppearanceSection, style: textTheme.titleMedium),
          const SizedBox(height: ZelomuroSpacing.sm),
          ZeloCard(
            padding: const EdgeInsets.all(ZelomuroSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsTheme, style: textTheme.labelLarge),
                const SizedBox(height: ZelomuroSpacing.sm),
                Wrap(
                  spacing: ZelomuroSpacing.sm,
                  runSpacing: ZelomuroSpacing.sm,
                  children: [
                    for (final option in [
                      (ThemeMode.system, l10n.settingsThemeSystem),
                      (ThemeMode.light, l10n.settingsThemeLight),
                      (ThemeMode.dark, l10n.settingsThemeDark),
                    ])
                      ChoiceChip(
                        label: Text(option.$2),
                        selected: prefs.themeMode == option.$1,
                        onSelected: (_) => prefsVm.setThemeMode(option.$1),
                      ),
                  ],
                ),
                const SizedBox(height: ZelomuroSpacing.lg),
                Text(l10n.settingsLanguage, style: textTheme.labelLarge),
                const SizedBox(height: ZelomuroSpacing.sm),
                Wrap(
                  spacing: ZelomuroSpacing.sm,
                  runSpacing: ZelomuroSpacing.sm,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.settingsLanguageSystem),
                      selected: prefs.locale == null,
                      onSelected: (_) => prefsVm.setLocale(null),
                    ),
                    ChoiceChip(
                      label: Text(l10n.settingsLanguageEn),
                      selected: prefs.locale?.languageCode == 'en',
                      onSelected: (_) => prefsVm.setLocale(const Locale('en')),
                    ),
                    ChoiceChip(
                      label: Text(l10n.settingsLanguagePtBr),
                      selected: prefs.locale?.languageCode == 'pt',
                      onSelected: (_) =>
                          prefsVm.setLocale(const Locale('pt', 'BR')),
                    ),
                  ],
                ),
                const SizedBox(height: ZelomuroSpacing.md),
                Text(
                  l10n.m4EncryptedPersistenceNote,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          Row(
            children: [
              Expanded(
                child: Text(l10n.m4VaultTitle, style: textTheme.titleMedium),
              ),
              const SizedBox(width: ZelomuroSpacing.sm),
              StatusPill(
                label: healthLabel,
                icon: healthIcon,
                tone: healthTone,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          ZeloCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.enhanced_encryption_outlined),
                  title: Text(l10n.m4VaultTitle),
                  subtitle: Text(
                    l10n.m4VaultActiveSub(
                      formatByteCount(storageState.status.storageBytes),
                    ),
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(ZelomuroSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.m4ExpiryLabel, style: textTheme.labelLarge),
                      const SizedBox(height: ZelomuroSpacing.sm),
                      Wrap(
                        spacing: ZelomuroSpacing.sm,
                        runSpacing: ZelomuroSpacing.sm,
                        children: [
                          for (final opt in [
                            (24, l10n.m4Expiry24h),
                            (168, l10n.m4Expiry7d),
                            (720, l10n.m4Expiry30d),
                          ])
                            ChoiceChip(
                              label: Text(opt.$2),
                              selected:
                                  storageState.prefs.expiryHours == opt.$1,
                              onSelected: (_) =>
                                  storageVm.setExpiryHours(opt.$1),
                            ),
                        ],
                      ),
                      const SizedBox(height: ZelomuroSpacing.md),
                      Text(l10n.m4LimitLabel, style: textTheme.labelLarge),
                      const SizedBox(height: ZelomuroSpacing.sm),
                      Wrap(
                        spacing: ZelomuroSpacing.sm,
                        runSpacing: ZelomuroSpacing.sm,
                        children: [
                          for (final limit in [100, 500, 1000])
                            ChoiceChip(
                              label: Text(l10n.m4LimitEntries(limit)),
                              selected:
                                  storageState.prefs.maxHistoryEntries == limit,
                              onSelected: (_) =>
                                  storageVm.setMaxHistoryEntries(limit),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(),
                ZeloSwitchTile(
                  key: const Key('settings_secure_screen_toggle'),
                  title: l10n.m4SecureScreenTitle,
                  subtitle: l10n.m4SecureScreenSub,
                  value: storageState.prefs.secureScreenEnabled,
                  onChanged: storageVm.setSecureScreenEnabled,
                ),
                const Divider(),
                ZeloSwitchTile(
                  key: const Key('settings_tracker_toggle'),
                  title: l10n.m3TrackerToggleLabel,
                  subtitle:
                      '${l10n.m4RuleListActive(storageState.status.activeRuleListId)} · ${l10n.m3TrackerRulesLoaded(fwState.trackerStatus.bundledRuleCount)}',
                  value: fwState.trackerStatus.trackerBlockingEnabled,
                  onChanged: fwVm.setTrackerBlockingEnabled,
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_import_rules_tile'),
                  leading: const Icon(Icons.upload_file_outlined),
                  title: Text(l10n.m4ImportRules),
                  subtitle: Text(l10n.m4ImportRulesSub),
                  onTap: () async {
                    final outcome = await storageVm.importSignedRuleFile();
                    await fwVm.refreshTelemetry();
                    if (!context.mounted) {
                      return;
                    }
                    final msg = switch (outcome.status) {
                      StorageRuleImportStatus.imported => l10n.m4ImportSuccess(
                        outcome.ruleCount,
                        outcome.listId ?? '',
                      ),
                      StorageRuleImportStatus.cancelled =>
                        l10n.m4ImportCancelled,
                      StorageRuleImportStatus.invalidFormat =>
                        l10n.m4ImportInvalidFormat,
                      StorageRuleImportStatus.invalidSignature =>
                        l10n.m4ImportInvalidSignature,
                      StorageRuleImportStatus.fileTooLarge =>
                        l10n.m4ImportTooLarge,
                      StorageRuleImportStatus.readError =>
                        l10n.m4ImportReadError,
                    };
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(msg)));
                  },
                ),
                if (storageState.status.usingImportedRules) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.restore_outlined),
                    title: Text(l10n.m4ResetRules),
                    onTap: () async {
                      final outcome = await storageVm.resetToBundledRules();
                      await fwVm.refreshTelemetry();
                      if (!context.mounted) {
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            l10n.m4ResetRulesDone(outcome.ruleCount),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const Divider(),
                ZeloSwitchTile(
                  key: const Key('settings_pause_history_toggle'),
                  title: l10n.settingsHistoryPause,
                  subtitle: l10n.m3PauseHistorySub,
                  value: histState.isPaused,
                  onChanged: histVm.setPaused,
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_wipe_all_tile'),
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: scheme.error,
                  ),
                  title: Text(
                    l10n.m4WipeAllTitle,
                    style: TextStyle(color: scheme.error),
                  ),
                  subtitle: Text(l10n.m4WipeAllSub),
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        icon: Icon(
                          Icons.delete_forever_outlined,
                          color: scheme.error,
                        ),
                        title: Text(l10n.m4WipeConfirmTitle),
                        content: Text(l10n.m4WipeConfirmBody),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: Text(l10n.actionCancel),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: Text(l10n.m4WipeConfirmAction),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true) {
                      return;
                    }
                    await storageVm.wipeAllData();
                    histVm.resetAfterWipe();
                    await fwVm.reloadFromHost();
                    prefsVm.resetLocal();
                    if (!context.mounted) {
                      return;
                    }
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l10n.m4WipeDone)));
                  },
                ),
              ],
            ),
          ),
          if (overrides.isNotEmpty) ...[
            const SizedBox(height: ZelomuroSpacing.md),
            Text(l10n.m3OverridesTitle, style: textTheme.titleMedium),
            const SizedBox(height: ZelomuroSpacing.sm),
            ZeloCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < overrides.length; i++) ...[
                    ListTile(
                      title: Text(
                        overrides[i],
                        style: ZelomuroTypography.mono(color: scheme.onSurface),
                      ),
                      trailing: TextButton(
                        onPressed: () =>
                            fwVm.removeDomainOverride(overrides[i]),
                        child: Text(l10n.m3RemoveOverride),
                      ),
                    ),
                    if (i < overrides.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          Text(l10n.enhancedSectionTitle, style: textTheme.titleMedium),
          const SizedBox(height: ZelomuroSpacing.sm),
          const _EnhancedSettingsCard(),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          Text(l10n.settingsPrivacySection, style: textTheme.titleMedium),
          const SizedBox(height: ZelomuroSpacing.sm),
          ZeloCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(l10n.settingsPrivacyStatement),
                  subtitle: Text(l10n.settingsPrivacyStatementSubM2),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PrivacyScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: Text(l10n.settingsOnboardingReplay),
                  subtitle: Text(l10n.settingsOnboardingReplaySub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (routeContext) => OnboardingScreen(
                        onFinished: () => Navigator.of(routeContext).pop(),
                      ),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.settingsAbout),
                  subtitle: Text(l10n.settingsAboutSub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AboutScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.lg),
        ],
      ),
    );
  }
}

class _EnhancedSettingsCard extends ConsumerWidget {
  const _EnhancedSettingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final enhAsync = ref.watch(enhancedViewModelProvider);
    final enhVm = ref.read(enhancedViewModelProvider.notifier);
    final status = enhAsync.asData?.value.status;

    return ZeloCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.cable_outlined),
            title: Text(l10n.connectionSetupTitle),
            subtitle: Text(
              l10n.connectionIdentityLabel(
                status?.executionIdentity ?? 'shell',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ConnectionSetupScreen(),
              ),
            ),
          ),
          const Divider(),
          ZeloSwitchTile(
            title: l10n.settingsNotifSummaryToggle,
            value: status?.showSummaryInNotification ?? false,
            onChanged: (v) => enhVm.setNotificationOptions(
              showSummary: v,
              attentionAlerts: status?.attentionAlertsEnabled ?? true,
            ),
          ),
          const Divider(),
          ZeloSwitchTile(
            title: l10n.settingsNotifAttentionToggle,
            value: status?.attentionAlertsEnabled ?? true,
            onChanged: (v) => enhVm.setNotificationOptions(
              showSummary: status?.showSummaryInNotification ?? false,
              attentionAlerts: v,
            ),
          ),
          const Divider(),
          ZeloSwitchTile(
            title: l10n.settingsAllowPreinstalledToggle,
            value: status?.allowPreinstalledUninstall ?? false,
            onChanged: (v) => enhVm.setAppManagementOptions(
              allowPreinstalledUninstall: v,
              autoRefreeze: status?.autoRefreezeEnabled ?? false,
              expertMode: status?.expertModeEnabled ?? false,
            ),
          ),
          const Divider(),
          ZeloSwitchTile(
            title: l10n.settingsAutoRefreezeToggle,
            value: status?.autoRefreezeEnabled ?? false,
            onChanged: (v) => enhVm.setAppManagementOptions(
              allowPreinstalledUninstall:
                  status?.allowPreinstalledUninstall ?? false,
              autoRefreeze: v,
              expertMode: status?.expertModeEnabled ?? false,
            ),
          ),
          const Divider(),
          ZeloSwitchTile(
            title: l10n.settingsExpertModeToggle,
            value: status?.expertModeEnabled ?? false,
            onChanged: (v) => enhVm.setAppManagementOptions(
              allowPreinstalledUninstall:
                  status?.allowPreinstalledUninstall ?? false,
              autoRefreeze: status?.autoRefreezeEnabled ?? false,
              expertMode: v,
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.archive_outlined),
            title: Text(l10n.settingsExportLogsTitle),
            subtitle: Text(l10n.settingsExportLogsSub),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final now = DateTime.now().millisecondsSinceEpoch;
              final from = now - const Duration(days: 30).inMilliseconds;
              final res = await enhVm.exportLogsZip(fromMs: from, toMs: now);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(res.message)));
              }
            },
          ),
        ],
      ),
    );
  }
}
