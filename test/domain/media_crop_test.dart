import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/domain/entities/media_crop.dart';

void main() {
  const MediaCrop topLeftCorner = MediaCrop(
    left: 0.1,
    top: 0.2,
    width: 0.3,
    height: 0.4,
  );

  void expectCrop(MediaCrop actual, MediaCrop expected) {
    expect(actual.left, moreOrLessEquals(expected.left));
    expect(actual.top, moreOrLessEquals(expected.top));
    expect(actual.width, moreOrLessEquals(expected.width));
    expect(actual.height, moreOrLessEquals(expected.height));
  }

  test('no turn leaves the crop where it is', () {
    expectCrop(topLeftCorner.turned(0), topLeftCorner);
    expectCrop(topLeftCorner.unturned(0), topLeftCorner);
  });

  test(
    'a clockwise quarter turn moves the top left corner to the top right',
    () {
      expectCrop(
        topLeftCorner.turned(1),
        const MediaCrop(left: 0.4, top: 0.1, width: 0.4, height: 0.3),
      );
    },
  );

  test('a half turn mirrors the crop through the centre', () {
    expectCrop(
      topLeftCorner.turned(2),
      const MediaCrop(left: 0.6, top: 0.4, width: 0.3, height: 0.4),
    );
  });

  test('three quarter turns move the top left corner to the bottom left', () {
    expectCrop(
      topLeftCorner.turned(3),
      const MediaCrop(left: 0.2, top: 0.6, width: 0.4, height: 0.3),
    );
  });

  test('turning back undoes every number of turns', () {
    for (int turns = 0; turns < 4; turns++) {
      expectCrop(topLeftCorner.turned(turns).unturned(turns), topLeftCorner);
      expectCrop(topLeftCorner.unturned(turns).turned(turns), topLeftCorner);
    }
  });

  test('four turns are a full circle', () {
    expectCrop(topLeftCorner.turned(4), topLeftCorner);
  });

  test('a crop is kept inside the media', () {
    expectCrop(
      const MediaCrop(left: 0.8, top: -0.1, width: 0.5, height: 1.2).clamped(),
      const MediaCrop(left: 0.5, top: 0, width: 0.5, height: 1),
    );
  });
}
