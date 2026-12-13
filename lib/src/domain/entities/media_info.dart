import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

@internal
class MediaInfo extends Equatable {
  const MediaInfo({
    required this.width,
    required this.height,
    this.duration = Duration.zero,
  });

  final int width;
  final int height;
  final Duration duration;

  @override
  List<Object?> get props => [width, height, duration];
}
