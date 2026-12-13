import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/media_canvas.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_scope.dart';
import '../editor_cropped_media.dart';
import 'layer_canvas.dart';

@internal
class DecorateCanvas extends StatelessWidget {
  const DecorateCanvas({
    required this.canvasKey,
    required this.onGrab,
    super.key,
  });

  final GlobalKey canvasKey;
  final void Function(int layerId, int pointer) onGrab;

  @override
  Widget build(BuildContext context) {
    final MediaEditorState state = context.watch<MediaEditorBloc>().state;
    final MediaCanvas canvas = state.edit.canvas(state.media!);
    final Color shade = MediaEditorScope.of(context).config.theme.shade;

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size area = applyBoxFit(
          BoxFit.contain,
          Size(canvas.width.toDouble(), canvas.height.toDouble()),
          constraints.biggest,
        ).destination;
        final double scale = area.width / canvas.width;
        final Size media = Size(
          canvas.mediaWidth * scale,
          canvas.mediaHeight * scale,
        );

        return Center(
          child: SizedBox.fromSize(
            size: area,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: state.isDragging ? Clip.none : Clip.hardEdge,
              children: [
                ColoredBox(color: shade),
                Center(
                  child: SizedBox.fromSize(
                    size: media,
                    child: EditorCroppedMedia(
                      input: state.input!,
                      edit: state.edit,
                      size: media,
                    ),
                  ),
                ),
                LayerCanvas(canvasKey: canvasKey, area: area, onGrab: onGrab),
              ],
            ),
          ),
        );
      },
    );
  }
}
