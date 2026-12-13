import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../config/media_editor_components.dart';
import '../config/media_editor_icon.dart';
import '../config/media_editor_scope.dart';
import '../helpers/media_editor_handlers.dart';

@internal
class EditorCloseButton extends StatelessWidget {
  const EditorCloseButton({super.key});

  static const double size = 26;

  static double slopOf(MediaEditorComponents components) =>
      components.iconButtonSlop(size);

  @override
  Widget build(BuildContext context) {
    final MediaEditorScope scope = MediaEditorScope.of(context);
    return scope.config.components.iconButton(
      icon: MediaEditorIcon.close,
      label: scope.config.strings.close,
      size: size,
      iconSize: size,
      color: scope.config.theme.onMediaIcon,
      onPressed: () => closeMediaEditor(context),
    );
  }
}
