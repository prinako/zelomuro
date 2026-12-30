import 'package:material_ui/material_ui.dart';

import '../theme/dimens.dart';
import 'badge.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    super.key,
    this.count,
    this.trailing,
  });

  final String title;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(child: Text(title, style: textTheme.titleMedium)),
              if (count != null) ...[
                const SizedBox(width: ZelomuroSpacing.sm),
                CountBadge(count: count!),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: ZelomuroSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}
