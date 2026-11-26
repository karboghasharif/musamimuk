import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/presentation/add_new_screen/widgets/musami_app_color_picker.dart';

import '../helpers/widget_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('MusamiAppColorPickerPanel builds on phone viewport', (
    tester,
  ) async {
    Color? last;
    await pumpAppWidget(
      tester,
      surfaceSize: const Size(360, 640),
      child: Center(
        child: MusamiAppColorPickerPanel(
          pickerColor: Colors.teal,
          enableAlpha: true,
          onColorChanged: (c) => last = c,
        ),
      ),
    );

    expect(find.byType(MusamiAppColorPickerPanel), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Panel is interactive; last may stay null until user drags.
    expect(last, isNull);
  });
}
