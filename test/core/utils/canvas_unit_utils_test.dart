import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/canvas_unit_utils.dart';

void main() {
  group('CanvasUnitUtils', () {
    test('supports known units', () {
      for (final u in CanvasUnitUtils.units) {
        expect(CanvasUnitUtils.isSupported(u), isTrue);
      }
      expect(CanvasUnitUtils.isSupported('pt'), isFalse);
    });

    test('px round-trips', () {
      expect(CanvasUnitUtils.toPixels(100, 'px'), 100);
      expect(CanvasUnitUtils.fromPixels(100, 'px'), 100);
    });

    test('inches convert at 96 DPI', () {
      expect(CanvasUnitUtils.toPixels(1, 'in'), 96);
      expect(CanvasUnitUtils.fromPixels(96, 'in'), 1);
    });

    test('cm / mm conversions', () {
      expect(CanvasUnitUtils.toPixels(2.54, 'cm'), closeTo(96, 0.01));
      expect(CanvasUnitUtils.toPixels(25.4, 'mm'), closeTo(96, 0.01));
    });

    test('clamps sub-pixel to 1', () {
      expect(CanvasUnitUtils.toPixels(0, 'px'), 1);
    });

    test('formatValue respects decimal places', () {
      expect(CanvasUnitUtils.formatValue(10.4, 'px'), '10');
      expect(CanvasUnitUtils.formatValue(1.234, 'in'), '1.23');
      expect(CanvasUnitUtils.formatValue(1.26, 'cm'), '1.3');
    });
  });

  group('CanvasUnitDimensions', () {
    test('switches display unit without losing pixels', () {
      final dims = CanvasUnitDimensions(widthPx: 96, heightPx: 192, unit: 'px');
      dims.unit = 'in';
      expect(dims.widthDisplay, 1);
      expect(dims.heightDisplay, 2);
      dims.setDisplaySize(2, 3);
      expect(dims.widthPx, 192);
      expect(dims.heightPx, 288);
    });
  });
}
