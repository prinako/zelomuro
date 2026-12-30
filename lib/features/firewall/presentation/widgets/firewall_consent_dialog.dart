import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/dimens.dart';
import '../../../../l10n/app_localizations.dart';

/// Explicit consent dialog shown before triggering Android's VpnService dialog.
Future<bool> showFirewallConsentDialog(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.security_outlined),
      title: Text(l10n.fwConsentTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.fwConsentBody1),
            const SizedBox(height: ZelomuroSpacing.md),
            Text(l10n.fwConsentBody2),
            const SizedBox(height: ZelomuroSpacing.md),
            Text(l10n.fwConsentBody3),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.fwConsentConfirm),
        ),
      ],
    ),
  );
  return result == true;
}
