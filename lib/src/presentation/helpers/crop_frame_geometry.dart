import 'dart:math' as math;
import 'dart:ui';

import 'package:meta/meta.dart';

import 'crop_handle.dart';

@internal
abstract final class CropFrameGeometry {
  static CropHandle? handleAt(
    Rect crop,
    Offset point, {
    required double reach,
    required bool keepsRatio,
  }) {
    if (!crop.inflate(reach).contains(point)) return null;
    final bool west = (point.dx - crop.left).abs() <= reach;
    final bool east = (point.dx - crop.right).abs() <= reach;
    final bool north = (point.dy - crop.top).abs() <= reach;
    final bool south = (point.dy - crop.bottom).abs() <= reach;
    final CropHandle? corner = switch ((north, south, west, east)) {
      (true, _, true, _) => CropHandle.northWest,
      (true, _, _, true) => CropHandle.northEast,
      (_, true, true, _) => CropHandle.southWest,
      (_, true, _, true) => CropHandle.southEast,
      _ => null,
    };
    if (corner != null) return corner;
    if (!keepsRatio) {
      if (north) return CropHandle.north;
      if (south) return CropHandle.south;
      if (west) return CropHandle.west;
      if (east) return CropHandle.east;
    }
    return crop.contains(point) ? CropHandle.move : null;
  }

  static Rect drag(
    Rect start,
    CropHandle handle,
    Offset delta, {
    required Rect bounds,
    required double minSide,
    double? ratio,
  }) {
    if (handle == CropHandle.move) return _moved(start, delta, bounds);
    if (ratio != null && handle.isCorner) {
      return _resizedKeepingRatio(start, handle, delta, bounds, minSide, ratio);
    }
    return _resized(start, handle, delta, bounds, minSide);
  }

  static Rect _moved(Rect start, Offset delta, Rect bounds) {
    final double left = (start.left + delta.dx)
        .clamp(bounds.left, math.max(bounds.left, bounds.right - start.width))
        .toDouble();
    final double top = (start.top + delta.dy)
        .clamp(bounds.top, math.max(bounds.top, bounds.bottom - start.height))
        .toDouble();
    return Rect.fromLTWH(left, top, start.width, start.height);
  }

  static Rect _resized(
    Rect start,
    CropHandle handle,
    Offset delta,
    Rect bounds,
    double minSide,
  ) {
    double left = start.left;
    double top = start.top;
    double right = start.right;
    double bottom = start.bottom;
    if (handle.pullsWest) {
      left = (left + delta.dx).clamp(bounds.left, right - minSide).toDouble();
    }
    if (handle.pullsEast) {
      right = (right + delta.dx).clamp(left + minSide, bounds.right).toDouble();
    }
    if (handle.pullsNorth) {
      top = (top + delta.dy).clamp(bounds.top, bottom - minSide).toDouble();
    }
    if (handle.pullsSouth) {
      bottom = (bottom + delta.dy)
          .clamp(top + minSide, bounds.bottom)
          .toDouble();
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  static Rect _resizedKeepingRatio(
    Rect start,
    CropHandle handle,
    Offset delta,
    Rect bounds,
    double minSide,
    double ratio,
  ) {
    final Offset anchor = Offset(
      handle.pullsWest ? start.right : start.left,
      handle.pullsNorth ? start.bottom : start.top,
    );
    final double towardsX = handle.pullsWest ? -1 : 1;
    final double towardsY = handle.pullsNorth ? -1 : 1;
    final double wanted = math.max(
      start.width + delta.dx * towardsX,
      (start.height + delta.dy * towardsY) * ratio,
    );
    final double roomX = handle.pullsWest
        ? anchor.dx - bounds.left
        : bounds.right - anchor.dx;
    final double roomY = handle.pullsNorth
        ? anchor.dy - bounds.top
        : bounds.bottom - anchor.dy;
    final double smallest = math.max(minSide, minSide * ratio);
    final double width = math
        .max(smallest, math.min(wanted, math.min(roomX, roomY * ratio)))
        .toDouble();
    final double height = width / ratio;
    return Rect.fromPoints(
      anchor,
      Offset(anchor.dx + width * towardsX, anchor.dy + height * towardsY),
    );
  }
}
