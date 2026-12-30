import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimens.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/app_localizations.dart';

/// Skippable 3-page introduction shown on cold start (in-memory milestone)
/// and replayable from Settings.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.onFinished, super.key});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_pageIndex < 2) {
      _controller.nextPage(
        duration: ZelomuroMotion.surfaceEnter,
        curve: ZelomuroMotion.enterCurve,
      );
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final pages = [
      (
        icon: Icons.apps_outlined,
        title: l10n.onboardingTitle1,
        body: l10n.onboardingBody1,
      ),
      (
        icon: Icons.offline_pin_outlined,
        title: l10n.onboardingTitle2,
        body: l10n.onboardingBody2,
      ),
      (
        icon: Icons.visibility_outlined,
        title: l10n.onboardingTitle3,
        body: l10n.onboardingBody3,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ZelomuroSpacing.pageMargin,
                vertical: ZelomuroSpacing.sm,
              ),
              child: Row(
                children: [
                  const BrandMark(size: 28),
                  const SizedBox(width: ZelomuroSpacing.sm),
                  Expanded(
                    child: Text(l10n.appName, style: textTheme.titleMedium),
                  ),
                  TextButton(
                    onPressed: widget.onFinished,
                    child: Text(l10n.actionSkip),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(ZelomuroSpacing.xl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: ZelomuroSpacing.xl),
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(
                              ZelomuroRadii.xl,
                            ),
                          ),
                          child: Icon(
                            page.icon,
                            size: 36,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: ZelomuroSpacing.xl),
                        Text(
                          page.title,
                          style: textTheme.displayMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: ZelomuroSpacing.md),
                        Text(
                          page.body,
                          style: textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: ZelomuroSpacing.xl),
                        Text(
                          l10n.appTagline,
                          style: textTheme.labelLarge?.copyWith(
                            color: scheme.primary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(ZelomuroSpacing.xl),
              child: Column(
                children: [
                  Semantics(
                    label: l10n.onboardingStepSemantics(
                      _pageIndex + 1,
                      pages.length,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < pages.length; i++)
                          AnimatedContainer(
                            duration: ZelomuroMotion.stateChange,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: i == _pageIndex ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _pageIndex
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                              borderRadius: ZelomuroRadii.pill,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: ZelomuroSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _next,
                      child: Text(
                        _pageIndex == pages.length - 1
                            ? l10n.actionGetStarted
                            : l10n.actionNext,
                      ),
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
