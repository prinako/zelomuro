import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelomuro/core/theme/dimens.dart';
import 'package:zelomuro/core/widgets/zelo_card.dart';
import 'package:zelomuro/features/monitor/domain/enhanced_models.dart';
import 'package:zelomuro/features/monitor/presentation/enhanced_view_model.dart';
import 'package:zelomuro/l10n/app_localizations.dart';

/// 25-capability Permissions Center across 4 groups (Common 12, Background 5, Special 6, System 2)
/// plus the Changed Apps ledger with per-app Undo.
class PermissionsCenterView extends ConsumerWidget {
  const PermissionsCenterView({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final asyncState = ref.watch(enhancedViewModelProvider);

    final body = asyncState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text(err.toString())),
      data: (state) {
        final grouped = <String, List<CapabilityDef>>{
          'common': [],
          'background': [],
          'special': [],
          'system': [],
        };
        for (final def in CapabilityDef.all25) {
          grouped[def.section]!.add(def);
        }

        final changedPkgs =
            state.ownedChanges.map((e) => e.pkg).toSet().toList()..sort();

        return ListView(
          padding: const EdgeInsets.all(ZelomuroSpacing.md),
          children: [
            if (changedPkgs.isNotEmpty) ...[
              Text(
                l10n.permChangedAppsTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: ZelomuroSpacing.xs),
              ZeloCard(
                child: Column(
                  children: changedPkgs.map((pkg) {
                    final count = state.ownedChanges
                        .where((c) => c.pkg == pkg)
                        .length;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history),
                      title: Text(pkg),
                      subtitle: Text(l10n.permChangedCount(count)),
                      trailing: TextButton(
                        onPressed: () async {
                          final ok = await _confirm(
                            context,
                            l10n.permUndoConfirmTitle,
                            l10n.permUndoConfirmBody(pkg, count),
                            l10n.permUndoAction,
                            l10n.actionCancel,
                          );
                          if (!ok) return;
                          final res = await ref
                              .read(enhancedViewModelProvider.notifier)
                              .undoAppChanges(pkg);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(res.message)),
                            );
                          }
                        },
                        child: Text(l10n.permUndoAction),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: ZelomuroSpacing.md),
            ],
            if (state.networkRestricted.isNotEmpty) ...[
              Text(
                l10n.permNetworkRestrictedTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: ZelomuroSpacing.xs),
              ZeloCard(
                child: Column(
                  children: state.networkRestricted
                      .map(
                        (pkg) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.wifi_off),
                          title: Text(pkg),
                          subtitle: Text(l10n.permChain3BlockedSubtitle),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: ZelomuroSpacing.md),
            ],
            _buildSection(
              context,
              l10n.permSectionCommon,
              grouped['common']!,
              state.capabilities,
              l10n,
            ),
            const SizedBox(height: ZelomuroSpacing.md),
            _buildSection(
              context,
              l10n.permSectionBackground,
              grouped['background']!,
              state.capabilities,
              l10n,
            ),
            const SizedBox(height: ZelomuroSpacing.md),
            _buildSection(
              context,
              l10n.permSectionSpecial,
              grouped['special']!,
              state.capabilities,
              l10n,
            ),
            const SizedBox(height: ZelomuroSpacing.md),
            _buildSection(
              context,
              l10n.permSectionSystem,
              grouped['system']!,
              state.capabilities,
              l10n,
            ),
          ],
        );
      },
    );

    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.permissionsCenterTitle)),
      body: body,
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    List<CapabilityDef> defs,
    Map<String, dynamic> capData,
    AppLocalizations l10n,
  ) {
    final opsMap = (capData['ops'] as Map<String, dynamic>?) ?? const {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: ZelomuroSpacing.xs),
        ZeloCard(
          child: Column(
            children: defs.map((def) {
              final count = _lookupCount(def.id, opsMap);
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  def.readOnly ? Icons.lock_outline : Icons.security_outlined,
                ),
                title: Text(_labelForCapability(def.id)),
                subtitle: Text(
                  def.readOnly
                      ? l10n.permSystemReadOnly
                      : l10n.permAppsAllowedCount(count),
                ),
                trailing: def.readOnly
                    ? const Chip(label: Text('RO'))
                    : Text('$count'),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  int _lookupCount(String id, Map<String, dynamic> opsMap) {
    final key = switch (id) {
      'clipboard' => 'READ_CLIPBOARD',
      'run_background' => 'RUN_ANY_IN_BACKGROUND',
      'exact_alarm' => 'SCHEDULE_EXACT_ALARM',
      'overlay' => 'SYSTEM_ALERT_WINDOW',
      'install_packages' => 'REQUEST_INSTALL_PACKAGES',
      'all_files' => 'MANAGE_EXTERNAL_STORAGE',
      'usage_stats' => 'GET_USAGE_STATS',
      'write_settings' => 'WRITE_SETTINGS',
      'full_screen_intent' => 'USE_FULL_SCREEN_INTENT',
      _ => '',
    };
    final list = opsMap[key];
    return list is List ? list.length : 0;
  }

  String _labelForCapability(String id) {
    return switch (id) {
      'location' => 'Location',
      'camera' => 'Camera',
      'microphone' => 'Microphone',
      'contacts' => 'Contacts',
      'photos' => 'Photos & Media',
      'phone' => 'Phone',
      'sms' => 'SMS',
      'calendar' => 'Calendar',
      'nearby_devices' => 'Nearby Devices',
      'notifications' => 'Notifications',
      'health' => 'Health',
      'clipboard' => 'Clipboard',
      'network' => 'Network Access',
      'run_background' => 'Run in Background',
      'battery_exemption' => 'Battery Exemption',
      'exact_alarm' => 'Exact Alarms',
      'boot_start' => 'Start at Boot',
      'overlay' => 'Display Over Apps',
      'install_packages' => 'Install Unknown Apps',
      'all_files' => 'All Files Access',
      'usage_stats' => 'Usage Access',
      'write_settings' => 'Modify System Settings',
      'full_screen_intent' => 'Full-Screen Intent',
      'accessibility' => 'Accessibility Services',
      'notification_listener' => 'Notification Access',
      _ => id,
    };
  }

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
    String okLabel,
    String cancelLabel,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(okLabel),
          ),
        ],
      ),
    );
    return result == true;
  }
}
