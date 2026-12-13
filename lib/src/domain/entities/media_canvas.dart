import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

@internal
class MediaCanvas extends Equatable {
  const MediaCanvas({
    required this.width,
    required this.height,
    required this.mediaLeft,
    required this.mediaTop,
    required this.mediaWidth,
    required this.mediaHeight,
  });

  final int width;
  final int height;
  final double mediaLeft;
  final double mediaTop;
  final double mediaWidth;
  final double mediaHeight;

  @override
  List<Object?> get props => [
    width,
    height,
    mediaLeft,
    mediaTop,
    mediaWidth,
    mediaHeight,
  ];
}
