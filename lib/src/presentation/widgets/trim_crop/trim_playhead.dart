import '../../../services/video_playback.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../config/media_editor_scope.dart';
import '../../config/media_editor_theme.dart';
import '../../helpers/editor_scale.dart';

import 'dart:math' as math;

@internal
class TrimPlayhead extends StatelessWidget {
  const TrimPlayhead({required this.duration, required this.width, super.key});

  final Duration duration;
  final double width;

  @override
  Widget build(BuildContext context) {
    final VideoPlayback playback = context.read<VideoPlayback>();
    final MediaEditorTheme theme = MediaEditorScope.of(context).config.theme;
    final double scale = EditorScale.of(context);

    return IgnorePointer(
      child: ListenableBuilder(
        listenable: playback.changes,
        builder: (context, _) {
          final double at =
              playback.position.inMicroseconds /
              math.max(1, duration.inMicroseconds);
          return Stack(
            children: [
              PositionedDirectional(
                start: (at.clamp(0, 1) * width) - theme.frameWidth * scale / 2,
                top: 0,
                bottom: 0,
                width: theme.frameWidth * scale,
                child: ColoredBox(color: theme.frame),
              ),
            ],
          );
        },
      ),
    );
  }
}
