import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/domain/entities/sticker_shape.dart';

void main() {
  test('the shapes follow the asked order and wrap back to the square', () {
    StickerShape shape = StickerShape.square;
    final List<StickerShape> seen = [shape];
    for (int step = 0; step < 5; step++) {
      shape = shape.next;
      seen.add(shape);
    }

    expect(seen, [
      StickerShape.square,
      StickerShape.roundedSquare,
      StickerShape.original,
      StickerShape.roundedOriginal,
      StickerShape.circle,
      StickerShape.square,
    ]);
  });

  test('only the original shapes keep the image aspect', () {
    expect(StickerShape.values.where((shape) => shape.keepsAspect), [
      StickerShape.original,
      StickerShape.roundedOriginal,
    ]);
  });
}
