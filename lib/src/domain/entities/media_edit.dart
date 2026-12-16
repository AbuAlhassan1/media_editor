import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import 'media_aspect.dart';
import 'media_canvas.dart';
import 'media_crop.dart';
import 'media_editor_limits.dart';
import 'media_filter.dart';
import 'editor_layer.dart';
import 'media_info.dart';

@internal
class MediaEdit extends Equatable {
  const MediaEdit({
    this.trimStart = Duration.zero,
    this.trimEnd = Duration.zero,
    this.crop = MediaCrop.full,
    this.rotateTurns = 0,
    this.aspect = MediaAspect.free,
    this.filter = MediaFilter.none,
    this.layers = const [],
  });

  factory MediaEdit.initial(MediaInfo media, {Duration limit = maxLength}) =>
      MediaEdit(trimEnd: _earlier(media.duration, _later(limit, minLength)));

  static const Duration minLength = MediaEditorLimits.minVideoLength;
  static const Duration maxLength = MediaEditorLimits.defaultMaxVideoLength;
  static const int canvasWidthParts = 9;
  static const int canvasHeightParts = 16;
  static const int maxCanvasWidth = 1080;
  static const int _evenStep = 2;
  static const int _canvasStep = canvasWidthParts * _evenStep;

  final Duration trimStart;
  final Duration trimEnd;
  final MediaCrop crop;
  final int rotateTurns;
  final MediaAspect aspect;
  final MediaFilter filter;
  final List<EditorLayer> layers;

  Duration get length => trimEnd - trimStart;

  MediaEdit withTrimStart(
    Duration value,
    MediaInfo media, {
    Duration limit = maxLength,
  }) {
    if (media.duration <= minLength) return this;
    final Duration lower = _later(
      Duration.zero,
      trimEnd - _later(limit, minLength),
    );
    return copyWith(trimStart: _clamp(value, lower, trimEnd - minLength));
  }

  MediaEdit withTrimEnd(
    Duration value,
    MediaInfo media, {
    Duration limit = maxLength,
  }) {
    if (media.duration <= minLength) return this;
    final Duration upper = _earlier(
      media.duration,
      trimStart + _later(limit, minLength),
    );
    return copyWith(trimEnd: _clamp(value, trimStart + minLength, upper));
  }

  MediaEdit withCrop(MediaCrop value) => copyWith(crop: value.clamped());

  MediaEdit withAspect(MediaAspect value, MediaInfo media) => copyWith(
    aspect: value,
    crop: value == MediaAspect.free ? crop : _fitted(value, rotateTurns, media),
  );

  MediaEdit rotated(MediaInfo media) {
    final int turns = (rotateTurns + 1) % MediaCrop.quarterTurns;
    return copyWith(
      rotateTurns: turns,
      crop: aspect == MediaAspect.free ? crop : _fitted(aspect, turns, media),
    );
  }

  (double, double) viewSize(MediaInfo media) => rotateTurns.isOdd
      ? (media.height.toDouble(), media.width.toDouble())
      : (media.width.toDouble(), media.height.toDouble());

  (int, int, int, int) cropPixels(MediaInfo media) {
    final int width = _evenSize(crop.width * media.width, media.width);
    final int height = _evenSize(crop.height * media.height, media.height);
    final int x = _evenOffset(crop.left * media.width, media.width - width);
    final int y = _evenOffset(crop.top * media.height, media.height - height);
    return (x, y, width, height);
  }

  (int, int) mediaPixels(MediaInfo media) {
    final (int _, int _, int width, int height) = cropPixels(media);
    return rotateTurns.isOdd ? (height, width) : (width, height);
  }

  MediaCanvas canvas(MediaInfo media) {
    final (int mediaWidth, int mediaHeight) = mediaPixels(media);
    final double native = math.max(
      mediaWidth.toDouble(),
      mediaHeight * canvasWidthParts / canvasHeightParts,
    );
    final int steps = math.max(
      1,
      (math.min(native, maxCanvasWidth.toDouble()) / _canvasStep).floor(),
    );
    final int width = steps * _canvasStep;
    final int height = width * canvasHeightParts ~/ canvasWidthParts;
    final double scale = math.min(width / mediaWidth, height / mediaHeight);
    final double placedWidth = mediaWidth * scale;
    final double placedHeight = mediaHeight * scale;
    return MediaCanvas(
      width: width,
      height: height,
      mediaLeft: (width - placedWidth) / 2,
      mediaTop: (height - placedHeight) / 2,
      mediaWidth: placedWidth,
      mediaHeight: placedHeight,
    );
  }

  MediaEdit copyWith({
    Duration? trimStart,
    Duration? trimEnd,
    MediaCrop? crop,
    int? rotateTurns,
    MediaAspect? aspect,
    MediaFilter? filter,
    List<EditorLayer>? layers,
  }) {
    return MediaEdit(
      trimStart: trimStart ?? this.trimStart,
      trimEnd: trimEnd ?? this.trimEnd,
      crop: crop ?? this.crop,
      rotateTurns: rotateTurns ?? this.rotateTurns,
      aspect: aspect ?? this.aspect,
      filter: filter ?? this.filter,
      layers: layers ?? this.layers,
    );
  }

  static int _even(double value) =>
      math.max(_evenStep, (value / _evenStep).floor() * _evenStep);

  static int _evenSize(double value, int limit) {
    final int largest = math.max(_evenStep, limit - limit % _evenStep);
    return _even(value).clamp(_evenStep, largest);
  }

  static int _evenOffset(double value, int limit) =>
      ((value / _evenStep).floor() * _evenStep).clamp(0, math.max(0, limit));

  static MediaCrop _fitted(MediaAspect aspect, int turns, MediaInfo media) {
    final double? ratio = aspect.ratio;
    if (ratio == null) return MediaCrop.full;
    final bool swaps = turns.isOdd;
    final double width = (swaps ? media.height : media.width).toDouble();
    final double height = (swaps ? media.width : media.height).toDouble();
    final MediaCrop view = width / height > ratio
        ? MediaCrop.centred(width: height * ratio / width, height: 1)
        : MediaCrop.centred(width: 1, height: width / ratio / height);
    return view.unturned(turns);
  }

  static Duration _clamp(Duration value, Duration lower, Duration upper) =>
      _earlier(_later(value, lower), upper);

  static Duration _later(Duration a, Duration b) => a > b ? a : b;

  static Duration _earlier(Duration a, Duration b) => a < b ? a : b;

  @override
  List<Object?> get props => [
    trimStart,
    trimEnd,
    crop,
    rotateTurns,
    aspect,
    filter,
    layers,
  ];
}
