import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/widgets/custom_elevated_button.dart';
import 'package:musamimuk/widgets/custom_floating_button.dart';
import 'package:musamimuk/widgets/custom_icon_button.dart';
import 'package:musamimuk/widgets/custom_outlined_button.dart';
import 'package:musamimuk/widgets/custom_search_view.dart';
import 'package:musamimuk/widgets/custom_text_form_field.dart';
import 'package:musamimuk/widgets/google_brand_logo.dart';

import '../helpers/widget_test_harness.dart';

/// Smoke coverage for shared `lib/widgets/*` building blocks.
///
/// Full screen flows (login, print, contests, …) need network/session mocks and
/// stay in their feature test files — this suite guarantees each reusable
/// control mounts on a phone viewport without layout exceptions.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CustomElevatedButton builds and taps', (tester) async {
    var tapped = false;
    await pumpAppWidget(
      tester,
      child: CustomElevatedButton(
        text: 'Continue',
        height: 48,
        width: 200,
        onPressed: () => tapped = true,
      ),
    );
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomOutlinedButton builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: CustomOutlinedButton(
        text: 'Cancel',
        height: 48,
        width: 200,
        onPressed: () {},
      ),
    );
    expect(find.text('Cancel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomIconButton builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: CustomIconButton(
        height: 40,
        width: 40,
        child: const Icon(Icons.close),
        onTap: () {},
      ),
    );
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomTextFormField builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: CustomTextFormField(hintText: 'Email'),
      ),
    );
    expect(find.byType(TextFormField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomSearchView builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: CustomSearchView(hintText: 'Search'),
      ),
    );
    expect(find.byType(TextFormField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomFloatingButton builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: CustomFloatingButton(
        child: const Icon(Icons.add),
        onTap: () {},
      ),
    );
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GoogleBrandLogo builds', (tester) async {
    await pumpAppWidget(tester, child: const GoogleBrandLogo(size: 24));
    expect(find.byType(GoogleBrandLogo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
