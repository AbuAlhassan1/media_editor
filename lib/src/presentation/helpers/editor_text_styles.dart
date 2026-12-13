import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/editor_layer.dart';
import '../config/media_editor_theme.dart';
import 'editor_text_colors.dart';

@internal
abstract final class EditorTextStyles {
  static const double minFactor = 0.6;
  static const double maxFactor = 1.6;

  static double factor(double size) =>
      minFactor + (maxFactor - minFactor) * size.clamp(0, 1);

  static TextStyle of(MediaEditorTheme theme, TextLayer layer) {
    final TextStyle base = theme.layerText;
    return base.copyWith(
      fontSize: (base.fontSize ?? 0) * factor(layer.size),
      color: layer.filled
          ? EditorTextColors.onFill(theme, layer.color)
          : EditorTextColors.of(theme, layer.color),
    );
  }

  static Color? fillOf(MediaEditorTheme theme, TextLayer layer) =>
      layer.filled ? EditorTextColors.of(theme, layer.color) : null;
}
