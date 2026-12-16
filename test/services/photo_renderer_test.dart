import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:media_editor/src/services/photo_renderer.dart';

void main() {
  late Directory folder;
  late String source;
  final JpegPhotoRenderer renderer = JpegPhotoRenderer();

  setUp(() {
    folder = Directory.systemTemp.createTempSync('photo_renderer_test');
    final img.Image image = img.Image(width: 40, height: 20);
    img.fill(image, color: img.ColorRgb8(255, 0, 0));
    img.fillRect(
      image,
      x1: 20,
      y1: 0,
      x2: 39,
      y2: 19,
      color: img.ColorRgb8(0, 0, 255),
    );
    source = '${folder.path}/source.png';
    File(source).writeAsBytesSync(img.encodePng(image));
  });

  tearDown(() => folder.deleteSync(recursive: true));

  PhotoRenderJob job({
    ui.Rect crop = const ui.Rect.fromLTWH(0, 0, 1, 1),
    int rotateTurns = 0,
    int width = 40,
    int height = 20,
    ui.Rect? placement,
    Uint8List? overlayPng,
    int? maxBytes,
    List<double>? colorMatrix,
  }) => PhotoRenderJob(
    source: source,
    output: '${folder.path}/out.jpg',
    crop: crop,
    rotateTurns: rotateTurns,
    width: width,
    height: height,
    placement:
        placement ??
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    overlayPng: overlayPng,
    maxBytes: maxBytes,
    colorMatrix: colorMatrix,
  );

  Future<img.Image> render(WidgetTester tester, PhotoRenderJob job) async {
    final Uint8List? jpeg = await tester.runAsync(() => renderer.render(job));
    expect(jpeg!.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    expect(File(job.output).readAsBytesSync(), jpeg);
    return img.decodeJpg(jpeg)!;
  }

  bool isRed(img.Pixel pixel) => pixel.r > 200 && pixel.b < 60;

  bool isBlue(img.Pixel pixel) => pixel.b > 200 && pixel.r < 60;

  bool isBlack(img.Pixel pixel) => pixel.r < 40 && pixel.g < 40 && pixel.b < 40;

  bool isGreen(img.Pixel pixel) => pixel.g > 200 && pixel.r < 60;

  testWidgets('the size is read from the file', (tester) async {
    final ui.Size? size = await tester.runAsync(() => renderer.size(source));

    expect(size, const ui.Size(40, 20));
  });

  testWidgets('a size limit lowers the quality until the photo fits', (
    tester,
  ) async {
    final img.Image noise = img.Image(width: 200, height: 200);
    for (final img.Pixel pixel in noise) {
      pixel
        ..r = (pixel.x * 37 + pixel.y * 91) % 256
        ..g = (pixel.x * 53 + pixel.y * 17) % 256
        ..b = (pixel.x * 29 + pixel.y * 71) % 256;
    }
    File(source).writeAsBytesSync(img.encodePng(noise));
    final Uint8List? full = await tester.runAsync(
      () => renderer.render(job(width: 200, height: 200)),
    );
    final int limit = full!.length * 2 ~/ 3;

    final Uint8List? fitted = await tester.runAsync(
      () => renderer.render(job(width: 200, height: 200, maxBytes: limit)),
    );

    expect(fitted!.length, lessThanOrEqualTo(limit));
    expect(fitted.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    expect(File('${folder.path}/out.jpg').readAsBytesSync(), fitted);
  });

  testWidgets('a photo that cannot fit its size limit is not written', (
    tester,
  ) async {
    Object? error;
    await tester.runAsync(() async {
      try {
        await renderer.render(job(maxBytes: 10));
      } on StateError catch (caught) {
        error = caught;
      }
    });

    expect(error, isA<StateError>());
    expect(File('${folder.path}/out.jpg').existsSync(), isFalse);
  });

  testWidgets('a color matrix recolors the photo', (tester) async {
    final img.Image result = await render(
      tester,
      job(
        colorMatrix: const <double>[
          0, 0, 1, 0, 0, //
          0, 1, 0, 0, 0, //
          1, 0, 0, 0, 0, //
          0, 0, 0, 1, 0, //
        ],
      ),
    );

    expect(isBlue(result.getPixel(10, 10)), isTrue);
    expect(isRed(result.getPixel(30, 10)), isTrue);
  });

  testWidgets('a crop keeps only the chosen part', (tester) async {
    final img.Image result = await render(
      tester,
      job(crop: const ui.Rect.fromLTWH(0.5, 0, 0.5, 1), width: 20, height: 20),
    );

    expect((result.width, result.height), (20, 20));
    expect(isBlue(result.getPixel(10, 10)), isTrue);
  });

  testWidgets('one turn rotates clockwise and swaps the sides', (tester) async {
    final img.Image result = await render(
      tester,
      job(rotateTurns: 1, width: 20, height: 40),
    );

    expect((result.width, result.height), (20, 40));
    expect(isRed(result.getPixel(10, 5)), isTrue);
    expect(isBlue(result.getPixel(10, 35)), isTrue);
  });

  testWidgets('three turns rotate the other way', (tester) async {
    final img.Image result = await render(
      tester,
      job(rotateTurns: 3, width: 20, height: 40),
    );

    expect((result.width, result.height), (20, 40));
    expect(isBlue(result.getPixel(10, 5)), isTrue);
    expect(isRed(result.getPixel(10, 35)), isTrue);
  });

  testWidgets('two turns turn it upside down', (tester) async {
    final img.Image result = await render(tester, job(rotateTurns: 2));

    expect((result.width, result.height), (40, 20));
    expect(isBlue(result.getPixel(5, 10)), isTrue);
    expect(isRed(result.getPixel(35, 10)), isTrue);
  });

  testWidgets('the output is drawn at exactly the asked size', (tester) async {
    final img.Image result = await render(tester, job(width: 10, height: 6));

    expect((result.width, result.height), (10, 6));
    expect(isRed(result.getPixel(2, 3)), isTrue);
    expect(isBlue(result.getPixel(8, 3)), isTrue);
  });

  testWidgets('a photo turned by its EXIF tag is read and drawn upright', (
    tester,
  ) async {
    final img.Image raw = img.Image(width: 40, height: 20);
    img.fill(raw, color: img.ColorRgb8(255, 0, 0));
    img.fillRect(
      raw,
      x1: 20,
      y1: 0,
      x2: 39,
      y2: 19,
      color: img.ColorRgb8(0, 0, 255),
    );
    raw.exif.imageIfd.orientation = 6;
    source = '${folder.path}/turned.jpg';
    File(source).writeAsBytesSync(img.encodeJpg(raw));

    final ui.Size? size = await tester.runAsync(() => renderer.size(source));
    final img.Image result = await render(tester, job(width: 20, height: 40));

    expect(size, const ui.Size(20, 40));
    expect(isRed(result.getPixel(10, 5)), isTrue);
    expect(isBlue(result.getPixel(10, 35)), isTrue);
  });

  testWidgets('the overlay is drawn over the whole upright output', (
    tester,
  ) async {
    final img.Image overlay = img.Image(width: 10, height: 20, numChannels: 4);
    img.fill(overlay, color: img.ColorRgba8(0, 0, 0, 0));
    img.fillRect(
      overlay,
      x1: 0,
      y1: 0,
      x2: 9,
      y2: 9,
      color: img.ColorRgba8(0, 255, 0, 255),
    );

    final img.Image result = await render(
      tester,
      job(
        rotateTurns: 1,
        width: 20,
        height: 40,
        overlayPng: img.encodePng(overlay),
      ),
    );

    final img.Pixel top = result.getPixel(10, 5);
    expect(top.g, greaterThan(200));
    expect(top.r, lessThan(60));
    expect(isBlue(result.getPixel(10, 35)), isTrue);
  });

  testWidgets('a square photo sits in the middle of a 9:16 frame with black '
      'bars, and the overlay covers the bars too', (tester) async {
    final img.Image overlay = img.Image(width: 36, height: 64, numChannels: 4);
    img.fill(overlay, color: img.ColorRgba8(0, 0, 0, 0));
    img.fillRect(
      overlay,
      x1: 0,
      y1: 0,
      x2: 35,
      y2: 7,
      color: img.ColorRgba8(0, 255, 0, 255),
    );

    final img.Image result = await render(
      tester,
      job(
        crop: const ui.Rect.fromLTWH(0.5, 0, 0.5, 1),
        width: 36,
        height: 64,
        placement: const ui.Rect.fromLTWH(0, 14, 36, 36),
        overlayPng: img.encodePng(overlay),
      ),
    );

    expect((result.width, result.height), (36, 64));
    expect(isGreen(result.getPixel(18, 3)), isTrue);
    expect(isBlack(result.getPixel(18, 11)), isTrue);
    expect(isBlue(result.getPixel(18, 32)), isTrue);
    expect(isBlack(result.getPixel(18, 58)), isTrue);
  });

  testWidgets('a turned photo is drawn turned inside its place', (
    tester,
  ) async {
    final img.Image result = await render(
      tester,
      job(
        rotateTurns: 1,
        width: 36,
        height: 64,
        placement: const ui.Rect.fromLTWH(8, 16, 20, 40),
      ),
    );

    expect(isBlack(result.getPixel(3, 32)), isTrue);
    expect(isRed(result.getPixel(18, 22)), isTrue);
    expect(isBlue(result.getPixel(18, 50)), isTrue);
    expect(isBlack(result.getPixel(18, 61)), isTrue);
  });
}
