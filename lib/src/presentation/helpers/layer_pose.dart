import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

@internal
class LayerPose extends Equatable {
  const LayerPose({
    required this.center,
    required this.scale,
    required this.rotation,
  });

  final Offset center;
  final double scale;
  final double rotation;

  LayerPose copyWith({Offset? center, double? scale, double? rotation}) {
    return LayerPose(
      center: center ?? this.center,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
    );
  }

  @override
  List<Object?> get props => [center, scale, rotation];
}
