import 'dart:math' as math;

import 'package:meta/meta.dart';

@internal
abstract final class EditorGap {
  static double trim(double gap, double slop) => math.max(0, gap - slop);
}
