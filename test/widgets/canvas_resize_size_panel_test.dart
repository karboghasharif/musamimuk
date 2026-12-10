import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/presentation/add_new_screen/widgets/canvas_resize_size_panel.dart';

import '../helpers/widget_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CanvasResizeSizePanel builds on short phone without overflow', (
    tester,
  ) async {
    double? appliedW;
    double? appliedH;
    String? appliedUnit;

    await pumpAppWidget(
      tester,
      surfaceSize: const Size(360, 640),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: CanvasResizeSizePanel(
          editorWidthPx: 1080,
          editorHeightPx: 1920,
          maxWidthPx: 4000,
          maxHeightPx: 4000,
          initialUnit: 'px',
          onApply: (w, h, unit) {
            appliedW = w;
            appliedH = h;
            appliedUnit = unit;
          },
        ),
      ),
    );

    expect(find.byType(CanvasResizeSizePanel), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
    expect(tester.takeException(), isNull);
    expect(appliedW, isNull);
    expect(appliedH, isNull);
    expect(appliedUnit, isNull);
  });

  testWidgets('CanvasResizeSizePanel allows typing 900x900 without mid-keystroke clamp', (
    tester,
  ) async {
    double? appliedW;
    double? appliedH;

    await pumpAppWidget(
      tester,
      surfaceSize: const Size(360, 640),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: CanvasResizeSizePanel(
          editorWidthPx: 1080,
          editorHeightPx: 1080,
          maxWidthPx: 3253,
          maxHeightPx: 3253,
          initialUnit: 'px',
          onApply: (w, h, unit) {
            appliedW = w;
            appliedH = h;
          },
        ),
      ),
    );

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), '900');
    await tester.enterText(fields.at(1), '900');
    await tester.pump();

    final widthField = tester.widget<TextField>(fields.at(0));
    final heightField = tester.widget<TextField>(fields.at(1));
    expect(widthField.controller?.text, '900');
    expect(heightField.controller?.text, '900');

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(appliedW, 900);
    expect(appliedH, 900);
  });
}
