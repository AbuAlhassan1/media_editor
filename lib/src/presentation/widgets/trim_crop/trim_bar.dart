import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/media_edit.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_opacity.dart';
import 'trim_handle.dart';
import 'trim_playhead.dart';
import 'trim_strip.dart';

@internal
class TrimBar extends StatefulWidget {
  const TrimBar({super.key});

  static const double height = 48;

  @override
  State<TrimBar> createState() => _TrimBarState();
}

class _TrimBarState extends State<TrimBar> {
  bool _movesStart = true;

  @override
  Widget build(BuildContext context) {
    final MediaEditorState state = context.watch<MediaEditorBloc>().state;
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final Duration duration = state.media?.duration ?? Duration.zero;
    final MediaEdit edit = state.edit;
    if (duration <= Duration.zero) {
      return SizedBox(height: TrimBar.height * scale);
    }
    final Color dim = config.theme.shade.withValues(alpha: EditorOpacity.dim);
    final double handle = TrimHandle.width * scale;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth;
          final double startX =
              width * edit.trimStart.inMicroseconds / duration.inMicroseconds;
          final double endX =
              width * edit.trimEnd.inMicroseconds / duration.inMicroseconds;
          Duration at(double x) => duration * (x / width).clamp(0, 1);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (details) => _movesStart =
                (details.localPosition.dx - startX).abs() <
                (details.localPosition.dx - endX).abs(),
            onHorizontalDragUpdate: (details) => bloc.add(
              _movesStart
                  ? MediaEditorTrimStartChanged(at(details.localPosition.dx))
                  : MediaEditorTrimEndChanged(at(details.localPosition.dx)),
            ),
            child: SizedBox(
              height: TrimBar.height * scale,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: TrimStrip(frames: state.frames)),
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: startX,
                    child: ColoredBox(color: dim),
                  ),
                  PositionedDirectional(
                    start: endX,
                    end: 0,
                    top: 0,
                    bottom: 0,
                    child: ColoredBox(color: dim),
                  ),
                  PositionedDirectional(
                    start: startX,
                    top: 0,
                    bottom: 0,
                    width: endX - startX,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            config.theme.handleRadius * scale,
                          ),
                          border: Border.all(
                            color: config.theme.frame,
                            width: config.theme.frameWidth * scale,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: TrimPlayhead(duration: duration, width: width),
                  ),
                  PositionedDirectional(
                    start: startX - handle,
                    top: 0,
                    bottom: 0,
                    child: TrimHandle(
                      label: config.strings.trimStart,
                      value: edit.trimStart,
                      onChanged: (start) =>
                          bloc.add(MediaEditorTrimStartChanged(start)),
                    ),
                  ),
                  PositionedDirectional(
                    start: endX,
                    top: 0,
                    bottom: 0,
                    child: TrimHandle(
                      label: config.strings.trimEnd,
                      value: edit.trimEnd,
                      onChanged: (end) =>
                          bloc.add(MediaEditorTrimEndChanged(end)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
