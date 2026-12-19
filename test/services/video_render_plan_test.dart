import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/services/video_render_plan.dart';
import 'package:media_editor/src/services/video_renderer.dart';

void main() {
  final Uint8List overlay = Uint8List.fromList([1]);

  VideoRenderJob job({
    int cropX = 0,
    int cropY = 0,
    int cropWidth = 1080,
    int cropHeight = 1920,
    int rotateTurns = 0,
    int outputWidth = 1080,
    int outputHeight = 1920,
    Uint8List? overlayPng,
    Duration end = const Duration(seconds: 5),
    int? maxBytes,
  }) => VideoRenderJob(
    source: '/media/clip.mp4',
    output: '/tmp/media_editor_1.mp4',
    start: Duration.zero,
    end: end,
    sourceWidth: 1080,
    sourceHeight: 1920,
    cropX: cropX,
    cropY: cropY,
    cropWidth: cropWidth,
    cropHeight: cropHeight,
    rotateTurns: rotateTurns,
    outputWidth: outputWidth,
    outputHeight: outputHeight,
    overlayPng: overlayPng,
    maxBytes: maxBytes,
  );

  final VideoRenderJob cropped = job(
    cropX: 100,
    cropY: 200,
    cropWidth: 800,
    cropHeight: 800,
    outputWidth: 800,
    outputHeight: 800,
    overlayPng: overlay,
  );

  test('the full frame is not a crop', () {
    expect(VideoRenderPlan.cropsFrame(job()), isFalse);
    expect(VideoRenderPlan.cropsFrame(job(cropX: 2, cropWidth: 1078)), isTrue);
  });

  test('an overlay takes a second pass over the finished canvas', () {
    expect(VideoRenderPlan(cropped).twoPasses, isTrue);
    expect(VideoRenderPlan(job(overlayPng: overlay)).twoPasses, isTrue);
  });

  test('without an overlay one pass is enough', () {
    expect(VideoRenderPlan(job()).twoPasses, isFalse);
    expect(VideoRenderPlan(job(cropX: 100, cropWidth: 800)).twoPasses, isFalse);
  });

  test('the first pass is written next to the output', () {
    expect(VideoRenderPlan(cropped).basePath, '/tmp/media_editor_1_base.mp4');
  });

  test('without a size limit the preferred bitrate is used', () {
    expect(VideoRenderPlan(job()).bitrate(8000000), 8000000);
  });

  test('a size limit lowers the bitrate so the whole clip fits', () {
    final VideoRenderPlan plan = VideoRenderPlan(
      job(end: const Duration(seconds: 20), maxBytes: 15 * 1000 * 1000),
    );

    final int bitrate = plan.bitrate(8000000);

    expect(bitrate, 5144000);
    expect(
      (bitrate + VideoRenderPlan.audioBitrate) * 20 / 8,
      lessThan(15 * 1000 * 1000),
    );
  });

  test('a short clip under a size limit keeps the preferred bitrate', () {
    final VideoRenderPlan plan = VideoRenderPlan(
      job(maxBytes: 15 * 1000 * 1000),
    );

    expect(plan.bitrate(8000000), 8000000);
  });

  test('a tiny size limit never asks for less than the lowest bitrate', () {
    final VideoRenderPlan plan = VideoRenderPlan(job(maxBytes: 1000));

    expect(plan.bitrate(8000000), VideoRenderPlan.minBitrate);
  });
}
