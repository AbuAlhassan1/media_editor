import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

import '../../config/media_editor_config.dart';
import '../../config/media_editor_icon.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';

@internal
class EditorTool extends StatelessWidget {
  const EditorTool({
    required this.label,
    required this.onPressed,
    this.icon,
    this.text,
    this.selected = false,
    super.key,
  });

  static const double circleSize = 40;
  static const double iconSize = 20;
  static const double fillOpacity = 0.35;
  static const double iconOnlyFillOpacity = 0.55;
  static const double outlineOpacity = 0.3;
  static const double outlineWidth = 1;

  static double slopOf(MediaEditorConfig config) =>
      config.components.slopFor(circleSize * config.scale);

  final String label;
  final VoidCallback? onPressed;
  final MediaEditorIcon? icon;
  final String? text;

  /// Whether what the tool opens is shown; its circle gets a ring.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final MediaEditorIcon? glyph = icon;
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;

    return config.components.pressable(
      label: label,
      selected: selected,
      enabled: onPressed != null,
      onPressed: onPressed,
      shape: config.toolLabels ? const StadiumBorder() : const CircleBorder(),
      slop: EdgeInsets.symmetric(vertical: slopOf(config)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: EditorSpacing.s8 * scale,
        children: [
          if (config.toolLabels)
            Text(
              label,
              maxLines: 1,
              style: config.theme.toolLabel.copyWith(
                color: config.theme.onMedia,
              ),
            ),
          SizedBox.square(
            dimension: circleSize * scale,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: CircleBorder(
                  side: selected
                      ? BorderSide(
                          color: config.theme.frame,
                          width: config.theme.frameWidth * scale,
                        )
                      : config.toolLabels
                      ? BorderSide.none
                      : BorderSide(
                          color: config.theme.onMedia.withValues(
                            alpha: outlineOpacity,
                          ),
                          width: outlineWidth * scale,
                        ),
                ),
                color: config.theme.shade.withValues(
                  alpha: config.toolLabels ? fillOpacity : iconOnlyFillOpacity,
                ),
              ),
              child: Center(
                child: glyph != null
                    ? config.components.icon(
                        glyph,
                        size: iconSize,
                        color: config.theme.onMediaIcon,
                      )
                    : Text(
                        text ?? '',
                        maxLines: 1,
                        style: config.theme.toolGlyph.copyWith(
                          color: config.theme.onMedia,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
