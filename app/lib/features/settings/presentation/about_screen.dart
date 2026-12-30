import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/zelo_card.dart';
import '../../../l10n/app_localizations.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String appVersion = '0.1.0+1';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(ZelomuroSpacing.pageMargin),
        children: [
          ZeloCard(
            child: Column(
              children: [
                const BrandMark(size: 64),
                const SizedBox(height: ZelomuroSpacing.md),
                Text(
                  l10n.appFullTitle,
                  style: textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: ZelomuroSpacing.xs),
                Text(
                  l10n.appTagline,
                  style: textTheme.titleMedium?.copyWith(color: scheme.primary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: ZelomuroSpacing.sm),
                Text(
                  l10n.aboutVersion(appVersion),
                  style: ZelomuroTypography.mono(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ZelomuroSpacing.md),
                Text(
                  l10n.aboutDescription,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          ZeloCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aboutReferenceSite,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ZelomuroSpacing.sm),
                Text(
                  l10n.aboutLicenseStatus,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZelomuroSpacing.md),
          OutlinedButton.icon(
            onPressed: () {
              showLicensePage(
                context: context,
                applicationName: l10n.appFullTitle,
                applicationVersion: appVersion,
                applicationIcon: const Padding(
                  padding: EdgeInsets.all(8),
                  child: BrandMark(size: 48),
                ),
              );
            },
            icon: const Icon(Icons.description_outlined, size: 18),
            label: Text(l10n.aboutLicenses),
          ),
        ],
      ),
    );
  }
}
