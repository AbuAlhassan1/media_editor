import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'jpeg_image_codec.dart';

/// One photo export: the source, the crop and where it lands on the output.
class PhotoRenderJob {
  /// Creates a job.
  const PhotoRenderJob({
    required this.source,
    required this.output,
    required this.crop,
    required this.rotateTurns,
    required this.width,
    required this.height,
    required this.placement,
    this.overlayPng,
    this.maxBytes,
    this.colorMatrix,
  });

  /// The path of the photo to read.
  final String source;

  /// The path of the JPEG to write.
  final String output;

  /// The part of the source kept, as fractions from 0 to 1 of its size.
  final ui.Rect crop;

  /// How many clockwise quarter turns the photo is rotated.
  final int rotateTurns;

  /// The output's width in pixels.
  final int width;

  /// The output's height in pixels.
  final int height;

  /// Where the cropped photo is drawn on the output, in output pixels.
  final ui.Rect placement;

  /// A transparent PNG with the text and stickers, drawn over the whole
  /// output.
  final Uint8List? overlayPng;

  /// The largest JPEG to write, in bytes: the photo is encoded at a lower
  /// quality until it fits. Null sets no limit.
  final int? maxBytes;

  /// A 4x5 color matrix applied to the photo, in row-major order with
  /// offsets from 0 to 255. The text and stickers keep their colors. Null
  /// keeps the photo's own colors.
  final List<double>? colorMatrix;
}

/// Reads and exports photos.
abstract interface class PhotoRenderer {
  /// The pixel size of the photo at [path].
  Future<ui.Size> size(String path);

  /// Renders [job], writes the JPEG to its output and returns its bytes.
  /// Throws when the JPEG cannot be made to fit [PhotoRenderJob.maxBytes].
  Future<Uint8List> render(PhotoRenderJob job);
}

/// The [PhotoRenderer] that draws with `dart:ui` and encodes a JPEG.
class JpegPhotoRenderer implements PhotoRenderer {
  static const int _turns = 4;
  static const int _minQuality = 30;
  static const int _qualityStep = 15;
  static const ui.Color _background = ui.Color(0xFF000000);

  @override
  Future<ui.Size> size(String path) => JpegImageCodec.sizeOfFile(path);

  @override
  Future<Uint8List> render(PhotoRenderJob job) async {
    final int turns = job.rotateTurns % _turns;
    final bool swaps = turns.isOdd;
    final int width = job.width;
    final int height = job.height;
    final ui.Rect placement = job.placement;
    final double uprightWidth = swaps ? placement.height : placement.width;
    final double uprightHeight = swaps ? placement.width : placement.height;
    final ui.Image image = await JpegImageCodec.decodeFile(
      job.source,
      targetSize: (intrinsicWidth, intrinsicHeight) => _decodeSize(
        intrinsicWidth,
        intrinsicHeight,
        job.crop,
        uprightWidth,
        uprightHeight,
      ),
    );
    final ui.Rect source = ui.Rect.fromLTWH(
      job.crop.left * image.width,
      job.crop.top * image.height,
      job.crop.width * image.width,
      job.crop.height * image.height,
    );
    final ui.Rect frame = ui.Rect.fromLTWH(
      0,
      0,
      width.toDouble(),
      height.toDouble(),
    );
    final List<double>? matrix = job.colorMatrix;
    final ui.Paint photoPaint = ui.Paint()
      ..filterQuality = ui.FilterQuality.high;
    if (matrix != null) photoPaint.colorFilter = ui.ColorFilter.matrix(matrix);
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder)
      ..drawRect(frame, ui.Paint()..color = _background)
      ..save()
      ..translate(placement.center.dx, placement.center.dy)
      ..rotate(turns * math.pi / 2)
      ..drawImageRect(
        image,
        source,
        ui.Rect.fromCenter(
          center: ui.Offset.zero,
          width: uprightWidth,
          height: uprightHeight,
        ),
        photoPaint,
      )
      ..restore();
    image.dispose();
    final Uint8List? overlayPng = job.overlayPng;
    if (overlayPng != null) {
      final ui.Image overlay = await JpegImageCodec.decode(overlayPng);
      canvas.drawImageRect(
        overlay,
        ui.Rect.fromLTWH(
          0,
          0,
          overlay.width.toDouble(),
          overlay.height.toDouble(),
        ),
        frame,
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      overlay.dispose();
    }
    final ui.Picture picture = recorder.endRecording();
    final ui.Image rendered = await picture.toImage(width, height);
    picture.dispose();
    final Uint8List jpeg;
    try {
      jpeg = await _encoded(rendered, job.maxBytes);
    } finally {
      rendered.dispose();
    }
    await File(job.output).writeAsBytes(jpeg, flush: true);
    return jpeg;
  }

  static Future<Uint8List> _encoded(ui.Image image, int? maxBytes) async {
    for (
      int quality = JpegImageCodec.quality;
      quality >= _minQuality;
      quality -= _qualityStep
    ) {
      final Uint8List jpeg = await JpegImageCodec.encode(
        image,
        quality: quality,
      );
      if (maxBytes == null || jpeg.length <= maxBytes) return jpeg;
    }
    throw StateError('The photo does not fit $maxBytes bytes');
  }

  static ui.TargetImageSize _decodeSize(
    int intrinsicWidth,
    int intrinsicHeight,
    ui.Rect crop,
    double uprightWidth,
    double uprightHeight,
  ) {
    final double cropWidth = crop.width * intrinsicWidth;
    final double cropHeight = crop.height * intrinsicHeight;
    if (cropWidth <= 0 || cropHeight <= 0) return const ui.TargetImageSize();
    final double scale = math.min(
      1,
      math.max(uprightWidth / cropWidth, uprightHeight / cropHeight),
    );
    if (scale >= 1) return const ui.TargetImageSize();
    return ui.TargetImageSize(
      width: math.max(1, (intrinsicWidth * scale).ceil()),
      height: math.max(1, (intrinsicHeight * scale).ceil()),
    );
  }
}
