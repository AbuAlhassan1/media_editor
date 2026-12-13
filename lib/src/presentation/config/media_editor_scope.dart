import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

import 'media_editor_config.dart';

@internal
class MediaEditorScope extends InheritedWidget {
  const MediaEditorScope({
    required this.config,
    required this.onClosed,
    required super.child,
    super.key,
  });

  final MediaEditorConfig config;
  final ValueChanged<bool> onClosed;

  static MediaEditorScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MediaEditorScope>()!;

  static MediaEditorScope read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MediaEditorScope>()!;

  @override
  bool updateShouldNotify(MediaEditorScope oldWidget) =>
      config != oldWidget.config || onClosed != oldWidget.onClosed;
}
