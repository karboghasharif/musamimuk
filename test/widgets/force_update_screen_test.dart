import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/data/repositories/app_version_repository.dart';
import 'package:musamimuk/presentation/force_update/force_update_screen.dart';

import '../helpers/widget_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ForceUpdateScreen shows message and update CTA', (tester) async {
    await pumpScreen(
      tester,
      builder: (_) => const ForceUpdateScreen(
        decision: AppVersionGateDecision(
          blocked: true,
          storeUrl: 'https://example.test/store',
          message: 'Please update Musamimuk',
          currentBuild: 30,
          minBuild: 34,
        ),
      ),
    );

    expect(find.byType(ForceUpdateScreen), findsOneWidget);
    expect(find.textContaining('Please update'), findsWidgets);
    await expectScreenMounted(tester, ForceUpdateScreen);
  });
}
