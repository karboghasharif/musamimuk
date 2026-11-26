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
}
