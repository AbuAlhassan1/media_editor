import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/domain/entities/media_aspect.dart';
import 'package:media_editor/src/domain/entities/media_canvas.dart';
import 'package:media_editor/src/domain/entities/media_crop.dart';
import 'package:media_editor/src/domain/entities/media_edit.dart';
import 'package:media_editor/src/domain/entities/media_info.dart';

void main() {
  const MediaInfo longVideo = MediaInfo(
    width: 1080,
    height: 1920,
    duration: Duration(seconds: 90),
  );
  const MediaInfo shortVideo = MediaInfo(
    width: 1920,
    height: 1080,
    duration: Duration(seconds: 20),
  );
  const MediaInfo photo = MediaInfo(width: 4000, height: 3000);

  group('trim', () {
    test('a long video starts trimmed to the sixty second limit', () {
      final MediaEdit edit = MediaEdit.initial(longVideo);

      expect(edit.trimStart, Duration.zero);
      expect(edit.trimEnd, const Duration(seconds: 60));
      expect(edit.length, MediaEdit.maxLength);
    });

    test('a long video starts trimmed to the limit it is given', () {
      final MediaEdit edit = MediaEdit.initial(
        longVideo,
        limit: const Duration(seconds: 20),
      );

      expect(edit.trimStart, Duration.zero);
      expect(edit.trimEnd, const Duration(seconds: 20));
    });

    test('the handles cannot select more than the limit they are given', () {
      const Duration limit = Duration(seconds: 20);
      final MediaEdit edit = MediaEdit.initial(longVideo, limit: limit)
          .withTrimStart(const Duration(seconds: 10), longVideo, limit: limit)
          .withTrimEnd(const Duration(seconds: 85), longVideo, limit: limit);

      expect(edit.trimEnd, const Duration(seconds: 30));
      expect(
        edit.withTrimStart(Duration.zero, longVideo, limit: limit).trimStart,
        const Duration(seconds: 10),
      );
    });

    test('a limit under one second still keeps one second', () {
      final MediaEdit edit = MediaEdit.initial(longVideo, limit: Duration.zero);

      expect(edit.length, MediaEdit.minLength);
    });

    test('a short video starts with all of it', () {
      expect(
        MediaEdit.initial(shortVideo).trimEnd,
        const Duration(seconds: 20),
      );
    });

    test('the start never comes closer than one second to the end', () {
      final MediaEdit edit = MediaEdit.initial(shortVideo)
          .withTrimStart(const Duration(seconds: 25), shortVideo);

      expect(edit.trimStart, const Duration(seconds: 19));
      expect(edit.length, MediaEdit.minLength);
    });

    test('the end never comes closer than one second to the start', () {
      final MediaEdit edit = MediaEdit.initial(shortVideo)
          .withTrimStart(const Duration(seconds: 5), shortVideo)
          .withTrimEnd(const Duration(seconds: 2), shortVideo);

      expect(edit.trimEnd, const Duration(seconds: 6));
    });

    test(
      'the end never goes past the video or sixty seconds from the start',
      () {
        final MediaEdit edit = MediaEdit.initial(longVideo)
            .withTrimStart(const Duration(seconds: 10), longVideo)
            .withTrimEnd(const Duration(seconds: 85), longVideo);

        expect(edit.trimEnd, const Duration(seconds: 70));
        expect(
          MediaEdit.initial(shortVideo)
              .withTrimEnd(const Duration(seconds: 30), shortVideo)
              .trimEnd,
          const Duration(seconds: 20),
        );
      },
    );

    test(
      'the start never goes back more than sixty seconds before the end',
      () {
        final MediaEdit edit = MediaEdit.initial(longVideo)
            .withTrimStart(const Duration(seconds: 20), longVideo)
            .withTrimEnd(const Duration(seconds: 80), longVideo)
            .withTrimStart(Duration.zero, longVideo);

        expect(edit.trimStart, const Duration(seconds: 20));
        expect(
          edit.withTrimStart(const Duration(seconds: -5), longVideo).trimStart,
          const Duration(seconds: 20),
        );
      },
    );

    test('a clip of one second or less cannot be trimmed', () {
      const MediaInfo tiny = MediaInfo(
        width: 10,
        height: 10,
        duration: Duration(milliseconds: 800),
      );
      final MediaEdit edit = MediaEdit.initial(tiny);

      expect(edit.withTrimStart(const Duration(seconds: 1), tiny), edit);
      expect(edit.withTrimEnd(Duration.zero, tiny), edit);
    });
  });

  group('crop and rotation', () {
    test('a square on a landscape photo is centred and full height', () {
      final MediaEdit edit = const MediaEdit().withAspect(
        MediaAspect.square,
        photo,
      );

      expect(edit.crop.width, moreOrLessEquals(0.75));
      expect(edit.crop.height, moreOrLessEquals(1));
      expect(edit.crop.left, moreOrLessEquals(0.125));
      expect(edit.mediaPixels(photo), (3000, 3000));
    });

    test('9:16 on a landscape photo turned once fits the turned frame', () {
      final MediaEdit edit = const MediaEdit()
          .rotated(photo)
          .withAspect(MediaAspect.portrait, photo);
      final MediaCrop view = edit.crop.turned(edit.rotateTurns);
      final (double width, double height) = edit.viewSize(photo);

      expect(edit.rotateTurns, 1);
      expect((width, height), (3000.0, 4000.0));
      expect(
        view.width * width / (view.height * height),
        moreOrLessEquals(9 / 16),
      );
      expect(view.height, moreOrLessEquals(1));
      final (int mediaWidth, int mediaHeight) = edit.mediaPixels(photo);
      expect(mediaWidth / mediaHeight, moreOrLessEquals(9 / 16, epsilon: 0.01));
      expect(edit.canvas(photo).mediaWidth, moreOrLessEquals(1080, epsilon: 1));
    });

    test('turning with a fixed aspect fits it again for every turn', () {
      MediaEdit edit = const MediaEdit().withAspect(
        MediaAspect.fourFive,
        photo,
      );
      for (int turn = 1; turn <= 4; turn++) {
        edit = edit.rotated(photo);
        final (int width, int height) = edit.mediaPixels(photo);
        expect(edit.rotateTurns, turn % 4);
        expect(width / height, moreOrLessEquals(4 / 5, epsilon: 0.01));
      }
    });

    test('turning with the free aspect keeps the same part of the media', () {
      const MediaCrop crop = MediaCrop(
        left: 0.1,
        top: 0.1,
        width: 0.5,
        height: 0.5,
      );
      final MediaEdit edit = const MediaEdit().withCrop(crop).rotated(photo);

      expect(edit.crop, crop);
      expect(edit.rotateTurns, 1);
    });

    test('choosing free keeps the crop that was there', () {
      final MediaEdit square = const MediaEdit().withAspect(
        MediaAspect.square,
        photo,
      );

      expect(square.withAspect(MediaAspect.free, photo).crop, square.crop);
    });
  });

  group('canvas', () {
    void expectCentred(MediaCanvas canvas) {
      expect(
        canvas.mediaLeft * 2 + canvas.mediaWidth,
        moreOrLessEquals(canvas.width.toDouble()),
      );
      expect(
        canvas.mediaTop * 2 + canvas.mediaHeight,
        moreOrLessEquals(canvas.height.toDouble()),
      );
    }

    test('a square photo sits in the middle of a 9:16 canvas with bars above '
        'and below', () {
      final MediaCanvas canvas = const MediaEdit()
          .withAspect(MediaAspect.square, photo)
          .canvas(photo);

      expect((canvas.width, canvas.height), (1080, 1920));
      expect(canvas.mediaWidth, moreOrLessEquals(1080));
      expect(canvas.mediaHeight, moreOrLessEquals(1080));
      expect(canvas.mediaLeft, moreOrLessEquals(0));
      expect(canvas.mediaTop, moreOrLessEquals(420));
    });

    test('a square that is small stays at its own size', () {
      const MediaInfo small = MediaInfo(width: 720, height: 720);

      final MediaCanvas canvas = const MediaEdit().canvas(small);

      expect((canvas.width, canvas.height), (720, 1280));
      expect(canvas.mediaWidth, moreOrLessEquals(720));
      expect(canvas.mediaTop, moreOrLessEquals(280));
    });

    test('a landscape clip fills the width with bars above and below', () {
      final MediaCanvas canvas = const MediaEdit().canvas(shortVideo);

      expect((canvas.width, canvas.height), (1080, 1920));
      expect(canvas.mediaWidth, moreOrLessEquals(1080));
      expect(canvas.mediaHeight, moreOrLessEquals(607.5));
      expectCentred(canvas);
    });

    test('a 9:16 clip fills the whole canvas', () {
      final MediaCanvas canvas = const MediaEdit().canvas(longVideo);

      expect(
        canvas,
        const MediaCanvas(
          width: 1080,
          height: 1920,
          mediaLeft: 0,
          mediaTop: 0,
          mediaWidth: 1080,
          mediaHeight: 1920,
        ),
      );
    });

    test('a tall media fills the height with bars at the sides', () {
      const MediaInfo tall = MediaInfo(width: 1000, height: 3000);

      final MediaCanvas canvas = const MediaEdit().canvas(tall);

      expect((canvas.width, canvas.height), (1080, 1920));
      expect(canvas.mediaHeight, moreOrLessEquals(1920));
      expect(canvas.mediaWidth, moreOrLessEquals(640));
      expectCentred(canvas);
    });

    test('an odd number of turns places the turned media', () {
      final MediaCanvas straight = const MediaEdit().canvas(shortVideo);
      final MediaCanvas turned = const MediaEdit()
          .rotated(shortVideo)
          .canvas(shortVideo);

      expect(
        straight.mediaWidth / straight.mediaHeight,
        moreOrLessEquals(16 / 9),
      );
      expect((turned.width, turned.height), (1080, 1920));
      expect(turned.mediaWidth, moreOrLessEquals(1080));
      expect(turned.mediaHeight, moreOrLessEquals(1920));
    });

    test('the canvas is 9:16 with even sides, never bigger than 1080 by '
        '1920, and never upscales the media', () {
      const MediaInfo clip = MediaInfo(width: 3001, height: 4001);
      for (final MediaCrop crop in const [
        MediaCrop.full,
        MediaCrop(left: 0.13, top: 0.21, width: 0.37, height: 0.29),
        MediaCrop(left: 0, top: 0, width: 0.1, height: 0.1),
      ]) {
        for (int turns = 0; turns < 4; turns++) {
          final MediaEdit edit = MediaEdit(crop: crop, rotateTurns: turns);
          final (int mediaWidth, int mediaHeight) = edit.mediaPixels(clip);
          final MediaCanvas canvas = edit.canvas(clip);

          expect(mediaWidth.isEven && mediaHeight.isEven, isTrue);
          expect(canvas.width.isEven && canvas.height.isEven, isTrue);
          expect(canvas.width * 16, canvas.height * 9);
          expect(canvas.width, lessThanOrEqualTo(MediaEdit.maxCanvasWidth));
          expect(canvas.mediaWidth, lessThanOrEqualTo(mediaWidth + 0.001));
          expect(canvas.mediaHeight, lessThanOrEqualTo(mediaHeight + 0.001));
          expect(
            canvas.mediaWidth / canvas.mediaHeight,
            moreOrLessEquals(mediaWidth / mediaHeight),
          );
          expectCentred(canvas);
        }
      }
    });

    test('a tiny media gets the smallest canvas', () {
      const MediaInfo tiny = MediaInfo(width: 4, height: 4);

      final MediaCanvas canvas = const MediaEdit().canvas(tiny);

      expect((canvas.width, canvas.height), (18, 32));
      expectCentred(canvas);
    });
  });
}
