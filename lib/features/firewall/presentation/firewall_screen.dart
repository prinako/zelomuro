import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/coverage_notice.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/simulated_banner.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/unavailable_feature_card.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../core/widgets/zelo_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../../simulation/synthetic_firewall.dart';

class FirewallScreen extends StatelessWidget {
  const FirewallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final rules = kSimulatedFirewallRules.value;

    return Scaffold(
      appBar: ZeloTopBar(title: l10n.firewallTitle),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          UnavailableFeatureCard(
            icon: Icons.security_outlined,
            pillLabel: l10n.comingInMilestone2,
            title: l10n.firewallUnavailableTitle,
            body: l10n.firewallUnavailableBody,
            disabledActionLabel: l10n.dashboardEnableProtection,
            footnote: l10n.firewallRuleHint,
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          CoverageNotice(
            icon: Icons.warning_amber_outlined,
            title: l10n.firewallDisclosureTitle,
            text: l10n.firewallDisclosureBody,
          ),
          const SizedBox(height: ZelomuroSpacing.sectionGap),
          const SimulatedBanner(key: Key('firewall_simulated_banner')),
          const SizedBox(height: ZelomuroSpacing.lg),
          SectionHeader(
            title: l10n.firewallSampleRulesTitle,
            count: rules.length,
          ),
          const SizedBox(height: ZelomuroSpacing.sm),
          for (final rule in rules) ...[
            ZeloCard(
              padding: const EdgeInsets.all(ZelomuroSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(rule.appName, style: textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              rule.packageName,
                              style: ZelomuroTypography.mono(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: ZelomuroSpacing.sm),
                      StatusPill(
                        label: l10n.simulatedTag,
                        icon: Icons.science_outlined,
                        tone: StatusPillTone.simulated,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: ZelomuroSpacing.md),
                  Wrap(
                    spacing: ZelomuroSpacing.lg,
                    runSpacing: ZelomuroSpacing.sm,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: ZelomuroSpacing.xs),
                          Text(
                            l10n.firewallWifiLabel,
                            style: textTheme.bodySmall,
                          ),
                          const SizedBox(width: ZelomuroSpacing.xs),
                          Switch(value: rule.wifiAllowed, onChanged: null),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.signal_cellular_alt_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: ZelomuroSpacing.xs),
                          Text(
                            l10n.firewallMobileLabel,
                            style: textTheme.bodySmall,
                          ),
                          const SizedBox(width: ZelomuroSpacing.xs),
                          Switch(value: rule.mobileAllowed, onChanged: null),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: ZelomuroSpacing.sm),
          ],
          const SizedBox(height: ZelomuroSpacing.lg),
        ],
      ),
    );
  }
}
