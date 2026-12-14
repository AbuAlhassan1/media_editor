// The SDK's Material rather than material_ui: these widgets look up the
// Theme, MaterialLocalizations and ScaffoldMessenger of the host app's
// MaterialApp, and most apps still build it from flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../services/media_library.dart';
import '../config/media_editor_config.dart';
import '../config/media_editor_scope.dart';

@internal
class MaterialEditorGalleryCell extends StatelessWidget {
  const MaterialEditorGalleryCell({
    required this.id,
    required this.onPressed,
    super.key,
  });

  final String id;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final MediaLibrary library = context.read<MediaLibrary>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double pixelRatio = MediaQuery.devicePixelRatioOf(context);

    return Semantics(
      button: true,
      label: config.strings.sticker,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: Image(
                image: library.thumbnail(
                  id,
                  size: (constraints.maxWidth * pixelRatio).round(),
                ),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: config.theme.frame.withValues(
                    alpha: config.theme.placeholderOpacity,
                  ),
                ),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onPressed, excludeFromSemantics: true),
            ),
          ],
        ),
      ),
    );
  }
}
