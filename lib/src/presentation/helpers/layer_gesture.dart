import 'dart:math' as math;
import 'dart:ui';

import 'package:meta/meta.dart';

import 'layer_pose.dart';

@internal
class LayerGesture {
  LayerGesture({
    required this.layerId,
    required int pointer,
    required Offset position,
    required this._pose,
    required this.minScale,
    required this.maxScale,
    required this.slop,
  }) : _origin = position {
    _pointers[pointer] = position;
    _order.add(pointer);
    _rebase();
  }

  static const double _minSpan = 1;

  final int layerId;
  final double minScale;
  final double maxScale;
  final double slop;

  final Map<int, Offset> _pointers = <int, Offset>{};
  final List<int> _order = <int>[];
  final Offset _origin;
  LayerPose _pose;
  late LayerPose _base;
  late Offset _anchorStart;
  Offset? _secondStart;
  bool _moved = false;
  bool _pinched = false;

  LayerPose get pose => _pose;

  bool get isMoving => _moved || _pinched;

  bool get isTap => !_moved && !_pinched;

  bool get isDone => _pointers.isEmpty;

  int? get anchor => _order.firstOrNull;

  bool tracks(int pointer) => _pointers.containsKey(pointer);

  void add(int pointer, Offset position) {
    if (_pointers.length >= 2) return;
    _pointers[pointer] = position;
    _order.add(pointer);
    _pinched = true;
    _rebase();
  }

  LayerPose? move(int pointer, Offset position) {
    if (!tracks(pointer)) return null;
    _pointers[pointer] = position;
    if (!_moved && (position - _origin).distance > slop) _moved = true;
    if (!isMoving) return null;
    _pose = _poseNow();
    return _pose;
  }

  void remove(int pointer) {
    if (_pointers.remove(pointer) == null) return;
    _order.remove(pointer);
    if (_pointers.isNotEmpty) _rebase();
  }

  void _rebase() {
    _base = _pose;
    _anchorStart = _pointers[_order.first]!;
    _secondStart = _order.length > 1 ? _pointers[_order[1]] : null;
  }

  LayerPose _poseNow() {
    final Offset anchor = _pointers[_order.first]!;
    final Offset? secondStart = _secondStart;
    if (secondStart == null || _order.length < 2) {
      return _base.copyWith(center: _base.center + (anchor - _anchorStart));
    }
    final Offset second = _pointers[_order[1]]!;
    final Offset startSpan = secondStart - _anchorStart;
    final Offset span = second - anchor;
    if (startSpan.distance < _minSpan || span.distance < _minSpan) {
      return _base.copyWith(center: _base.center + (anchor - _anchorStart));
    }
    final double scale = (_base.scale * span.distance / startSpan.distance)
        .clamp(minScale, maxScale)
        .toDouble();
    final double ratio = scale / _base.scale;
    final double turn = span.direction - startSpan.direction;
    final Offset grip = _base.center - _anchorStart;
    final Offset turned = Offset(
      grip.dx * math.cos(turn) - grip.dy * math.sin(turn),
      grip.dx * math.sin(turn) + grip.dy * math.cos(turn),
    );
    return LayerPose(
      center: anchor + turned * ratio,
      scale: scale,
      rotation: _base.rotation + turn,
    );
  }
}
