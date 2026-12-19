import '../../domain/entities/media_aspect.dart';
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
    this.aspects = MediaAspect.values,
    this.fullScreenCrop = false,
  }) : assert(aspects.length > 0, 'aspects needs at least one aspect');

  /// A ready-made config: [MediaEditorTheme.dark], [MediaEditorStrings.english]
  /// and [MaterialMediaEditorComponents], all sized by [scale].
  MediaEditorConfig.material({
    double scale = 1,
    MediaEditorLimits limits = const MediaEditorLimits(),
    List<MediaAspect> aspects = MediaAspect.values,
    bool fullScreenCrop = false,
  }) : this(
         theme: const MediaEditorTheme.dark(),
         strings: const MediaEditorStrings.english(),
         components: MaterialMediaEditorComponents(scale: scale),
         scale: scale,
         limits: limits,
         aspects: aspects,
         fullScreenCrop: fullScreenCrop,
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

  /// The crop aspects offered on the trim and crop step, in order. The editor
  /// opens with the first one. With a single aspect, no aspect choice is
  /// shown. Defaults to every [MediaAspect].
  final List<MediaAspect> aspects;

  /// Whether the trim and crop step shows the media on the whole screen, with
  /// the crop frame, the title, the controls and Next over it, as the
  /// decorate step does. Defaults to false: the media sits between the title
  /// and the controls.
  final bool fullScreenCrop;
}
