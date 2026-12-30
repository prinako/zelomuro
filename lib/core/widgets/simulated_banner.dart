import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/dimens.dart';
import '../theme/status_colors.dart';

/// Banner explicitly identifying synthetic prototype data.
class SimulatedBanner extends StatelessWidget {
  const SimulatedBanner({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = context.statusColors;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(ZelomuroSpacing.md),
        decoration: BoxDecoration(
          color: status.warningContainer,
          borderRadius: ZelomuroRadii.row,
          border: Border.all(color: status.warning.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.science_outlined,
              size: 18,
              color: status.onWarningContainer,
            ),
            const SizedBox(width: ZelomuroSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.simulatedBannerTitle,
                    style: textTheme.labelLarge?.copyWith(
                      color: status.onWarningContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message ?? l10n.simulatedBannerBody,
                    style: textTheme.bodySmall?.copyWith(
                      color: status.onWarningContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
