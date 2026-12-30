import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';
import '../theme/status_colors.dart';

class ErrorState extends StatelessWidget {
  const ErrorState({
    required this.title,
    required this.body,
    super.key,
    this.retryLabel,
    this.onRetry,
  });

  final String title;
  final String body;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(ZelomuroSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: status.dangerContainer,
                borderRadius: ZelomuroRadii.row,
              ),
              child: Icon(
                Icons.error_outline,
                size: 24,
                color: status.onDangerContainer,
              ),
            ),
            const SizedBox(height: ZelomuroSpacing.md),
            Text(
              title,
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: ZelomuroSpacing.sm),
            Text(
              body,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (retryLabel != null && onRetry != null) ...[
              const SizedBox(height: ZelomuroSpacing.lg),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(retryLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
