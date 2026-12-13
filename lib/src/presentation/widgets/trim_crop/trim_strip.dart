import '../../config/media_editor_scope.dart';

import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../config/media_editor_theme.dart';
import '../../helpers/editor_scale.dart';

import 'dart:typed_data';

@internal
class TrimStrip extends StatelessWidget {
  const TrimStrip({required this.frames, super.key});

  final List<Uint8List> frames;

  @override
  Widget build(BuildContext context) {
    final MediaEditorTheme theme = MediaEditorScope.of(context).config.theme;
    final double scale = EditorScale.of(context);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.stripRadius * scale),
        child: frames.isEmpty
            ? ColoredBox(
                color: theme.frame.withValues(alpha: theme.placeholderOpacity),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final Uint8List frame in frames)
                    Expanded(
                      child: Image.memory(
                        frame,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
