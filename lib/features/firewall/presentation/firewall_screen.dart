import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../apps/domain/entities/installed_app.dart';
import '../../apps/presentation/apps_view_model.dart';
import '../../apps/presentation/widgets/app_icon_avatar.dart';
import '../../monitor/domain/enhanced_models.dart';
import '../../monitor/presentation/enhanced_view_model.dart';
import '../domain/entities/firewall_models.dart';
import 'firewall_view_model.dart';
import 'widgets/firewall_consent_dialog.dart';

class FirewallScreen extends ConsumerStatefulWidget {
  const FirewallScreen({super.key});

  @override
  ConsumerState<FirewallScreen> createState() => _FirewallScreenState();
}

class _FirewallScreenState extends ConsumerState<FirewallScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final appsAsync = ref.watch(appsViewModelProvider);
    final fwAsync = ref.watch(firewallViewModelProvider);
    final fwVm = ref.read(firewallViewModelProvider.notifier);

    final fwState = fwAsync.asData?.value ?? const FirewallViewState();
    final isActive = fwState.status.isActive;
    final isBusy =
        fwState.status.state == FirewallTunnelState.starting ||
        fwState.status.state == FirewallTunnelState.stopping;

    final query = fwState.searchQuery.trim().toLowerCase();
    final inventoryApps = appsAsync.asData?.value.inventory.apps ?? const [];
    final filteredApps = inventoryApps.where((app) {
      if (app.packageName == 'online.prinako.zelomuro') {
        return false;
      }
      if (!fwState.showSystemApps && app.isSystem) {
        return false;
      }
      if (query.isNotEmpty) {
        return app.label.toLowerCase().contains(query) ||
            app.packageName.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    final statusPillLabel = switch (fwState.status.state) {
      FirewallTunnelState.active => l10n.fwStateActive,
      FirewallTunnelState.starting => l10n.fwStateStarting,
      FirewallTunnelState.stopping => l10n.fwStateStopping,
      FirewallTunnelState.revoked => l10n.fwStateRevoked,
      FirewallTunnelState.error => l10n.fwStateError,
      FirewallTunnelState.stopped => l10n.fwStateStopped,
    };

    final statusTone = switch (fwState.status.state) {
      FirewallTunnelState.active => StatusPillTone.protected,
      FirewallTunnelState.revoked ||
      FirewallTunnelState.error => StatusPillTone.warning,
      FirewallTunnelState.starting => StatusPillTone.primary,
      _ => StatusPillTone.neutral,
    };

    return Scaffold(
      appBar: ZeloTopBar(title: l10n.firewallTitle),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          ZeloCard(
            variant: ZeloCardVariant.action,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusPill(
                  label: statusPillLabel,
                  icon: isActive
                      ? Icons.verified_user_outlined
                      : Icons.shield_outlined,
                  tone: statusTone,
                  compact: true,
                ),
                const SizedBox(height: ZelomuroSpacing.sm),
                Text(
                  l10n.fwActiveRulesCount(fwState.blockedRuleCount),
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: ZelomuroSpacing.xs),
                Text(
                  l10n.fwSelfExcludedNote,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ZelomuroSpacing.md),
                if (isActive)
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : fwVm.stopFirewall,
                    icon: const Icon(Icons.stop_circle_outlined, size: 18),
                    label: Text(l10n.fwStopAction),
                  )
                else
                  FilledButton.icon(
                    onPressed: isBusy
                        ? null
                        : () async {
                            final ok = await showFirewallConsentDialog(context);
                            if (!ok || !context.mounted) {
                              return;
                            }
                            final outcome = await fwVm.startFirewall();
                            if (!context.mounted) {
                              return;
                            }
                            if (outcome ==
                                FirewallStartOutcome.permissionDenied) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(l10n.fwPermissionDenied),
                                ),
                              );
                            } else if (outcome == FirewallStartOutcome.failed) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.fwStartFailed)),
                              );
                            }
                          },
                    icon: const Icon(Icons.play_arrow_outlined, size: 18),
                    label: Text(l10n.fwStartAction),
                  ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          if (!fwState.status.perAppAttributionSupported) ...[
            CoverageNotice(
              key: const Key('firewall_unsupported_api_notice'),
              icon: Icons.lock_outline,
              title: l10n.fwUnsupportedApiTitle,
              text: l10n.fwUnsupportedApiBody,
            ),
            const SizedBox(height: ZelomuroSpacing.sm),
          ],
          CoverageNotice(
            icon: Icons.warning_amber_outlined,
            title: l10n.firewallDisclosureTitle,
            text: l10n.firewallDisclosureBody,
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          CoverageNotice(
            icon: Icons.enhanced_encryption_outlined,
            text: l10n.fwRulesPersistedNote,
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          const _VpnModeAndDnsCard(),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          SectionHeader(title: l10n.fwRulesTitle, count: filteredApps.length),
          const SizedBox(height: ZelomuroSpacing.sm),
          TextField(
            controller: _searchController,
            onChanged: fwVm.setSearchQuery,
            decoration: InputDecoration(
              hintText: l10n.appsSearchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: fwState.searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: l10n.actionClearSearch,
                      onPressed: () {
                        _searchController.clear();
                        fwVm.setSearchQuery('');
                      },
                      icon: const Icon(Icons.close),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          Row(
            children: [
              Switch(
                value: fwState.showSystemApps,
                onChanged: fwVm.setShowSystemApps,
              ),
              const SizedBox(width: ZelomuroSpacing.xs),
              Flexible(
                child: Text(l10n.appsShowSystem, style: textTheme.bodyMedium),
              ),
            ],
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          if (appsAsync.isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(ZelomuroSpacing.xl),
                child: CircularProgressIndicator(),
              ),
            )
          else if (filteredApps.isEmpty)
            EmptyState(icon: Icons.apps_outlined, title: l10n.appsEmpty)
          else
            for (final app in filteredApps) ...[
              _FirewallAppRuleTile(
                app: app,
                allowed: !fwState.isBlocked(app.packageName),
                onChanged: fwState.status.perAppAttributionSupported
                    ? (allow) =>
                          fwVm.setAppAllowed(app.packageName, allow: allow)
                    : null,
              ),
              const SizedBox(height: ZelomuroSpacing.sm),
            ],
          const SizedBox(height: ZelomuroSpacing.lg),
        ],
      ),
    );
  }
}

class _FirewallAppRuleTile extends StatelessWidget {
  const _FirewallAppRuleTile({
    required this.app,
    required this.allowed,
    required this.onChanged,
  });

  final InstalledApp app;
  final bool allowed;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ZeloCard(
      padding: const EdgeInsets.all(ZelomuroSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppIconAvatar(packageName: app.packageName, label: app.label),
          const SizedBox(width: ZelomuroSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.label, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  app.packageName,
                  style: ZelomuroTypography.mono(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ZelomuroSpacing.xs),
                StatusPill(
                  label: allowed ? l10n.fwRuleAllowed : l10n.fwRuleBlocked,
                  icon: allowed
                      ? Icons.check_circle_outline
                      : Icons.block_outlined,
                  tone: allowed
                      ? StatusPillTone.neutral
                      : StatusPillTone.danger,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(width: ZelomuroSpacing.sm),
          Semantics(
            label: l10n.fwRuleToggleTooltip(app.label),
            child: Switch(value: allowed, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}

class _VpnModeAndDnsCard extends ConsumerWidget {
  const _VpnModeAndDnsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final enhAsync = ref.watch(enhancedViewModelProvider);
    final enhVm = ref.read(enhancedViewModelProvider.notifier);

    return enhAsync.maybeWhen(
      orElse: () => const SizedBox.shrink(),
      data: (state) {
        final mode = state.status.vpnMode;
        final dnsEnabled = state.status.dnsLoggingEnabled;
        return ZeloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.fwVpnModeTitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: ZelomuroSpacing.xs),
              Wrap(
                spacing: ZelomuroSpacing.xs,
                children: [
                  ChoiceChip(
                    label: Text(l10n.fwVpnModeFull),
                    selected: mode == EnhancedVpnMode.fullFirewall,
                    onSelected: (_) => enhVm.setVpnMode(
                      mode: EnhancedVpnMode.fullFirewall,
                      dnsLoggingEnabled: dnsEnabled,
                    ),
                  ),
                  ChoiceChip(
                    label: Text(l10n.fwVpnModeDnsOnly),
                    selected: mode == EnhancedVpnMode.dnsOnly,
                    onSelected: (_) => enhVm.setVpnMode(
                      mode: EnhancedVpnMode.dnsOnly,
                      dnsLoggingEnabled: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ZelomuroSpacing.xs),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.fwDnsLoggingToggle),
                subtitle: Text(l10n.fwDnsLoggingSub),
                value: dnsEnabled,
                onChanged: (v) =>
                    enhVm.setVpnMode(mode: mode, dnsLoggingEnabled: v),
              ),
              if (dnsEnabled) ...[
                const Divider(),
                if (state.dnsLogs.isEmpty)
                  Text(
                    l10n.fwDnsLogEmpty,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  ...state.dnsLogs
                      .take(5)
                      .map(
                        (d) => Text(
                          '${d.domain} (${d.packageName ?? "uid:${d.uid}"})',
                          style: ZelomuroTypography.mono(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ).copyWith(fontSize: 11),
                        ),
                      ),
              ],
            ],
          ),
        );
      },
    );
  }
}
