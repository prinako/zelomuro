import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelomuro/core/theme/dimens.dart';
import 'package:zelomuro/core/utils/format_bytes.dart';
import 'package:zelomuro/core/widgets/zelo_card.dart';
import 'package:zelomuro/features/monitor/presentation/enhanced_view_model.dart';
import 'package:zelomuro/l10n/app_localizations.dart';

/// Read-only App Profile + privileged management actions (with explicit confirmations).
class AppProfileScreen extends ConsumerStatefulWidget {
  const AppProfileScreen({super.key, required this.packageName});

  final String packageName;

  @override
  ConsumerState<AppProfileScreen> createState() => _AppProfileScreenState();
}

class _AppProfileScreenState extends ConsumerState<AppProfileScreen> {
  String _componentFilter = 'all'; // all | exported | boot | disabled

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(appProfileProvider(widget.packageName));
    final enhancedAsync = ref.watch(enhancedViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appProfileTitle)),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (profile) {
          if (profile == null) {
            return Center(child: Text(l10n.appProfileUnavailable));
          }
          final filteredComponents = profile.components.where((c) {
            return switch (_componentFilter) {
              'exported' => c.exported,
              'boot' => c.boot,
              'disabled' => !c.enabled,
              _ => true,
            };
          }).toList();

          final expert =
              enhancedAsync.asData?.value.status.expertModeEnabled ?? false;

          return ListView(
            padding: const EdgeInsets.all(ZelomuroSpacing.md),
            children: [
              ZeloCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.packageName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: ZelomuroSpacing.xs),
                    _kv(
                      'Version',
                      '${profile.versionName} (${profile.versionCode})',
                    ),
                    _kv('Source', profile.source),
                    _kv('Installer', profile.installer),
                    _kv(
                      'Min / Target SDK',
                      '${profile.minSdk} / ${profile.targetSdk}',
                    ),
                    _kv('APK Size', formatByteCount(profile.totalApkBytes)),
                    _kv('Splits', '${profile.splitCount}'),
                    if (profile.certSha256.isNotEmpty)
                      _kv('SHA-256', '${profile.certSha256.substring(0, 16)}…'),
                  ],
                ),
              ),
              const SizedBox(height: ZelomuroSpacing.md),
              ZeloCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.appManageControlsTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: ZelomuroSpacing.xs),
                    Wrap(
                      spacing: ZelomuroSpacing.xs,
                      runSpacing: ZelomuroSpacing.xs,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _runAction(
                            context,
                            'force_stop',
                            l10n.appActionForceStop,
                            false,
                          ),
                          icon: const Icon(Icons.stop_circle_outlined),
                          label: Text(l10n.appActionForceStop),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _runAction(
                            context,
                            'restrict_bg',
                            l10n.appActionRestrictBg,
                            false,
                          ),
                          icon: const Icon(Icons.battery_saver_outlined),
                          label: Text(l10n.appActionRestrictBg),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _runAction(
                            context,
                            'disable',
                            l10n.appActionDisable,
                            true,
                          ),
                          icon: const Icon(Icons.ac_unit),
                          label: Text(l10n.appActionDisable),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _runAction(
                            context,
                            'enable',
                            l10n.appActionEnable,
                            false,
                          ),
                          icon: const Icon(Icons.play_arrow_outlined),
                          label: Text(l10n.appActionEnable),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _runAction(
                            context,
                            'suspend',
                            l10n.appActionSuspend,
                            true,
                          ),
                          icon: const Icon(Icons.pause_circle_outline),
                          label: Text(l10n.appActionSuspend),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final res = await ref
                                .read(enhancedViewModelProvider.notifier)
                                .backupApp(widget.packageName);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.message)),
                              );
                            }
                          },
                          icon: const Icon(Icons.archive_outlined),
                          label: Text(l10n.appActionBackupApk),
                        ),
                        if (expert)
                          OutlinedButton.icon(
                            onPressed: () => _runAction(
                              context,
                              'uninstall',
                              l10n.appActionUninstall,
                              true,
                            ),
                            icon: const Icon(Icons.delete_outline),
                            label: Text(l10n.appActionUninstall),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (profile.sameSignerApps.isNotEmpty) ...[
                const SizedBox(height: ZelomuroSpacing.md),
                ZeloCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appSameSignerTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: ZelomuroSpacing.xs),
                      ...profile.sameSignerApps.map((p) => Text(p)),
                    ],
                  ),
                ),
              ],
              if (profile.nativeLibs.isNotEmpty) ...[
                const SizedBox(height: ZelomuroSpacing.md),
                ZeloCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appNativeLibsTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: ZelomuroSpacing.xs),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: profile.nativeLibs
                            .map((lib) => Chip(label: Text(lib)))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: ZelomuroSpacing.md),
              Text(
                l10n.appComponentsTitle(filteredComponents.length),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: ZelomuroSpacing.xs),
              Wrap(
                spacing: ZelomuroSpacing.xs,
                children: ['all', 'exported', 'boot', 'disabled'].map((f) {
                  return ChoiceChip(
                    label: Text(f.toUpperCase()),
                    selected: _componentFilter == f,
                    onSelected: (_) => setState(() => _componentFilter = f),
                  );
                }).toList(),
              ),
              const SizedBox(height: ZelomuroSpacing.xs),
              ZeloCard(
                child: Column(
                  children: filteredComponents.take(50).map((c) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(c.name.split('.').last),
                      subtitle: Text('${c.type} · exported=${c.exported}'),
                      trailing: Icon(
                        c.enabled ? Icons.check_circle_outline : Icons.block,
                        size: 18,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _runAction(
    BuildContext context,
    String action,
    String label,
    bool destructive,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: Text(
          destructive
              ? l10n.appConfirmDestructive(label, widget.packageName)
              : l10n.appConfirmAction(label, widget.packageName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final res = await ref
        .read(enhancedViewModelProvider.notifier)
        .managePackage(action: action, packageName: widget.packageName);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.message)));
    }
  }
}
