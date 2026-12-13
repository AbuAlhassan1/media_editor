import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';
import 'package:video_player/video_player.dart';

/// The video player of one editor.
abstract interface class VideoPlayback {
  /// Notifies when the video opens and while it plays.
  Listenable get changes;

  /// Whether a video is open and can be shown.
  bool get isReady;

  /// The current position in the video.
  Duration get position;

  /// Whether the video is playing.
  bool get isPlaying;

  /// Opens the video at [path] and starts playing it.
  Future<void> open(String path);

  /// Resumes playing.
  Future<void> play();

  /// Pauses.
  Future<void> pause();

  /// Plays only from [start] to [end], over and over.
  Future<void> loop(Duration start, Duration end);

  /// The widget that shows the video.
  Widget view();

  /// Stops and releases the player. It can't be used again.
  Future<void> close();
}

@internal
typedef VideoControllerFactory = VideoPlayerController Function(String path);

@internal
VideoPlayerPlayback videoPlayerPlaybackWith(
  VideoControllerFactory controller,
) => VideoPlayerPlayback._(controller);

/// The [VideoPlayback] over the `video_player` package.
class VideoPlayerPlayback implements VideoPlayback {
  /// Creates the player.
  VideoPlayerPlayback() : this._(_fileController);

  VideoPlayerPlayback._(this._createController);

  final VideoControllerFactory _createController;
  final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  VideoPlayerController? _controller;
  String? _path;
  Duration _start = Duration.zero;
  Duration? _end;
  bool _closed = false;

  static VideoPlayerController _fileController(String path) =>
      VideoPlayerController.file(File(path));

  @override
  Listenable get changes => _changes;

  @override
  bool get isReady => _controller?.value.isInitialized ?? false;

  @override
  Duration get position => _controller?.value.position ?? Duration.zero;

  @override
  bool get isPlaying => _controller?.value.isPlaying ?? false;

  @override
  Future<void> open(String path) async {
    if (_path == path || _closed) return;
    _path = path;
    await _release();
    if (_closed || _path != path) return;
    final VideoPlayerController controller = _createController(path);
    _controller = controller;
    try {
      await controller.initialize();
    } on Object {
      if (_controller != controller) return;
      _controller = null;
      _path = null;
      await controller.dispose();
      return;
    }
    if (_isStale(controller)) return;
    controller.addListener(_onTick);
    await controller.seekTo(_start);
    if (_isStale(controller)) return;
    await controller.play();
    if (_isStale(controller)) return;
    _changes.value++;
  }

  @override
  Future<void> play() async => _controller?.play();

  @override
  Future<void> pause() async => _controller?.pause();

  @override
  Future<void> loop(Duration start, Duration end) async {
    _start = start;
    _end = end;
    final VideoPlayerController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    await controller.seekTo(start);
  }

  @override
  Widget view() {
    final VideoPlayerController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return VideoPlayer(controller);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _release();
    _changes.dispose();
  }

  void _onTick() {
    final VideoPlayerController? controller = _controller;
    final Duration? end = _end;
    if (controller == null || _isStale(controller)) return;
    if (controller.value.isCompleted ||
        (end != null && controller.value.position >= end)) {
      unawaited(_restart(controller));
    }
    _changes.value++;
  }

  Future<void> _restart(VideoPlayerController controller) async {
    await controller.seekTo(_start);
    if (_isStale(controller)) return;
    if (!controller.value.isPlaying) await controller.play();
  }

  bool _isStale(VideoPlayerController controller) =>
      _closed || _controller != controller;

  Future<void> _release() async {
    final VideoPlayerController? controller = _controller;
    if (controller == null) return;
    _controller = null;
    controller.removeListener(_onTick);
    await controller.dispose();
  }
}
