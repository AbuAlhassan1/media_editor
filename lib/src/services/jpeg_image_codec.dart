import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Decodes images and encodes them as JPEG.
abstract final class JpegImageCodec {
  /// The JPEG quality [encode] uses when none is given, from 1 to 100.
  static const int quality = 90;

  /// Decodes encoded image [bytes].
  static Future<ui.Image> decode(Uint8List bytes) async {
    final ui.Codec codec = await ui.instantiateImageCodec(bytes);
    return _firstFrame(codec);
  }

  /// Decodes the image file at [path], at the size [targetSize] picks.
  static Future<ui.Image> decodeFile(
    String path, {
    ui.TargetImageSizeCallback? targetSize,
  }) async {
    final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromFilePath(
      path,
    );
    final ui.Codec codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: targetSize,
    );
    return _firstFrame(codec);
  }

  /// The pixel size of the image file at [path], without decoding it.
  static Future<ui.Size> sizeOfFile(String path) async {
    final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromFilePath(
      path,
    );
    try {
      final ui.ImageDescriptor descriptor = await ui.ImageDescriptor.encoded(
        buffer,
      );
      final ui.Size size = ui.Size(
        descriptor.width.toDouble(),
        descriptor.height.toDouble(),
      );
      descriptor.dispose();
      return size;
    } finally {
      buffer.dispose();
    }
  }

  /// Encodes [image] as a JPEG of [quality], from 1 to 100, on a background
  /// isolate.
  static Future<Uint8List> encode(
    ui.Image image, {
    int quality = JpegImageCodec.quality,
  }) async {
    final ByteData? pixels = await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    return compute(_encodeJpeg, (
      pixels!.buffer.asUint8List(),
      image.width,
      image.height,
      quality,
    ));
  }

  static Future<ui.Image> _firstFrame(ui.Codec codec) async {
    final ui.FrameInfo frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }
}

Uint8List _encodeJpeg((Uint8List, int, int, int) input) {
  final (Uint8List pixels, int width, int height, int quality) = input;
  final img.Image image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: pixels.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return img.encodeJpg(image, quality: quality);
}
