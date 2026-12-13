import 'package:meta/meta.dart';

import 'video_renderer.dart';

@internal
class VideoRenderPlan {
  const VideoRenderPlan(this.job);

  static const String _baseSuffix = '_base.mp4';

  final VideoRenderJob job;

  static bool cropsFrame(VideoRenderJob job) =>
      job.cropX != 0 ||
      job.cropY != 0 ||
      job.cropWidth != job.sourceWidth ||
      job.cropHeight != job.sourceHeight;

  bool get crops => cropsFrame(job);

  bool get twoPasses => job.overlayPng != null;

  String get basePath {
    final String output = job.output;
    final int dot = output.lastIndexOf('.');
    final int slash = output.lastIndexOf('/');
    final String stem = dot > slash ? output.substring(0, dot) : output;
    return '$stem$_baseSuffix';
  }
}
