import 'package:flutter/painting.dart';

import '../../domain/entities/editor_text_color.dart';
import '../defaults/dark_media_editor_palette.dart';

/// The colors, text styles, sizes and motion of a `MediaEditor`.
///
/// Sizes are design units: the editor multiplies them by
/// `MediaEditorConfig.scale`. Text styles are used as they are.
class MediaEditorTheme {
  /// Creates a theme from your own values.
  const MediaEditorTheme({
    required this.shade,
    required this.onMedia,
    required this.onMediaIcon,
    required this.frame,
    required this.caret,
    required this.sheetLoader,
    required this.onLightFill,
    this.danger = defaultDanger,
    required this.textColor,
    required this.title,
    required this.toolLabel,
    required this.pillLabel,
    required this.toolGlyph,
    required this.status,
    required this.caption,
    required this.layerText,
    required this.handleRadius,
    required this.stripRadius,
    required this.layerRadius,
    required this.frameWidth,
    required this.tapTarget,
    required this.placeholderOpacity,
    required this.trackOpacity,
    required this.hintOpacity,
    required this.resize,
  });

  /// A ready-made dark theme: white text and frames over black.
  const MediaEditorTheme.dark()
    : this(
        shade: DarkMediaEditorPalette.black,
        onMedia: DarkMediaEditorPalette.white,
        onMediaIcon: DarkMediaEditorPalette.white,
        frame: DarkMediaEditorPalette.white,
        caret: DarkMediaEditorPalette.blue,
        sheetLoader: DarkMediaEditorPalette.blue,
        onLightFill: DarkMediaEditorPalette.ink,
        danger: defaultDanger,
        textColor: DarkMediaEditorPalette.textColor,
        title: DarkMediaEditorPalette.title,
        toolLabel: DarkMediaEditorPalette.toolLabel,
        pillLabel: DarkMediaEditorPalette.pillLabel,
        toolGlyph: DarkMediaEditorPalette.toolGlyph,
        status: DarkMediaEditorPalette.status,
        caption: DarkMediaEditorPalette.caption,
        layerText: DarkMediaEditorPalette.layerText,
        handleRadius: DarkMediaEditorPalette.handleRadius,
        stripRadius: DarkMediaEditorPalette.stripRadius,
        layerRadius: DarkMediaEditorPalette.layerRadius,
        frameWidth: DarkMediaEditorPalette.frameWidth,
        tapTarget: DarkMediaEditorPalette.tapTarget,
        placeholderOpacity: DarkMediaEditorPalette.placeholderOpacity,
        trackOpacity: DarkMediaEditorPalette.trackOpacity,
        hintOpacity: DarkMediaEditorPalette.hintOpacity,
        resize: DarkMediaEditorPalette.resize,
      );

  /// The red [danger] takes when a theme doesn't set it, also used by
  /// [MediaEditorTheme.dark].
  static const Color defaultDanger = Color(0xFFE5484D);

  /// The background behind the media, and the base of every dim layer.
  final Color shade;

  /// Text drawn over the media.
  final Color onMedia;

  /// Icons drawn over the media.
  final Color onMediaIcon;

  /// The crop frame, the trim handles, the playhead and the size slider.
  final Color frame;

  /// The text cursor while a text layer is typed.
  final Color caret;

  /// The loader in the sticker sheet.
  final Color sheetLoader;

  /// Text on a light filled text background.
  final Color onLightFill;

  /// The trash fill while a layer is held over it. Defaults to
  /// [defaultDanger].
  final Color danger;

  /// The color of each text color a user can pick.
  final Color Function(EditorTextColor color) textColor;

  /// The title of the trim and crop step.
  final TextStyle title;

  /// The labels next to the decorate tools.
  final TextStyle toolLabel;

  /// The label of the text background pill.
  final TextStyle pillLabel;

  /// The glyph inside the text tool.
  final TextStyle toolGlyph;

  /// The status line while exporting.
  final TextStyle status;

  /// Small texts such as the export percentage and the trim length.
  final TextStyle caption;

  /// The base style of a text layer. Its font size is scaled by the text
  /// size slider.
  final TextStyle layerText;

  /// The corner radius of the trim handles and the trim window.
  final double handleRadius;

  /// The corner radius of the frame strip and the text field.
  final double stripRadius;

  /// The corner radius of filled text layers and rounded stickers.
  final double layerRadius;

  /// The width of frames, the playhead and the cursor.
  final double frameWidth;

  /// The side of the trash target and the width of the text size slider's
  /// touch column.
  final double tapTarget;

  /// The opacity of the frame strip before its frames load.
  final double placeholderOpacity;

  /// The opacity of the text size slider's track.
  final double trackOpacity;

  /// The opacity of the hint in an empty text field.
  final double hintOpacity;

  /// How long a sticker takes to animate to its new shape, and the trash to
  /// change its fill.
  final Duration resize;
}
