import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelomuro/app.dart';
import 'package:zelomuro/core/settings/app_preferences_view_model.dart';
import 'package:zelomuro/core/theme/status_colors.dart';
import 'package:zelomuro/features/apps/presentation/apps_screen.dart';
import 'package:zelomuro/features/apps/presentation/apps_view_model.dart';
import 'package:zelomuro/features/firewall/data/pigeon/firewall_api.g.dart';
import 'package:zelomuro/features/firewall/presentation/firewall_screen.dart';
import 'package:zelomuro/features/firewall/presentation/firewall_view_model.dart';
import 'package:zelomuro/features/settings/presentation/settings_screen.dart';
import 'package:zelomuro/features/storage/presentation/storage_view_model.dart';

import 'helpers/fake_firewall_data_source.dart';
import 'helpers/fake_inventory_data_source.dart';
import 'helpers/fake_storage_data_source.dart';

Widget _buildTestApp({
  ThemeMode themeMode = ThemeMode.dark,
  Locale? locale,
  bool showOnboarding = false,
  FakeInventoryDataSource? inventoryDataSource,
  FakeFirewallDataSource? firewallDataSource,
  FakeStorageDataSource? storageDataSource,
}) {
  final fakeInv = inventoryDataSource ?? FakeInventoryDataSource();
  final fakeFw = firewallDataSource ?? FakeFirewallDataSource();
  final fakeSt = storageDataSource ?? FakeStorageDataSource();
  return ProviderScope(
    overrides: [
      inventoryDataSourceProvider.overrideWithValue(fakeInv),
      firewallDataSourceProvider.overrideWithValue(fakeFw),
      storageDataSourceProvider.overrideWithValue(fakeSt),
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
      find.text('Alpha Notes'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(FirewallScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Alpha Notes'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flow_log_toggle')), findsOneWidget);
    expect(find.byKey(const Key('activity_search_field')), findsOneWidget);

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

  testWidgets('protection hero uses emerald ONLY when VPN tunnel is active', (
    tester,
  ) async {
    final fw = FakeFirewallDataSource();
    await tester.pumpWidget(
      _buildTestApp(themeMode: ThemeMode.dark, firewallDataSource: fw),
    );
    await tester.pumpAndSettle();

    final hero = find.byKey(const Key('dashboard_protection_hero'));
    expect(hero, findsOneWidget);
    expect(
      find.descendant(of: hero, matching: find.text('Firewall off')),
      findsWidgets,
    );

    Material heroMaterial() => tester.widget<Material>(
      find.descendant(of: hero, matching: find.byType(Material)).first,
    );
    expect(
      heroMaterial().color,
      isNot(ZelomuroStatusColors.dark.protectedContainer),
    );

    // Tap Enable firewall -> consent dialog must appear first.
    await tester.tap(
      find.descendant(of: hero, matching: find.text('Enable firewall')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enable local VPN firewall?'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(fw.startCalls, 1);
    expect(heroMaterial().color, ZelomuroStatusColors.dark.protectedContainer);

    // Revoking VPN immediately removes emerald active state.
    fw.emitStatus(
      FirewallStatusSnapshot(
        state: VpnTunnelState.revoked,
        activeNetwork: NetworkTransport.none,
        bytesIn: 0,
        bytesOut: 0,
        bytesBlocked: 0,
        blockedCount: 0,
        allowedCount: 0,
        unidentifiedCount: 0,
        perAppAttributionSupported: true,
        loggingEnabled: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      heroMaterial().color,
      isNot(ZelomuroStatusColors.dark.protectedContainer),
    );
    expect(
      find.descendant(of: hero, matching: find.text('VPN permission revoked')),
      findsWidgets,
    );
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
    expect(find.text('Firewall desligado'), findsWidgets);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('Dashboard shows explainable tracker alert with allow undo', (
    tester,
  ) async {
    final fw = FakeFirewallDataSource();
    fw.blockedTrackerCount = 1;
    fw.alerts.add(
      TrackerAlertRecord(
        id: 'alert-1',
        timestampMs: 1_700_000_000_000,
        domain: 'ads.tracker.example',
        matchedRule: 'tracker.example',
        category: 'test_rule',
        attribution: FlowAttributionKind.app,
        packageName: 'example.alpha.notes',
        appLabel: 'Alpha Notes',
        sharedPackages: const [],
        overridden: false,
      ),
    );
    await tester.pumpWidget(_buildTestApp(firewallDataSource: fw));
    await tester.pumpAndSettle();

    final allowBtn = find.text('Allow domain');
    await tester.scrollUntilVisible(
      allowBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(allowBtn, findsOneWidget);

    await tester.tap(allowBtn);
    await tester.pumpAndSettle();
    expect(find.text('Re-block'), findsOneWidget);
  });

  testWidgets('Settings wipe all data requires confirmation and wipes vault', (
    tester,
  ) async {
    final st = FakeStorageDataSource();
    await tester.pumpWidget(_buildTestApp(storageDataSource: st));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final wipeTile = find.byKey(const Key('settings_wipe_all_tile'));
    await tester.scrollUntilVisible(
      wipeTile,
      250,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.drag(
      find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -160),
    );
    await tester.pumpAndSettle();

    await tester.tap(wipeTile);
    await tester.pumpAndSettle();
    expect(find.text('Delete all local data?'), findsOneWidget);

    await tester.tap(find.text('Delete everything'));
    await tester.pumpAndSettle();
    expect(st.wipeCalls, 1);
  });

  testWidgets(
    'shows unsupported API notice, disables per-app switches, and distinguishes traffic stats',
    (tester) async {
      final fw = FakeFirewallDataSource(
        initialStatus: FirewallStatusSnapshot(
          state: VpnTunnelState.active,
          activeSinceMs: 1_700_000_000_000,
          activeNetwork: NetworkTransport.wifi,
          bytesIn: 2048,
          bytesOut: 1024,
          bytesBlocked: 512,
          blockedCount: 2,
          allowedCount: 4,
          unidentifiedCount: 3,
          perAppAttributionSupported: false,
          loggingEnabled: false,
        ),
      );
      await tester.pumpWidget(_buildTestApp(firewallDataSource: fw));
      await tester.pumpAndSettle();

      final dashScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('dashboard_traffic_tile')),
        200,
        scrollable: dashScroll,
      );
      expect(find.text('Received 2.0 KB'), findsOneWidget);
      expect(find.textContaining('Forwarded 1.0 KB'), findsOneWidget);
      expect(find.textContaining('Blocked 512 B'), findsOneWidget);
      expect(find.textContaining('Attempted 1.5 KB'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('dashboard_unsupported_api_notice')),
        200,
        scrollable: dashScroll,
      );
      expect(
        find.byKey(const Key('dashboard_unsupported_api_notice')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('dashboard_unidentified_notice')),
        200,
        scrollable: dashScroll,
      );
      expect(
        find.byKey(const Key('dashboard_unidentified_notice')),
        findsOneWidget,
      );

      await tester.tap(find.text('Firewall'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('firewall_unsupported_api_notice')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Alpha Notes'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(FirewallScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final appSwitch = tester.widget<Switch>(
        find
            .descendant(
              of: find.byType(FirewallScreen),
              matching: find.byType(Switch),
            )
            .last,
      );
      expect(appSwitch.onChanged, isNull);
    },
  );

  testWidgets('Privacy screen shows online policy link and opens only on tap', (
    tester,
  ) async {
    final inv = FakeInventoryDataSource();
    await tester.pumpWidget(_buildTestApp(inventoryDataSource: inv));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final commitments = find.text('Privacy commitments');
    await tester.scrollUntilVisible(
      commitments,
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(commitments);
    await tester.pumpAndSettle();

    final policyTile = find.byKey(const Key('privacy_policy_link_tile'));
    await tester.ensureVisible(policyTile);
    await tester.pumpAndSettle();
    expect(inv.openPrivacyPolicyCalls, 0);

    await tester.tap(policyTile);
    await tester.pumpAndSettle();
    expect(inv.openPrivacyPolicyCalls, 1);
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
