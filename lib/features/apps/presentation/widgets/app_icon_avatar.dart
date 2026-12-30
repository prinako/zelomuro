import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/dimens.dart';
import '../apps_view_model.dart';

/// Displays the Android app icon from the in-memory LRU cache with a calm fallback.
class AppIconAvatar extends ConsumerWidget {
  const AppIconAvatar({
    required this.packageName,
    required this.label,
    super.key,
    this.size = 40,
  });

  final String packageName;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iconAsync = ref.watch(appIconProvider(packageName));
    final scheme = Theme.of(context).colorScheme;
    final initial = label.trim().isNotEmpty
        ? label.trim().characters.first.toUpperCase()
        : '?';

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: ZelomuroRadii.row,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: iconAsync.when(
        data: (bytes) {
          if (bytes == null || bytes.isEmpty) {
            return Center(
              child: Text(
                initial,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            );
          }
          return Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => Center(
              child: Text(
                initial,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          );
        },
        loading: () => Center(
          child: Text(
            initial,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        error: (error, stackTrace) => Center(
          child: Icon(
            Icons.android_outlined,
            size: size * 0.55,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
