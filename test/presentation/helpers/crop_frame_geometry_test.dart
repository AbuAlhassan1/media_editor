import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/presentation/helpers/crop_frame_geometry.dart';
import 'package:media_editor/src/presentation/helpers/crop_handle.dart';

void main() {
  const Rect bounds = Rect.fromLTWH(0, 0, 300, 400);
  const Rect crop = Rect.fromLTWH(50, 50, 200, 200);

  test('a touch finds the corner, then the edge, then the inside', () {
    expect(
      CropFrameGeometry.handleAt(
        crop,
        const Offset(52, 48),
        reach: 24,
        keepsRatio: false,
      ),
      CropHandle.northWest,
    );
    expect(
      CropFrameGeometry.handleAt(
        crop,
        const Offset(150, 250),
        reach: 24,
        keepsRatio: false,
      ),
      CropHandle.south,
    );
    expect(
      CropFrameGeometry.handleAt(
        crop,
        const Offset(150, 150),
        reach: 24,
        keepsRatio: false,
      ),
      CropHandle.move,
    );
    expect(
      CropFrameGeometry.handleAt(
        crop,
        const Offset(290, 390),
        reach: 24,
        keepsRatio: false,
      ),
      isNull,
    );
  });

  test('with a fixed aspect an edge moves the crop instead', () {
    expect(
      CropFrameGeometry.handleAt(
        crop,
        const Offset(150, 248),
        reach: 24,
        keepsRatio: true,
      ),
      CropHandle.move,
    );
  });

  test('moving stops at the media edges', () {
    expect(
      CropFrameGeometry.drag(
        crop,
        CropHandle.move,
        const Offset(500, -500),
        bounds: bounds,
        minSide: 48,
      ),
      const Rect.fromLTWH(100, 0, 200, 200),
    );
  });

  test('an edge resizes one side and keeps the smallest size', () {
    expect(
      CropFrameGeometry.drag(
        crop,
        CropHandle.east,
        const Offset(-300, 0),
        bounds: bounds,
        minSide: 48,
      ),
      const Rect.fromLTWH(50, 50, 48, 200),
    );
  });

  test('a corner keeps the aspect and stays inside the media', () {
    final Rect resized = CropFrameGeometry.drag(
      crop,
      CropHandle.southEast,
      const Offset(400, 10),
      bounds: bounds,
      minSide: 48,
      ratio: 1,
    );

    expect(resized.left, 50);
    expect(resized.top, 50);
    expect(resized.width, 250);
    expect(resized.height, 250);
  });
}
