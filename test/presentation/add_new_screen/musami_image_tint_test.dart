import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/presentation/add_new_screen/add_new_screen.dart';

void main() {
  group('musamiLayerUsesSilhouetteTint', () {
    test('recolors PNG Images and Logos with srcIn (cut-outs)', () {
      expect(
        musamiLayerUsesSilhouetteTint({'musamiLayerKind': 'png'}),
        isTrue,
      );
      expect(
        musamiLayerUsesSilhouetteTint({'musamiLayerKind': 'logo'}),
        isTrue,
      );
      expect(
        musamiLayerUsesSilhouetteTint({'musamiLayerKind': 'shape'}),
        isTrue,
      );
    });

    test('keeps photos / stickers on modulate path', () {
      expect(
        musamiLayerUsesSilhouetteTint({'musamiLayerKind': 'gallery'}),
        isFalse,
      );
      expect(
        musamiLayerUsesSilhouetteTint({'musamiLayerKind': 'sticker'}),
        isFalse,
      );
      expect(
        musamiLayerUsesSilhouetteTint({'musamiLayerKind': 'ai-image'}),
        isFalse,
      );
    });
  });

  group('musamiLayerImageTintAppliesFilterArgb', () {
    test('allows white for silhouette cut-outs', () {
      expect(
        musamiLayerImageTintAppliesFilterArgb(0xFFFFFFFF, allowWhite: true),
        isTrue,
      );
      expect(
        musamiLayerImageTintAppliesFilterArgb(0xFFFFFFFF, allowWhite: false),
        isFalse,
      );
    });
  });
}
