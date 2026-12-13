import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

@internal
class MediaCrop extends Equatable {
  const MediaCrop({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  static const MediaCrop full = MediaCrop(left: 0, top: 0, width: 1, height: 1);
  static const int quarterTurns = 4;

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;

  double get bottom => top + height;

  MediaCrop turned(int turns) {
    MediaCrop crop = this;
    for (int turn = 0; turn < turns % quarterTurns; turn++) {
      crop = MediaCrop(
        left: 1 - crop.bottom,
        top: crop.left,
        width: crop.height,
        height: crop.width,
      );
    }
    return crop;
  }

  MediaCrop unturned(int turns) {
    MediaCrop crop = this;
    for (int turn = 0; turn < turns % quarterTurns; turn++) {
      crop = MediaCrop(
        left: crop.top,
        top: 1 - crop.right,
        width: crop.height,
        height: crop.width,
      );
    }
    return crop;
  }

  MediaCrop clamped() {
    final double fittedWidth = width.clamp(0, 1).toDouble();
    final double fittedHeight = height.clamp(0, 1).toDouble();
    return MediaCrop(
      left: left.clamp(0, 1 - fittedWidth).toDouble(),
      top: top.clamp(0, 1 - fittedHeight).toDouble(),
      width: fittedWidth,
      height: fittedHeight,
    );
  }

  static MediaCrop centred({required double width, required double height}) {
    final double fittedWidth = math.min(1, width).toDouble();
    final double fittedHeight = math.min(1, height).toDouble();
    return MediaCrop(
      left: (1 - fittedWidth) / 2,
      top: (1 - fittedHeight) / 2,
      width: fittedWidth,
      height: fittedHeight,
    );
  }

  @override
  List<Object?> get props => [left, top, width, height];
}
