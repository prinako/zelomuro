import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/app_preferences_view_model.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_switch_tile.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/presentation/onboarding_screen.dart';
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
                  l10n.settingsInMemoryNote,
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
                child: Text(
                  l10n.settingsHistorySection,
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: ZelomuroSpacing.sm),
              StatusPill(
                label: l10n.unavailableTag,
                icon: Icons.schedule_outlined,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          ZeloCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ZeloSwitchTile(
                  title: l10n.settingsHistoryPause,
                  subtitle: l10n.settingsHistoryUnavailable,
                  value: true,
                  onChanged: null,
                ),
                const Divider(),
                ListTile(
                  enabled: false,
                  leading: const Icon(Icons.auto_delete_outlined),
                  title: Text(l10n.settingsHistoryExpiry),
                  subtitle: Text(l10n.settingsHistoryUnavailable),
                ),
                const Divider(),
                ListTile(
                  enabled: false,
                  leading: const Icon(Icons.delete_outline),
                  title: Text(l10n.settingsHistoryDelete),
                  subtitle: Text(l10n.settingsHistoryUnavailable),
                ),
              ],
            ),
          ),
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
