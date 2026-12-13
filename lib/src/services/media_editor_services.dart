import 'dart:io';

import 'media_library.dart';
import 'photo_renderer.dart';
import 'video_playback.dart';
import 'video_renderer.dart';

/// The platform services a `MediaEditor` uses. Replace any of them, for
/// example with fakes in tests.
class MediaEditorServices {
  /// Creates the services. Every service left out uses its default.
  MediaEditorServices({
    required this.library,
    VideoRenderer? videos,
    PhotoRenderer? photos,
    VideoPlayback Function()? playback,
    this.folder,
    this.clock,
  }) : videos = videos ?? ProVideoEditorRenderer(),
       photos = photos ?? JpegPhotoRenderer(),
       playback = playback ?? VideoPlayerPlayback.new;

  /// The photo library the sticker sheet reads.
  final MediaLibrary library;

  /// Reads, previews and exports videos. Defaults to
  /// [ProVideoEditorRenderer].
  final VideoRenderer videos;

  /// Reads and exports photos. Defaults to [JpegPhotoRenderer].
  final PhotoRenderer photos;

  /// Creates the video player of one editor. Defaults to
  /// [VideoPlayerPlayback].
  final VideoPlayback Function() playback;

  /// Where exported files are written. Defaults to the system temp folder.
  final Directory? folder;

  /// The clock that names exported files. Defaults to `DateTime.now`.
  final DateTime Function()? clock;
}
