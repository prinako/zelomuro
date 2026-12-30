import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../activity/presentation/activity_screen.dart';
import '../../apps/presentation/apps_screen.dart';
import '../../apps/presentation/apps_view_model.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../firewall/presentation/firewall_screen.dart';
import '../../history/presentation/history_view_model.dart';
import '../../settings/presentation/settings_screen.dart';
import 'shell_view_model.dart';

/// Five-destination Material 3 bottom navigation shell matching Stitch DESIGN.md.
/// Also owns the [AppLifecycleListener] to refresh app inventory on resume.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        // Fire-and-forget refresh only if user returned from Android Settings.
        ref.read(appsViewModelProvider.notifier).onAppResumed();
        // Enforce history retention expiry after inactivity.
        ref.read(historyViewModelProvider.notifier).pruneNow();
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activeTab = ref.watch(shellViewModelProvider);
    final shellVm = ref.read(shellViewModelProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: IndexedStack(
        index: activeTab.index,
        children: const [
          DashboardScreen(),
          AppsScreen(),
          FirewallScreen(),
          ActivityScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: activeTab.index,
          onDestinationSelected: (index) =>
              shellVm.selectTab(ShellTab.values[index]),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.shield_outlined),
              selectedIcon: const Icon(Icons.shield),
              label: l10n.navDashboard,
            ),
            NavigationDestination(
              icon: const Icon(Icons.apps_outlined),
              selectedIcon: const Icon(Icons.apps),
              label: l10n.navApps,
            ),
            NavigationDestination(
              icon: const Icon(Icons.security_outlined),
              selectedIcon: const Icon(Icons.security),
              label: l10n.navFirewall,
            ),
            NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: const Icon(Icons.insights),
              label: l10n.navActivity,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: l10n.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}
