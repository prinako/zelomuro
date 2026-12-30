import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/settings/app_preferences_view_model.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/shell/presentation/home_shell.dart';
import 'features/storage/presentation/storage_view_model.dart';
import 'l10n/app_localizations.dart';

class ZelomuroApp extends ConsumerStatefulWidget {
  const ZelomuroApp({super.key, this.showOnboardingOnStart = true});

  final bool showOnboardingOnStart;

  @override
  ConsumerState<ZelomuroApp> createState() => _ZelomuroAppState();
}

class _ZelomuroAppState extends ConsumerState<ZelomuroApp> {
  late bool _showOnboarding = widget.showOnboardingOnStart;
  bool _syncedVaultOnboarding = false;

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);

    ref.listen<AsyncValue<StorageViewState>>(storageViewModelProvider, (
      prev,
      next,
    ) {
      if (_syncedVaultOnboarding) {
        return;
      }
      final loaded = next.asData?.value;
      if (loaded != null) {
        _syncedVaultOnboarding = true;
        if (loaded.prefs.onboardingSeen && _showOnboarding) {
          setState(() => _showOnboarding = false);
        }
      }
    });

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appFullTitle,
      theme: ZelomuroTheme.light(),
      darkTheme: ZelomuroTheme.dark(),
      themeMode: prefs.themeMode,
      locale: prefs.locale,
      supportedLocales: const [Locale('en'), Locale('pt', 'BR')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: _showOnboarding
          ? OnboardingScreen(
              onFinished: () {
                setState(() => _showOnboarding = false);
                ref
                    .read(storageViewModelProvider.notifier)
                    .markOnboardingSeen();
              },
            )
          : const HomeShell(),
    );
  }
}
