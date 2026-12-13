import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// The file the editor exported, given to `onExported`.
class MediaEditorResult extends Equatable {
  /// Creates a result for the exported file at [path].
  const MediaEditorResult({
    required this.path,
    required this.isVideo,
    this.duration = Duration.zero,
    this.cover,
  });

  /// The path of the exported file: an MP4 for a video, a JPEG for a photo.
  final String path;

  /// Whether the exported file is a video.
  final bool isVideo;

  /// The length of the exported video, or zero for a photo.
  final Duration duration;

  /// A preview image of the export: the photo itself, or a video's first
  /// frame (falling back to the input's cover).
  final Uint8List? cover;

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [path, isVideo, duration, _identity(cover)];

  static int? _identity(Uint8List? bytes) =>
      bytes == null ? null : identityHashCode(bytes);
}
