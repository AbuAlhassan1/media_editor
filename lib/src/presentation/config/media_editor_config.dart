import '../../domain/entities/media_editor_limits.dart';
import '../defaults/material_media_editor_components.dart';
import 'media_editor_components.dart';
import 'media_editor_strings.dart';
import 'media_editor_theme.dart';

/// Everything that sets up a `MediaEditor`: its colors and sizes, its texts,
/// the widgets it is built from and the limits of its export.
class MediaEditorConfig {
  /// Creates a config from your own theme, strings and components.
  const MediaEditorConfig({
    required this.theme,
    required this.strings,
    required this.components,
    this.scale = 1,
    this.limits = const MediaEditorLimits(),
  });

  /// A ready-made config: [MediaEditorTheme.dark], [MediaEditorStrings.english]
  /// and [MaterialMediaEditorComponents], all sized by [scale].
  MediaEditorConfig.material({
    double scale = 1,
    MediaEditorLimits limits = const MediaEditorLimits(),
  }) : this(
         theme: const MediaEditorTheme.dark(),
         strings: const MediaEditorStrings.english(),
         components: MaterialMediaEditorComponents(scale: scale),
         scale: scale,
         limits: limits,
       );

  /// The colors, text styles and sizes of the editor.
  final MediaEditorTheme theme;

  /// Every text the editor shows or reads out.
  final MediaEditorStrings strings;

  /// The buttons, icons, sheets and messages the editor is built from.
  final MediaEditorComponents components;

  /// The factor every fixed size of the editor is multiplied by, including
  /// the sizes in [theme]. Text styles are used as they are. Use 1 for
  /// logical pixels, or your app's design scale.
  final double scale;

  /// The longest video and the largest files the editor exports. Defaults to
  /// videos of at most 60 seconds and no size limit.
  final MediaEditorLimits limits;
}
