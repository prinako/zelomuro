import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelomuro/core/theme/dimens.dart';
import 'package:zelomuro/core/widgets/zelo_card.dart';
import 'package:zelomuro/features/monitor/domain/enhanced_models.dart';
import 'package:zelomuro/features/monitor/presentation/enhanced_view_model.dart';
import 'package:zelomuro/l10n/app_localizations.dart';

/// 4-mode Enhanced Monitoring connection setup wizard:
/// Wireless Debugging (recommended), Network Debugging, Shizuku, and Root.
class ConnectionSetupScreen extends ConsumerStatefulWidget {
  const ConnectionSetupScreen({super.key});

  @override
  ConsumerState<ConnectionSetupScreen> createState() =>
      _ConnectionSetupScreenState();
}

class _ConnectionSetupScreenState extends ConsumerState<ConnectionSetupScreen> {
  final _codeController = TextEditingController();
  final _portController = TextEditingController(text: '5555');

  @override
  void dispose() {
    _codeController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stateAsync = ref.watch(enhancedViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.connectionSetupTitle)),
      body: stateAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (state) {
          final status = state.status;
          final running = status.monitoringState == 'running';
          return ListView(
            padding: const EdgeInsets.all(ZelomuroSpacing.md),
            children: [
              ZeloCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.connectionIdentityLabel(status.executionIdentity),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: ZelomuroSpacing.xs),
                    Text(
                      'Rust Core: ${status.rustLoaded ? "Loaded" : "Unavailable"} · '
                      'Android 11+: ${status.enhancedSupported ? "Yes" : "No"}',
                    ),
                    const SizedBox(height: ZelomuroSpacing.sm),
                    FilledButton.icon(
                      onPressed: status.enhancedSupported
                          ? () async {
                              final res = await ref
                                  .read(enhancedViewModelProvider.notifier)
                                  .toggleMonitoring();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(res.message)),
                                );
                              }
                            }
                          : null,
                      icon: Icon(running ? Icons.stop : Icons.play_arrow),
                      label: Text(
                        running
                            ? l10n.monitorStopAction
                            : l10n.monitorStartAction,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ZelomuroSpacing.md),
              ...ConnectionBackend.values.map((method) {
                final selected = status.activeMethod == method;
                return Padding(
                  padding: const EdgeInsets.only(bottom: ZelomuroSpacing.sm),
                  child: ZeloCard(
                    child: InkWell(
                      onTap: () => ref
                          .read(enhancedViewModelProvider.notifier)
                          .setAccessMethod(method),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: selected
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                          const SizedBox(width: ZelomuroSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _methodTitle(method, l10n),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  _methodDesc(method, l10n),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: ZelomuroSpacing.sm),
              if (status.activeMethod == ConnectionBackend.wireless)
                ZeloCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.connectionWirelessPairingTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: ZelomuroSpacing.xs),
                      Text(l10n.connectionWirelessPairingHint),
                      const SizedBox(height: ZelomuroSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _codeController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              decoration: InputDecoration(
                                labelText: l10n.connectionPairingCodeLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: ZelomuroSpacing.sm),
                          FilledButton(
                            onPressed: () async {
                              final res = await ref
                                  .read(enhancedViewModelProvider.notifier)
                                  .submitPairingCode(_codeController.text);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(res.message)),
                                );
                              }
                            },
                            child: Text(l10n.connectionPairSubmit),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: () => ref
                            .read(enhancedViewModelProvider.notifier)
                            .startWirelessPairing(),
                        icon: const Icon(Icons.search),
                        label: Text(l10n.connectionDiscoverAction),
                      ),
                    ],
                  ),
                ),
              if (status.activeMethod == ConnectionBackend.network)
                ZeloCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.connectionNetworkPortWarning),
                      const SizedBox(height: ZelomuroSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _portController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: l10n.connectionPortLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: ZelomuroSpacing.sm),
                          FilledButton(
                            onPressed: () {
                              final port =
                                  int.tryParse(_portController.text) ?? 5555;
                              ref
                                  .read(enhancedViewModelProvider.notifier)
                                  .setNetworkAdbPort(port);
                            },
                            child: Text(l10n.connectionSavePort),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (status.activeMethod == ConnectionBackend.shizuku)
                ZeloCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shizuku: ${status.shizukuAlive ? "Running" : "Stopped"} · '
                        'Permission: ${status.shizukuGranted ? "Granted" : "Not granted"}',
                      ),
                      const SizedBox(height: ZelomuroSpacing.sm),
                      FilledButton(
                        onPressed: () => ref
                            .read(enhancedViewModelProvider.notifier)
                            .requestShizukuPermission(),
                        child: Text(l10n.connectionRequestShizuku),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _methodTitle(ConnectionBackend m, AppLocalizations l10n) =>
      switch (m) {
        ConnectionBackend.wireless => l10n.connMethodWireless,
        ConnectionBackend.network => l10n.connMethodNetwork,
        ConnectionBackend.shizuku => l10n.connMethodShizuku,
        ConnectionBackend.root => l10n.connMethodRoot,
      };

  String _methodDesc(ConnectionBackend m, AppLocalizations l10n) => switch (m) {
    ConnectionBackend.wireless => l10n.connMethodWirelessDesc,
    ConnectionBackend.network => l10n.connMethodNetworkDesc,
    ConnectionBackend.shizuku => l10n.connMethodShizukuDesc,
    ConnectionBackend.root => l10n.connMethodRootDesc,
  };
}
