import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_layer.dart';
import '../../../domain/entities/sticker_shape.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';

@internal
class StickerLayerView extends StatelessWidget {
  const StickerLayerView({required this.layer, super.key});

  static const double width = 140;

  final StickerLayer layer;

  @override
  Widget build(BuildContext context) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final StickerShape shape = layer.shape;
    final double side = width * scale;
    final Uint8List? bytes = layer.bytes;
    final Widget image = bytes == null
        ? config.components.skeleton(side: side)
        : Image.memory(
            bytes,
            width: side,
            height: shape.keepsAspect ? null : side,
            fit: shape.keepsAspect ? BoxFit.contain : BoxFit.cover,
            gaplessPlayback: true,
            frameBuilder: (_, child, frame, wasSynchronouslyLoaded) =>
                frame == null && !wasSynchronouslyLoaded
                ? config.components.skeleton(side: side)
                : child,
          );

    return Semantics(
      image: true,
      label: config.strings.sticker,
      hint: config.strings.stickerShapeHint,
      child: AnimatedSize(
        duration: config.theme.resize,
        curve: Curves.easeOut,
        child: switch (shape) {
          StickerShape.circle => ClipOval(child: image),
          StickerShape.roundedSquare ||
          StickerShape.roundedOriginal => ClipRRect(
            borderRadius: BorderRadius.circular(
              config.theme.layerRadius * scale,
            ),
            child: image,
          ),
          StickerShape.square || StickerShape.original => image,
        },
      ),
    );
  }
}
