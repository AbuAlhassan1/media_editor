import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_layer.dart';
import '../../config/media_editor_scope.dart';
import '../../config/media_editor_theme.dart';
import '../../helpers/editor_scale.dart';
import '../../helpers/editor_spacing.dart';
import '../../helpers/editor_text_styles.dart';

@internal
class TextLayerView extends StatelessWidget {
  const TextLayerView({required this.layer, required this.maxWidth, super.key});

  final TextLayer layer;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final MediaEditorTheme theme = MediaEditorScope.of(context).config.theme;
    final double scale = EditorScale.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: EditorTextStyles.fillOf(theme, layer),
          borderRadius: BorderRadius.circular(theme.layerRadius * scale),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: EditorSpacing.s14 * scale,
            vertical: EditorSpacing.s8 * scale,
          ),
          child: Text(
            layer.text,
            textAlign: TextAlign.center,
            style: EditorTextStyles.of(theme, layer),
          ),
        ),
      ),
    );
  }
}
