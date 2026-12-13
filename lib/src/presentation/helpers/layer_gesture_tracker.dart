import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/editor_layer.dart';
import '../bloc/media_editor/media_editor_bloc.dart';
import 'layer_drop.dart';
import 'layer_gesture.dart';
import 'layer_pose.dart';

@internal
class LayerGestureTracker {
  LayerGestureTracker({
    required this._bloc,
    required this._canvasKey,
    required this._trashKey,
  });

  final MediaEditorBloc _bloc;
  final GlobalKey _canvasKey;
  final GlobalKey _trashKey;
  final Map<int, Offset> _taps = <int, Offset>{};
  final Map<int, Offset> _positions = <int, Offset>{};
  LayerGesture? _gesture;
  (int, int)? _grab;
  bool _dragging = false;
  bool _overTrash = false;

  void grab(int layerId, int pointer) => _grab = (pointer, layerId);

  void down(PointerDownEvent event) {
    final (int, int)? grab = _grab;
    _grab = null;
    final RenderBox? canvas = _canvas();
    final LayerGesture? gesture = _gesture;
    if (gesture != null) {
      if (canvas != null) {
        gesture.add(event.pointer, canvas.globalToLocal(event.position));
        if (gesture.tracks(event.pointer)) {
          _positions[event.pointer] = event.position;
        }
      }
      return;
    }
    if (grab != null && grab.$1 == event.pointer && canvas != null) {
      final LayerGesture? started = _start(grab.$2, event, canvas);
      if (started != null) {
        _gesture = started;
        _dragging = false;
        _positions
          ..clear()
          ..[event.pointer] = event.position;
        return;
      }
    }
    _taps[event.pointer] = event.position;
  }

  void move(PointerMoveEvent event) {
    final Offset? tap = _taps[event.pointer];
    if (tap != null && (event.position - tap).distance > kTouchSlop) {
      _taps.remove(event.pointer);
    }
    final LayerGesture? gesture = _gesture;
    if (gesture != null && gesture.tracks(event.pointer)) {
      _positions[event.pointer] = event.position;
    }
    final RenderBox? canvas = _canvas();
    if (gesture == null || canvas == null) return;
    final LayerPose? pose = gesture.move(
      event.pointer,
      canvas.globalToLocal(event.position),
    );
    if (pose == null) return;
    if (!_dragging) {
      _dragging = true;
      _overTrash = false;
      _bloc.add(MediaEditorLayerDragStarted(gesture.layerId));
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => _checkTrashAfterStart(gesture),
      );
    }
    _bloc.add(
      MediaEditorLayerMoved(
        layerId: gesture.layerId,
        centerX: pose.center.dx / canvas.size.width,
        centerY: pose.center.dy / canvas.size.height,
        scale: pose.scale,
        rotation: pose.rotation,
      ),
    );
    if (event.pointer == gesture.anchor) _trackTrash(event.position);
  }

  void up(PointerEvent event) {
    final LayerGesture? gesture = _gesture;
    if (_taps.remove(event.pointer) != null) {
      if (gesture == null && event is PointerUpEvent) {
        _bloc.add(const MediaEditorLayerSelected(null));
      }
      return;
    }
    if (gesture == null || !gesture.tracks(event.pointer)) return;
    gesture.remove(event.pointer);
    _positions.remove(event.pointer);
    if (!gesture.isDone) {
      if (_dragging) _trackAnchor(gesture);
      return;
    }
    _gesture = null;
    _positions.clear();
    if (gesture.isTap) {
      if (event is PointerUpEvent) _tapped(gesture.layerId);
      return;
    }
    _dragging = false;
    _overTrash = false;
    _bloc.add(
      MediaEditorLayerDragEnded(
        remove:
            event is PointerUpEvent &&
            LayerDrop.isOver(_trashKey, event.position),
      ),
    );
  }

  void dispose() {
    _gesture = null;
    _dragging = false;
    _positions.clear();
    _taps.clear();
  }

  void _checkTrashAfterStart(LayerGesture gesture) {
    if (!identical(_gesture, gesture) || !_dragging) return;
    _trackAnchor(gesture);
  }

  void _trackAnchor(LayerGesture gesture) {
    final Offset? position = _positions[gesture.anchor];
    if (position != null) _trackTrash(position);
  }

  void _trackTrash(Offset position) {
    final bool over = LayerDrop.isOver(_trashKey, position);
    if (over == _overTrash) return;
    _overTrash = over;
    _bloc.add(MediaEditorLayerOverTrashChanged(over));
  }

  LayerGesture? _start(int layerId, PointerDownEvent event, RenderBox canvas) {
    final EditorLayer? layer = _layer(layerId);
    if (layer == null || !_bloc.state.canEdit) return null;
    final Size size = canvas.size;
    return LayerGesture(
      layerId: layerId,
      pointer: event.pointer,
      position: canvas.globalToLocal(event.position),
      pose: LayerPose(
        center: Offset(layer.centerX * size.width, layer.centerY * size.height),
        scale: layer.scale,
        rotation: layer.rotation,
      ),
      minScale: MediaEditorBloc.minLayerScale,
      maxScale: MediaEditorBloc.maxLayerScale,
      slop: kTouchSlop,
    );
  }

  void _tapped(int layerId) {
    final EditorLayer? layer = _layer(layerId);
    if (layer == null) return;
    _bloc.add(
      layer is TextLayer
          ? MediaEditorTextStarted(layerId: layer.id)
          : MediaEditorStickerShapeChanged(layer.id),
    );
  }

  EditorLayer? _layer(int layerId) =>
      _bloc.state.edit.layers.where((layer) => layer.id == layerId).firstOrNull;

  RenderBox? _canvas() {
    final RenderObject? render = _canvasKey.currentContext?.findRenderObject();
    if (render is! RenderBox || !render.hasSize || render.size.isEmpty) {
      return null;
    }
    return render;
  }
}
