import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/presentation/helpers/layer_gesture.dart';
import 'package:media_editor/src/presentation/helpers/layer_pose.dart';

void main() {
  const double slop = 18;

  LayerGesture grab(
    Offset position, {
    Offset center = const Offset(120, 100),
    double maxScale = 6,
  }) => LayerGesture(
    layerId: 7,
    pointer: 1,
    position: position,
    pose: LayerPose(center: center, scale: 1, rotation: 0),
    minScale: 0.25,
    maxScale: maxScale,
    slop: slop,
  );

  void expectPose(LayerPose? pose, LayerPose expected) {
    expect(pose, isNotNull);
    expect(pose!.center.dx, moreOrLessEquals(expected.center.dx));
    expect(pose.center.dy, moreOrLessEquals(expected.center.dy));
    expect(pose.scale, moreOrLessEquals(expected.scale));
    expect(pose.rotation, moreOrLessEquals(expected.rotation));
  }

  test('one finger drags and keeps the grab offset, slop included', () {
    final LayerGesture gesture = grab(
      const Offset(110, 120),
      center: const Offset(100, 100),
    );

    expect(gesture.move(1, const Offset(112, 121)), isNull);
    expect(gesture.isMoving, isFalse);

    expectPose(
      gesture.move(1, const Offset(140, 120)),
      const LayerPose(center: Offset(130, 100), scale: 1, rotation: 0),
    );
    expectPose(
      gesture.move(1, const Offset(200, 300)),
      const LayerPose(center: Offset(190, 280), scale: 1, rotation: 0),
    );
    expect(gesture.isTap, isFalse);
  });

  test('a second finger anywhere doubles the scale with the anchor fixed', () {
    final LayerGesture gesture = grab(const Offset(100, 100))
      ..add(2, const Offset(200, 100));

    expectPose(
      gesture.move(2, const Offset(300, 100)),
      const LayerPose(center: Offset(140, 100), scale: 2, rotation: 0),
    );
    expect(gesture.isTap, isFalse);
  });

  test('turning the second finger a quarter rotates about the anchor', () {
    final LayerGesture gesture = grab(const Offset(100, 100))
      ..add(2, const Offset(200, 100));

    expectPose(
      gesture.move(2, const Offset(100, 200)),
      const LayerPose(
        center: Offset(100, 120),
        scale: 1,
        rotation: math.pi / 2,
      ),
    );
  });

  test('when the anchor lifts the other finger carries on without a jump', () {
    final LayerGesture gesture = grab(const Offset(100, 100))
      ..add(2, const Offset(200, 100));
    gesture.move(2, const Offset(300, 100));

    gesture.remove(1);

    expect(gesture.isDone, isFalse);
    expectPose(
      gesture.move(2, const Offset(310, 105)),
      const LayerPose(center: Offset(150, 105), scale: 2, rotation: 0),
    );
  });

  test('the scale stops at the limit without moving the anchor', () {
    final LayerGesture gesture = grab(const Offset(100, 100), maxScale: 3)
      ..add(2, const Offset(200, 100));

    expectPose(
      gesture.move(2, const Offset(1100, 100)),
      const LayerPose(center: Offset(160, 100), scale: 3, rotation: 0),
    );
  });

  test('a third finger is ignored', () {
    final LayerGesture gesture = grab(const Offset(100, 100))
      ..add(2, const Offset(200, 100))
      ..add(3, const Offset(400, 400));

    expect(gesture.tracks(3), isFalse);
    expect(gesture.move(3, const Offset(500, 500)), isNull);
  });

  test('a press released within the slop is a tap', () {
    final LayerGesture gesture = grab(const Offset(100, 100));

    expect(gesture.move(1, const Offset(105, 104)), isNull);
    gesture.remove(1);

    expect(gesture.isDone, isTrue);
    expect(gesture.isTap, isTrue);
    expect(
      gesture.pose,
      const LayerPose(center: Offset(120, 100), scale: 1, rotation: 0),
    );
  });
}
