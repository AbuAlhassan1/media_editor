import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/media_edit.dart';
import '../../domain/entities/media_editor_input.dart';
import '../../domain/entities/media_info.dart';
import '../../services/video_playback.dart';
import '../bloc/media_editor/media_editor_bloc.dart';
import '../config/media_editor_scope.dart';
import 'media/video_preview.dart';

@internal
class EditorMedia extends StatelessWidget {
  const EditorMedia({required this.input, required this.edit, super.key});

  static const double fallbackAspect = 1;

  final MediaEditorInput input;
  final MediaEdit edit;

  @override
  Widget build(BuildContext context) {
    final Uint8List? cover = input.cover;
    final Color shade = MediaEditorScope.of(context).config.theme.shade;
    final (MediaInfo? media, bool busy) = context
        .select<MediaEditorBloc, (MediaInfo?, bool)>(
          (bloc) => (bloc.state.media, bloc.state.isBusy),
        );
    final Widget placeholder = cover == null
        ? ColoredBox(color: shade)
        : Image.memory(cover, fit: BoxFit.cover, gaplessPlayback: true);

    final List<double>? matrix = edit.filter.matrix;
    final Widget preview = RotatedBox(
      quarterTurns: edit.rotateTurns,
      child: input.isVideo
          ? Stack(
              fit: StackFit.expand,
              children: [
                placeholder,
                VideoPreview(
                  playback: context.read<VideoPlayback>(),
                  path: input.path,
                  start: edit.trimStart,
                  end: edit.trimEnd,
                  aspectRatio: media == null || media.height == 0
                      ? fallbackAspect
                      : media.width / media.height,
                  color: shade,
                  allowPlayback: !busy,
                ),
              ],
            )
          : Image.file(
              File(input.path),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              frameBuilder: (_, child, frame, wasSynchronouslyLoaded) =>
                  frame == null && !wasSynchronouslyLoaded
                  ? placeholder
                  : child,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );

    return ExcludeSemantics(
      child: matrix == null
          ? preview
          : ColorFiltered(
              colorFilter: ColorFilter.matrix(matrix),
              child: preview,
            ),
    );
  }
}
