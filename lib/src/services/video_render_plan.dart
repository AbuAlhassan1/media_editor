import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'video_renderer.dart';

@internal
class VideoRenderPlan {
  const VideoRenderPlan(this.job);

  static const String _baseSuffix = '_base.mp4';
  static const int audioBitrate = 256000;
  static const int minBitrate = 500000;
  static const double sizeShare = 0.9;
  static const int _bitsPerByte = 8;

  final VideoRenderJob job;

  static bool cropsFrame(VideoRenderJob job) =>
      job.cropX != 0 ||
      job.cropY != 0 ||
      job.cropWidth != job.sourceWidth ||
      job.cropHeight != job.sourceHeight;

  bool get crops => cropsFrame(job);

  bool get twoPasses => job.overlayPng != null;

  int bitrate(int preferred) {
    final int? maxBytes = job.maxBytes;
    final int micros = (job.end - job.start).inMicroseconds;
    if (maxBytes == null || micros <= 0) return preferred;
    final double seconds = micros / Duration.microsecondsPerSecond;
    final int fitting =
        (maxBytes * _bitsPerByte * sizeShare / seconds).floor() - audioBitrate;
    return math.min(preferred, math.max(minBitrate, fitting));
  }

  String get basePath {
    final String output = job.output;
    final int dot = output.lastIndexOf('.');
    final int slash = output.lastIndexOf('/');
    final String stem = dot > slash ? output.substring(0, dot) : output;
    return '$stem$_baseSuffix';
  }
}
