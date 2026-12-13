import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/media_editor.dart';

import '../../helpers/editor_harness.dart';

void main() {
  const MediaEditorStrings strings = MediaEditorStrings.english();

  test('every aspect, color and failure has an English text', () {
    for (final MediaAspect aspect in MediaAspect.values) {
      expect(strings.aspect(aspect), isNotEmpty);
    }
    for (final EditorTextColor color in EditorTextColor.values) {
      expect(strings.color(color), isNotEmpty);
    }
    for (final MediaEditorFailureKind kind in MediaEditorFailureKind.values) {
      expect(strings.failure(kind), isNotEmpty);
    }
  });

  test('the English lengths and percentages read naturally', () {
    expect(strings.duration(const Duration(seconds: 14)), '0:14');
    expect(strings.duration(const Duration(minutes: 1, seconds: 5)), '1:05');
    expect(strings.length('0:14'), 'Length, 0:14');
    expect(strings.textLayer('Hello'), 'Text, Hello');
    expect(strings.percent(0.5), '50%');
    expect(strings.percent(2), '100%');
  });

  test('the dark theme gives each text color its own color', () {
    const MediaEditorTheme theme = MediaEditorTheme.dark();

    expect(
      EditorTextColor.values.map(theme.textColor).toSet(),
      hasLength(EditorTextColor.values.length),
    );
  });

  test('the dark theme and a theme built without danger share one red', () {
    const MediaEditorTheme dark = MediaEditorTheme.dark();

    expect(dark.danger, const Color(0xFFE5484D));
    expect(testTheme().danger, dark.danger);
  });

  test('the Material config shares one scale with its components', () {
    final MediaEditorConfig config = MediaEditorConfig.material(scale: 2);

    expect(config.scale, 2);
    expect(config.components, isA<MaterialMediaEditorComponents>());
    expect((config.components as MaterialMediaEditorComponents).scale, 2);
  });
}
