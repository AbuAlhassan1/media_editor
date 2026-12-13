import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../config/media_editor_config.dart';
import '../../config/media_editor_icon.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';
import 'editor_tool.dart';

@internal
class TrashTarget extends StatelessWidget {
  const TrashTarget({super.key});

  static const double iconSize = 24;

  @override
  Widget build(BuildContext context) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    return IgnorePointer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: EditorSpacing.s8 * scale,
        children: [
          SizedBox.square(
            dimension: config.theme.tapTarget * scale,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: const CircleBorder(),
                color: config.theme.shade.withValues(
                  alpha: EditorTool.fillOpacity,
                ),
              ),
              child: Center(
                child: config.components.icon(
                  MediaEditorIcon.trash,
                  size: iconSize,
                  color: config.theme.onMediaIcon,
                ),
              ),
            ),
          ),
          Text(
            config.strings.delete,
            style: config.theme.caption.copyWith(color: config.theme.onMedia),
          ),
        ],
      ),
    );
  }
}
