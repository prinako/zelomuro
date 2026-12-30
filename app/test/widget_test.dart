import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelomuro/app.dart';
import 'package:zelomuro/core/settings/app_preferences_view_model.dart';
import 'package:zelomuro/core/theme/status_colors.dart';
import 'package:zelomuro/core/widgets/simulated_banner.dart';
import 'package:zelomuro/features/activity/presentation/activity_screen.dart';
import 'package:zelomuro/features/apps/presentation/apps_screen.dart';
import 'package:zelomuro/features/apps/presentation/apps_view_model.dart';
import 'package:zelomuro/features/dashboard/presentation/dashboard_screen.dart';
import 'package:zelomuro/features/firewall/presentation/firewall_screen.dart';
import 'package:zelomuro/features/settings/presentation/settings_screen.dart';

import 'helpers/fake_inventory_data_source.dart';

Widget _buildTestApp({
  ThemeMode themeMode = ThemeMode.dark,
  Locale? locale,
  bool showOnboarding = false,
  FakeInventoryDataSource? dataSource,
}) {
  final fake = dataSource ?? FakeInventoryDataSource();
  return ProviderScope(
    overrides: [
      inventoryDataSourceProvider.overrideWithValue(fake),
      appPreferencesProvider.overrideWith(
        () => _FixedPrefsViewModel(
          AppPreferences(themeMode: themeMode, locale: locale),
        ),
      ),
    ],
    child: ZelomuroApp(showOnboardingOnStart: showOnboarding),
  );
}

class _FixedPrefsViewModel extends AppPreferencesViewModel {
  _FixedPrefsViewModel(this._initial);

  final AppPreferences _initial;

  @override
  AppPreferences build() => _initial;
}

void main() {
  testWidgets('shell renders five destinations and switches tabs', (
    tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Apps'), findsOneWidget);
    expect(find.text('Firewall'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Apps'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Alpha Notes'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(AppsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Alpha Notes'), findsOneWidget);

    await tester.tap(find.text('Firewall'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('firewall_simulated_banner')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(FirewallScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('firewall_simulated_banner')), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity_simulated_banner')), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('About Zelomuro'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('About Zelomuro'), findsOneWidget);
  });

  testWidgets('protection hero never reports active protection or emerald', (
    tester,
  ) async {
    await tester.pumpWidget(_buildTestApp(themeMode: ThemeMode.dark));
    await tester.pumpAndSettle();

    final hero = find.byKey(const Key('dashboard_protection_hero'));
    expect(hero, findsOneWidget);
    expect(
      find.descendant(of: hero, matching: find.text('Protection unavailable')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: hero, matching: find.textContaining('Active')),
      findsNothing,
    );

    // Enable button must stay disabled.
    final button = tester.widget<FilledButton>(
      find.descendant(of: hero, matching: find.byType(FilledButton)),
    );
    expect(button.onPressed, isNull);

    // Hero background must not use protected/emerald container color.
    final heroMaterial = tester.widget<Material>(
      find.descendant(of: hero, matching: find.byType(Material)).first,
    );
    expect(heroMaterial.color, isNot(ZelomuroStatusColors.dark.protected));
    expect(
      heroMaterial.color,
      isNot(ZelomuroStatusColors.dark.protectedContainer),
    );
  });

  testWidgets('simulated banner is present on Dashboard, Firewall, Activity', (
    tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('dashboard_simulated_banner')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(DashboardScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byType(SimulatedBanner), findsAtLeastNWidgets(1));
    expect(find.byKey(const Key('dashboard_simulated_banner')), findsOneWidget);

    await tester.tap(find.text('Firewall'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('firewall_simulated_banner')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(FirewallScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('firewall_simulated_banner')), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('activity_simulated_banner')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ActivityScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('activity_simulated_banner')), findsOneWidget);
  });

  testWidgets('renders Brazilian Portuguese copy accurately', (tester) async {
    await tester.pumpWidget(
      _buildTestApp(locale: const Locale('pt', 'BR'), showOnboarding: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Seus dados. Suas regras.'), findsOneWidget);

    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Proteção indisponível'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  for (final locale in [const Locale('en'), const Locale('pt', 'BR')]) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'no overflow at 2.0x text scale (${locale.toLanguageTag()}, ${mode.name})',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final errors = <FlutterErrorDetails>[];
          final originalOnError = FlutterError.onError;
          FlutterError.onError = (details) {
            errors.add(details);
          };
          addTearDown(() => FlutterError.onError = originalOnError);

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
              child: _buildTestApp(themeMode: mode, locale: locale),
            ),
          );
          await tester.pumpAndSettle();

          final navLabels = locale.languageCode == 'pt'
              ? ['Início', 'Apps', 'Firewall', 'Atividade', 'Ajustes']
              : ['Dashboard', 'Apps', 'Firewall', 'Activity', 'Settings'];

          for (final label in navLabels) {
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
          }

          final overflowErrors = errors
              .where((e) => e.toString().contains('overflowed'))
              .toList();
          expect(overflowErrors, isEmpty, reason: overflowErrors.join('\n'));
        },
      );
    }
  }
}
