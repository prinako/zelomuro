import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelomuro/features/apps/presentation/apps_screen.dart';
import 'package:zelomuro/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('inventory loads real Android packages including Zelomuro', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Skip onboarding
    final skip = find.text('Skip');
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      await tester.pumpAndSettle(const Duration(seconds: 2));
    }

    // Switch to Apps tab
    await tester.tap(find.text('Apps'));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // Scroll to our own package (sorted alphabetically near the bottom)
    final appsScrollable = find
        .descendant(
          of: find.byType(AppsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('online.prinako.zelomuro'),
      300,
      scrollable: appsScrollable,
      maxScrolls: 60,
    );

    expect(find.text('online.prinako.zelomuro'), findsOneWidget);
    expect(find.byType(ListView), findsWidgets);
  });
}
