import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// In-memory appearance and locale preferences for milestone 1.
/// No preferences are persisted to disk in this slice.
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
  AppPreferences build() => const AppPreferences();

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setLocale(Locale? locale) {
    if (locale == null) {
      state = state.copyWith(clearLocale: true);
    } else {
      state = state.copyWith(locale: locale);
    }
  }
}

final appPreferencesProvider =
    NotifierProvider<AppPreferencesViewModel, AppPreferences>(
      AppPreferencesViewModel.new,
    );
