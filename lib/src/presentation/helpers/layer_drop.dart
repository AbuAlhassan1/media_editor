import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

@internal
abstract final class LayerDrop {
  static bool isOver(GlobalKey target, Offset globalPoint) {
    final RenderObject? render = target.currentContext?.findRenderObject();
    if (render is! RenderBox || !render.attached || !render.hasSize) {
      return false;
    }
    final Offset origin = render.localToGlobal(Offset.zero);
    return (origin & render.size).contains(globalPoint);
  }
}
