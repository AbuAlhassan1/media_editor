import 'package:meta/meta.dart';

import '../../domain/entities/editor_text_color.dart';
import '../../domain/entities/media_aspect.dart';
import '../../domain/entities/media_editor_failure_kind.dart';
import '../../domain/entities/media_filter.dart';

@internal
abstract final class EnglishMediaEditorTexts {
  static const int _secondsPerMinute = 60;
  static const int _percent = 100;
  static const int _secondDigits = 2;

  static String aspect(MediaAspect aspect) => switch (aspect) {
    MediaAspect.free => 'Free',
    MediaAspect.portrait => '9:16',
    MediaAspect.square => '1:1',
    MediaAspect.fourFive => '4:5',
  };

  static String filter(MediaFilter filter) => switch (filter) {
    MediaFilter.none => 'Original',
    MediaFilter.mono => 'B&W',
    MediaFilter.warm => 'Warm',
    MediaFilter.cool => 'Cool',
    MediaFilter.vivid => 'Vivid',
    MediaFilter.fade => 'Fade',
    MediaFilter.sepia => 'Sepia',
    MediaFilter.noir => 'Noir',
    MediaFilter.golden => 'Golden',
    MediaFilter.dramatic => 'Dramatic',
    MediaFilter.rose => 'Rose',
  };

  static String length(String duration) => 'Length, $duration';

  static String textLayer(String text) => 'Text, $text';

  static String color(EditorTextColor color) => switch (color) {
    EditorTextColor.white => 'White',
    EditorTextColor.ink => 'Dark',
    EditorTextColor.brand => 'Blue',
    EditorTextColor.sky => 'Sky blue',
    EditorTextColor.green => 'Green',
    EditorTextColor.amber => 'Orange',
    EditorTextColor.red => 'Red',
  };

  static String duration(Duration length) {
    final int seconds = length.inSeconds;
    final String rest = (seconds % _secondsPerMinute).toString().padLeft(
      _secondDigits,
      '0',
    );
    return '${seconds ~/ _secondsPerMinute}:$rest';
  }

  static String percent(double progress) =>
      '${(progress.clamp(0, 1) * _percent).round()}%';

  static String failure(MediaEditorFailureKind kind) => switch (kind) {
    MediaEditorFailureKind.media =>
      "This photo or video isn't available. Choose another one.",
    MediaEditorFailureKind.gallery =>
      "We couldn't open your photos. Try again.",
    MediaEditorFailureKind.export || MediaEditorFailureKind.cancelled =>
      "We couldn't prepare your file. Try again.",
  };
}
