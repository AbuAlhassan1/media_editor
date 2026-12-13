import 'package:meta/meta.dart';

@internal
enum StickerShape {
  square,
  roundedSquare,
  original,
  roundedOriginal,
  circle;

  StickerShape get next => values[(index + 1) % values.length];

  bool get isRounded =>
      this == StickerShape.roundedSquare ||
      this == StickerShape.roundedOriginal;

  bool get keepsAspect =>
      this == StickerShape.original || this == StickerShape.roundedOriginal;
}
