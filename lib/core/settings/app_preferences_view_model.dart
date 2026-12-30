import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/storage/domain/entities/vault_models.dart';
import '../../features/storage/presentation/storage_view_model.dart';

/// Appearance and locale preferences synced with the encrypted vault (M4).
@immutable
class AppPreferences {
  const AppPreferences({this.themeMode = ThemeMode.system, this.locale});

  final ThemeMode themeMode;

  /// Null means follow the Android system locale.
  final Locale? locale;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool clearLocale = false,
  }) {
    return AppPreferences(
      themeMode: themeMode ?? this.themeMode,
      locale: clearLocale ? null : (locale ?? this.locale),
    );
  }
}

class AppPreferencesViewModel extends Notifier<AppPreferences> {
  @override
  AppPreferences build() {
    ref.listen<AsyncValue<StorageViewState>>(storageViewModelProvider, (
      prev,
      next,
    ) {
      final stored = next.asData?.value.prefs;
      if (stored == null) {
        return;
      }
      final mode = switch (stored.themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      final locale = switch (stored.localeCode) {
        'en' => const Locale('en'),
        'pt_BR' || 'pt' => const Locale('pt', 'BR'),
        _ => null,
      };
      if (state.themeMode != mode || state.locale != locale) {
        state = AppPreferences(themeMode: mode, locale: locale);
      }
    });
    return const AppPreferences();
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _persist(
      (p) => p.copyWith(
        themeMode: switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          ThemeMode.system => 'system',
        },
      ),
    );
  }

  void setLocale(Locale? locale) {
    if (locale == null) {
      state = state.copyWith(clearLocale: true);
      _persist((p) => p.copyWith(clearLocale: true));
    } else {
      state = state.copyWith(locale: locale);
      final code = locale.languageCode == 'pt' ? 'pt_BR' : locale.languageCode;
      _persist((p) => p.copyWith(localeCode: code));
    }
  }

  void resetLocal() {
    state = const AppPreferences();
  }

  void _persist(StoredPreferences Function(StoredPreferences) transform) {
    final storageState = ref.read(storageViewModelProvider).asData?.value;
    if (storageState == null) {
      return;
    }
    // Fire-and-forget encrypted vault save.
    ref
        .read(storageViewModelProvider.notifier)
        .updatePreferences(transform(storageState.prefs));
  }
}

final appPreferencesProvider =
    NotifierProvider<AppPreferencesViewModel, AppPreferences>(
      AppPreferencesViewModel.new,
    );
