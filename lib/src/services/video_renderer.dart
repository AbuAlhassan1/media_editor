import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import 'video_render_plan.dart';

/// What a video file holds.
class VideoInfo {
  /// Creates the info.
  const VideoInfo({
    required this.duration,
    required this.width,
    required this.height,
    this.rotation = 0,
  });

  /// The length of the video.
  final Duration duration;

  /// The width in pixels.
  final int width;

  /// The height in pixels.
  final int height;

  /// The rotation stored in the file, in degrees.
  final int rotation;
}

/// One video export: the trim, the crop, the rotation and the output size.
class VideoRenderJob {
  /// Creates a job.
  const VideoRenderJob({
    required this.source,
    required this.output,
    required this.start,
    required this.end,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.cropX,
    required this.cropY,
    required this.cropWidth,
    required this.cropHeight,
    required this.rotateTurns,
    required this.outputWidth,
    required this.outputHeight,
    this.overlayPng,
    this.maxBytes,
    this.colorMatrix,
  });

  /// The path of the video to read.
  final String source;

  /// The path of the MP4 to write.
  final String output;

  /// Where the kept part starts.
  final Duration start;

  /// Where the kept part ends.
  final Duration end;

  /// The source's width in pixels.
  final int sourceWidth;

  /// The source's height in pixels.
  final int sourceHeight;

  /// The left edge of the kept area, in source pixels.
  final int cropX;

  /// The top edge of the kept area, in source pixels.
  final int cropY;

  /// The width of the kept area, in source pixels.
  final int cropWidth;

  /// The height of the kept area, in source pixels.
  final int cropHeight;

  /// How many clockwise quarter turns the video is rotated.
  final int rotateTurns;

  /// The output's width in pixels.
  final int outputWidth;

  /// The output's height in pixels.
  final int outputHeight;

  /// A transparent PNG with the text and stickers, drawn over the whole
  /// output.
  final Uint8List? overlayPng;

  /// The largest MP4 to write, in bytes: the video is encoded at a bitrate
  /// that keeps it below this size. Null sets no limit.
  final int? maxBytes;

  /// A 4x5 color matrix applied to the video, in row-major order with
  /// offsets from 0 to 255. The text and stickers keep their colors. Null
  /// keeps the video's own colors.
  final List<double>? colorMatrix;
}

/// Thrown into a render's stream when [VideoRenderer.cancel] stopped it.
class VideoRenderCancelled implements Exception {
  /// Creates the exception.
  const VideoRenderCancelled();
}

/// Reads, previews and exports videos.
abstract interface class VideoRenderer {
  /// What the video at [path] holds.
  Future<VideoInfo> info(String path);

  /// Frames of the video at [path], one for each time in [at], each
  /// [width] by [height] pixels.
  Future<List<Uint8List>> frames(
    String path, {
    required List<Duration> at,
    required int width,
    required int height,
  });

  /// Renders [job] and reports its progress from 0 to 1. The stream closes
  /// when the file is written, or ends with an error.
  Stream<double> render(VideoRenderJob job);

  /// Stops the render in progress.
  Future<void> cancel();
}

@internal
ProVideoEditorRenderer proVideoEditorRendererOver(ProVideoEditor editor) =>
    ProVideoEditorRenderer._(editor);

/// The [VideoRenderer] over the `pro_video_editor` package.
class ProVideoEditorRenderer implements VideoRenderer {
  /// Creates the renderer.
  ProVideoEditorRenderer() : this._(ProVideoEditor.instance);

  ProVideoEditorRenderer._(this._native);

  static const double _firstPassShare = 0.5;

  final ProVideoEditor _native;
  String? _task;
  bool _cancelled = false;

  @override
  Future<VideoInfo> info(String path) async {
    final VideoMetadata metadata = await _native.getMetadata(
      EditorVideo.file(path),
    );
    return VideoInfo(
      duration: metadata.duration,
      width: metadata.resolution.width.round(),
      height: metadata.resolution.height.round(),
      rotation: metadata.rotation,
    );
  }

  @override
  Future<List<Uint8List>> frames(
    String path, {
    required List<Duration> at,
    required int width,
    required int height,
  }) => _native.getThumbnails(
    ThumbnailConfigs(
      video: EditorVideo.file(path),
      outputSize: Size(width.toDouble(), height.toDouble()),
      timestamps: at,
    ),
  );

  @override
  Stream<double> render(VideoRenderJob job) {
    late final StreamController<double> progress;
    progress = StreamController<double>(
      onListen: () => unawaited(_render(job, progress)),
    );
    return progress.stream;
  }

  @override
  Future<void> cancel() async {
    _cancelled = true;
    final String? task = _task;
    if (task == null) return;
    await _native.cancel(task);
  }

  Future<void> _render(
    VideoRenderJob job,
    StreamController<double> progress,
  ) async {
    _cancelled = false;
    try {
      final VideoRenderPlan plan = VideoRenderPlan(job);
      if (plan.twoPasses) {
        await _renderTwice(plan, progress);
      } else {
        await _pass(job.output, _edited(plan), progress, from: 0, to: 1);
      }
    } on RenderCanceledException {
      progress.addError(const VideoRenderCancelled());
    } on VideoRenderCancelled catch (error) {
      progress.addError(error);
    } on Object catch (error, stack) {
      progress.addError(error, stack);
    } finally {
      await progress.close();
    }
  }

  Future<void> _renderTwice(
    VideoRenderPlan plan,
    StreamController<double> progress,
  ) async {
    final String base = plan.basePath;
    try {
      await _pass(base, _edited(plan), progress, from: 0, to: _firstPassShare);
      await _pass(
        plan.job.output,
        VideoRenderData(
          videoSegments: [VideoSegment(video: EditorVideo.file(base))],
          imageLayers: [
            ImageLayer(image: EditorLayerImage.memory(plan.job.overlayPng!)),
          ],
          qualityConfig: _quality(plan),
          shouldOptimizeForNetworkUse: true,
        ),
        progress,
        from: _firstPassShare,
        to: 1,
      );
    } finally {
      final File file = File(base);
      if (await file.exists()) await file.delete();
    }
  }

  VideoRenderData _edited(VideoRenderPlan plan) {
    final VideoRenderJob job = plan.job;
    final bool crops = plan.crops;
    final List<double>? matrix = job.colorMatrix;
    return VideoRenderData(
      videoSegments: [VideoSegment(video: EditorVideo.file(job.source))],
      startTime: job.start,
      endTime: job.end,
      transform: ExportTransform(
        x: crops ? job.cropX : null,
        y: crops ? job.cropY : null,
        width: crops ? job.cropWidth : null,
        height: crops ? job.cropHeight : null,
        rotateTurns: job.rotateTurns,
      ),
      colorFilters: [if (matrix != null) ColorFilter(matrix: matrix)],
      qualityConfig: _quality(plan),
      shouldOptimizeForNetworkUse: !plan.twoPasses,
    );
  }

  static VideoQualityConfig _quality(VideoRenderPlan plan) =>
      VideoQualityConfig.custom(
        bitrate: plan.bitrate(VideoQualityPreset.custom.bitrate),
        resolution: Size(
          plan.job.outputWidth.toDouble(),
          plan.job.outputHeight.toDouble(),
        ),
      );

  Future<void> _pass(
    String output,
    VideoRenderData data,
    StreamController<double> progress, {
    required double from,
    required double to,
  }) async {
    if (_cancelled) throw const VideoRenderCancelled();
    _task = data.id;
    final StreamSubscription<ProgressModel> updates = _native
        .progressStreamById(data.id)
        .listen((update) => progress.add(from + (to - from) * update.progress));
    try {
      await _native.renderVideoToFile(output, data);
    } finally {
      if (_task == data.id) _task = null;
      await updates.cancel();
    }
    if (_cancelled) throw const VideoRenderCancelled();
  }
}
