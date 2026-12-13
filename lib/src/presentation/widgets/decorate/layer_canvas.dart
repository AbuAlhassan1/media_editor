import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_layer.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import 'layer_item.dart';

@internal
class LayerCanvas extends StatelessWidget {
  const LayerCanvas({
    required this.canvasKey,
    required this.area,
    required this.onGrab,
    super.key,
  });

  final GlobalKey canvasKey;
  final Size area;
  final void Function(int layerId, int pointer) onGrab;

  @override
  Widget build(BuildContext context) {
    final (List<EditorLayer> layers, int? editing, bool dragging) = context
        .select<MediaEditorBloc, (List<EditorLayer>, int?, bool)>(
          (bloc) => (
            bloc.state.edit.layers,
            bloc.state.textDraft?.id,
            bloc.state.isDragging,
          ),
        );
    final TextDirection direction = Directionality.of(context);

    return RepaintBoundary(
      key: canvasKey,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: dragging ? Clip.none : Clip.hardEdge,
          children: [
            for (final EditorLayer layer in layers)
              if (layer.id != editing)
                LayerItem(
                  key: ValueKey<int>(layer.id),
                  layer: layer,
                  area: area,
                  textDirection: direction,
                  onGrab: onGrab,
                ),
          ],
        ),
      ),
    );
  }
}
