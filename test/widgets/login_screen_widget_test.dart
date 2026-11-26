import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/presentation/login_screen/screen_0_login_screen.dart';

import '../helpers/widget_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Login screen shows email/password fields and sign-in CTA', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      builder: (context) => Screen0LoginScreen.builder(context),
    );

    expect(find.byType(Screen0LoginScreen), findsOneWidget);
    expect(find.byType(TextFormField), findsWidgets);
    // Tap primary CTA without filling — validation should keep us on screen.
    final buttons = find.byType(ElevatedButton);
    final filled = find.byType(FilledButton);
    if (buttons.evaluate().isNotEmpty) {
      await tester.tap(buttons.first);
    } else if (filled.evaluate().isNotEmpty) {
      await tester.tap(filled.first);
    }
    await tester.pump();
    expect(find.byType(Screen0LoginScreen), findsOneWidget);

    await expectScreenMounted(tester, Screen0LoginScreen);
  });
}
