import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/editor_text_color.dart';

@internal
abstract final class DarkMediaEditorPalette {
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF121212);
  static const Color blue = Color(0xFF2F6FED);
  static const Color sky = Color(0xFF4FC3F7);
  static const Color green = Color(0xFF2E7D32);
  static const Color amber = Color(0xFFFF8F00);
  static const Color red = Color(0xFFC62828);

  static const TextStyle title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle toolLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle pillLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle toolGlyph = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle status = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle layerText = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
  );

  static const double handleRadius = 4;
  static const double stripRadius = 12;
  static const double layerRadius = 16;
  static const double frameWidth = 2;
  static const double tapTarget = 48;
  static const double placeholderOpacity = 0.2;
  static const double trackOpacity = 0.4;
  static const double hintOpacity = 0.64;
  static const Duration resize = Duration(milliseconds: 250);

  static Color textColor(EditorTextColor color) => switch (color) {
    EditorTextColor.white => white,
    EditorTextColor.ink => ink,
    EditorTextColor.brand => blue,
    EditorTextColor.sky => sky,
    EditorTextColor.green => green,
    EditorTextColor.amber => amber,
    EditorTextColor.red => red,
  };
}
