import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/editor_text_color.dart';
import '../config/media_editor_theme.dart';

@internal
abstract final class EditorTextColors {
  static Color of(MediaEditorTheme theme, EditorTextColor color) =>
      theme.textColor(color);

  static Color onFill(MediaEditorTheme theme, EditorTextColor color) =>
      color == EditorTextColor.white ? theme.onLightFill : theme.onMedia;
}
