import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../../services/video_playback.dart';
import '../lifecycle_watcher.dart';

@internal
class VideoPreview extends StatefulWidget {
  const VideoPreview({
    required this.playback,
    required this.path,
    required this.start,
    required this.end,
    required this.aspectRatio,
    required this.color,
    this.allowPlayback = true,
    this.fit = BoxFit.cover,
    super.key,
  });

  final VideoPlayback playback;
  final String path;
  final Duration start;
  final Duration end;
  final double aspectRatio;
  final Color color;
  final bool allowPlayback;
  final BoxFit fit;

  @override
  State<VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<VideoPreview> {
  static const double _unitWidth = 1;
  bool _resumeOnShow = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  @override
  void didUpdateWidget(VideoPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      unawaited(_open());
    } else if (oldWidget.start != widget.start || oldWidget.end != widget.end) {
      unawaited(widget.playback.loop(widget.start, widget.end));
    }
    if (oldWidget.allowPlayback && !widget.allowPlayback) {
      _resumeOnShow = false;
      unawaited(widget.playback.pause());
    }
  }

  void _onHide() {
    _resumeOnShow = widget.playback.isPlaying;
    unawaited(widget.playback.pause());
  }

  void _onShow() {
    if (_resumeOnShow && widget.allowPlayback) {
      unawaited(widget.playback.play());
    }
    _resumeOnShow = false;
  }

  Future<void> _open() async {
    await widget.playback.loop(widget.start, widget.end);
    await widget.playback.open(widget.path);
  }

  @override
  Widget build(BuildContext context) {
    final VideoPlayback playback = widget.playback;
    return LifecycleWatcher(
      onHide: _onHide,
      onShow: _onShow,
      child: ExcludeSemantics(
        child: ColoredBox(
          color: widget.color,
          child: ListenableBuilder(
            listenable: playback.changes,
            builder: (context, _) {
              if (!playback.isReady) return const SizedBox.expand();
              return ClipRect(
                child: FittedBox(
                  fit: widget.fit,
                  child: SizedBox(
                    width: _unitWidth,
                    height: _unitWidth / widget.aspectRatio,
                    child: playback.view(),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
