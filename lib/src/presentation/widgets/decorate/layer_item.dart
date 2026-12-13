import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_layer.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_scope.dart';
import 'sticker_layer_view.dart';
import 'text_layer_view.dart';

@internal
class LayerItem extends StatelessWidget {
  const LayerItem({
    required this.layer,
    required this.area,
    required this.textDirection,
    required this.onGrab,
    super.key,
  });

  final EditorLayer layer;
  final Size area;
  final TextDirection textDirection;
  final void Function(int layerId, int pointer) onGrab;

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      start: layer.centerX * area.width,
      top: layer.centerY * area.height,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Transform.rotate(
          angle: layer.rotation,
          child: Transform.scale(
            scale: layer.scale,
            child: Semantics(
              button: true,
              label: switch (layer) {
                TextLayer(:final text) => MediaEditorScope.of(
                  context,
                ).config.strings.textLayer(text),
                StickerLayer() => null,
              },
              onTap: () => context.read<MediaEditorBloc>().add(
                layer is TextLayer
                    ? MediaEditorTextStarted(layerId: layer.id)
                    : MediaEditorStickerShapeChanged(layer.id),
              ),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) => onGrab(layer.id, event.pointer),
                child: Directionality(
                  textDirection: textDirection,
                  child: switch (layer) {
                    final TextLayer text => TextLayerView(
                      layer: text,
                      maxWidth: area.width,
                    ),
                    final StickerLayer sticker => StickerLayerView(
                      layer: sticker,
                    ),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
