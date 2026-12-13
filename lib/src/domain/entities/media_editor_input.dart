import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// The photo or video a `MediaEditor` opens.
class MediaEditorInput extends Equatable {
  /// Creates the input from a file [path].
  const MediaEditorInput({
    required this.path,
    required this.isVideo,
    this.cover,
  });

  /// The path of the photo or video file on the device.
  final String path;

  /// Whether [path] is a video.
  final bool isVideo;

  /// An optional preview image, shown while the media loads.
  final Uint8List? cover;

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [path, isVideo, _identity(cover)];

  static int? _identity(Uint8List? bytes) =>
      bytes == null ? null : identityHashCode(bytes);
}
