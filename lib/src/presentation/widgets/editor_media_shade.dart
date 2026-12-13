import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../config/media_editor_scope.dart';
import '../helpers/editor_scale.dart';

@internal
class EditorMediaShade extends StatelessWidget {
  const EditorMediaShade({super.key});

  static const double topOpacity = 0.55;
  static const double topHeight = 200;
  static const double bottomOpacity = 0.6;
  static const double bottomHeight = 220;

  @override
  Widget build(BuildContext context) {
    final Color shade = MediaEditorScope.of(context).config.theme.shade;
    final double scale = EditorScale.of(context);
    return IgnorePointer(
      child: Stack(
        children: [
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            height: topHeight * scale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topCenter,
                  end: AlignmentDirectional.bottomCenter,
                  colors: [
                    shade.withValues(alpha: topOpacity),
                    shade.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            height: bottomHeight * scale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topCenter,
                  end: AlignmentDirectional.bottomCenter,
                  colors: [
                    shade.withValues(alpha: 0),
                    shade.withValues(alpha: bottomOpacity),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
