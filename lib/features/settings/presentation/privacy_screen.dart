import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../apps/domain/entities/settings_launch_result.dart';
import '../../apps/presentation/apps_view_model.dart';

class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = [
      (Icons.cloud_off_outlined, l10n.privacyBodyNoCloud),
      (Icons.vpn_lock_outlined, l10n.privacyBodyNoNetworkM2),
      (Icons.enhanced_encryption_outlined, l10n.privacyBodyInMemoryM4),
      (Icons.visibility_off_outlined, l10n.privacyBodyLimits),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyTitle)),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          for (final item in items) ...[
            ZeloCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.$1,
                    size: 22,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: ZelomuroSpacing.md),
                  Expanded(
                    child: Text(
                      item.$2,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ZelomuroSpacing.sm),
          ],
          ZeloCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              key: const Key('privacy_policy_link_tile'),
              leading: Icon(
                Icons.policy_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: Text(l10n.privacyPolicyLinkTitle),
              subtitle: Text(l10n.privacyPolicyLinkSub),
              trailing: const Icon(Icons.open_in_new),
              onTap: () async {
                final result = await ref
                    .read(inventoryRepositoryProvider)
                    .openPrivacyPolicy();
                if (!context.mounted) {
                  return;
                }
                if (result != SettingsLaunchResult.opened) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.privacyPolicyOpenFailed)),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
