import 'package:equatable/equatable.dart';

/// The limits a `MediaEditor` keeps its export within.
class MediaEditorLimits extends Equatable {
  /// Creates the limits. Each one left out keeps its default.
  const MediaEditorLimits({
    this.maxVideoLength = defaultMaxVideoLength,
    this.maxVideoBytes,
    this.maxPhotoBytes,
  }) : assert(
         maxVideoBytes == null || maxVideoBytes > 0,
         'maxVideoBytes must be positive',
       ),
       assert(
         maxPhotoBytes == null || maxPhotoBytes > 0,
         'maxPhotoBytes must be positive',
       );

  /// The shortest part of a video that can be kept.
  static const Duration minVideoLength = Duration(seconds: 1);

  /// The [maxVideoLength] used when none is given.
  static const Duration defaultMaxVideoLength = Duration(seconds: 60);

  /// The longest part of a video that can be kept, at least
  /// [minVideoLength]. A longer video opens with its first [maxVideoLength]
  /// selected, and the trim handles cannot select more.
  final Duration maxVideoLength;

  /// The largest exported MP4, in bytes. The video is encoded at a bitrate
  /// that keeps it below this size, and an export that still ends up larger
  /// fails. Null sets no limit.
  final int? maxVideoBytes;

  /// The largest exported JPEG, in bytes. The photo is encoded at a lower
  /// quality until it fits, and an export that cannot fit fails. Null sets
  /// no limit.
  final int? maxPhotoBytes;

  @override
  List<Object?> get props => [maxVideoLength, maxVideoBytes, maxPhotoBytes];
}
