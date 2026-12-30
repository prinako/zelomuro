import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../settings/app_preferences_view_model.dart';
import '../theme/dimens.dart';
import 'brand_mark.dart';

/// Branded top app bar matching Stitch DESIGN.md with theme/locale quick actions.
class ZeloTopBar extends ConsumerWidget implements PreferredSizeWidget {
  const ZeloTopBar({super.key, this.title, this.showBrand = true});

  final String? title;
  final bool showBrand;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final prefs = ref.watch(appPreferencesProvider);
    final notifier = ref.read(appPreferencesProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      toolbarHeight: 64,
      titleSpacing: ZelomuroSpacing.pageMargin,
      title: Row(
        children: [
          if (showBrand) ...[
            const BrandMark(size: 30),
            const SizedBox(width: ZelomuroSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title ?? l10n.appName,
                  style: textTheme.titleLarge,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  l10n.onDeviceBadge,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Semantics(
          button: true,
          label: l10n.settingsLanguage,
          child: TextButton(
            onPressed: () {
              final currentCode =
                  prefs.locale?.languageCode ??
                  Localizations.localeOf(context).languageCode;
              notifier.setLocale(
                currentCode == 'pt'
                    ? const Locale('en')
                    : const Locale('pt', 'BR'),
              );
            },
            style: TextButton.styleFrom(
              minimumSize: const Size(40, 40),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              (prefs.locale?.languageCode ??
                          Localizations.localeOf(context).languageCode) ==
                      'pt'
                  ? 'PT'
                  : 'EN',
              style: textTheme.labelMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: isDark ? l10n.settingsThemeLight : l10n.settingsThemeDark,
          onPressed: () {
            notifier.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
          },
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
