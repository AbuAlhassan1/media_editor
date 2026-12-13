import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import 'editor_text_color.dart';
import 'sticker_shape.dart';

@internal
sealed class EditorLayer extends Equatable {
  const EditorLayer({
    required this.id,
    this.centerX = centre,
    this.centerY = centre,
    this.scale = 1,
    this.rotation = 0,
  });

  static const double centre = 0.5;

  final int id;
  final double centerX;
  final double centerY;
  final double scale;
  final double rotation;

  EditorLayer placed({
    required double centerX,
    required double centerY,
    required double scale,
    required double rotation,
  });

  List<Object?> get placement => [id, centerX, centerY, scale, rotation];
}

@internal
final class StickerLayer extends EditorLayer {
  const StickerLayer({
    required super.id,
    this.bytes,
    this.shape = StickerShape.square,
    super.centerX,
    super.centerY,
    super.scale,
    super.rotation,
  });

  final Uint8List? bytes;
  final StickerShape shape;

  bool get isLoading => bytes == null;

  @override
  StickerLayer placed({
    required double centerX,
    required double centerY,
    required double scale,
    required double rotation,
  }) => StickerLayer(
    id: id,
    bytes: bytes,
    shape: shape,
    centerX: centerX,
    centerY: centerY,
    scale: scale,
    rotation: rotation,
  );

  StickerLayer loaded(Uint8List bytes) => StickerLayer(
    id: id,
    bytes: bytes,
    shape: shape,
    centerX: centerX,
    centerY: centerY,
    scale: scale,
    rotation: rotation,
  );

  StickerLayer reshaped() => StickerLayer(
    id: id,
    bytes: bytes,
    shape: shape.next,
    centerX: centerX,
    centerY: centerY,
    scale: scale,
    rotation: rotation,
  );

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [...placement, identityHashCode(bytes), shape];
}

@internal
final class TextLayer extends EditorLayer {
  const TextLayer({
    required super.id,
    this.text = '',
    this.color = EditorTextColor.white,
    this.size = defaultSize,
    this.filled = false,
    super.centerX,
    super.centerY,
    super.scale,
    super.rotation,
  });

  static const double defaultSize = 0.5;

  final String text;
  final EditorTextColor color;
  final double size;
  final bool filled;

  bool get isEmpty => text.trim().isEmpty;

  @override
  TextLayer placed({
    required double centerX,
    required double centerY,
    required double scale,
    required double rotation,
  }) => TextLayer(
    id: id,
    text: text,
    color: color,
    size: size,
    filled: filled,
    centerX: centerX,
    centerY: centerY,
    scale: scale,
    rotation: rotation,
  );

  TextLayer edited({
    String? text,
    EditorTextColor? color,
    double? size,
    bool? filled,
  }) => TextLayer(
    id: id,
    text: text ?? this.text,
    color: color ?? this.color,
    size: (size ?? this.size).clamp(0, 1).toDouble(),
    filled: filled ?? this.filled,
    centerX: centerX,
    centerY: centerY,
    scale: scale,
    rotation: rotation,
  );

  @override
  List<Object?> get props => [...placement, text, color, size, filled];
}
