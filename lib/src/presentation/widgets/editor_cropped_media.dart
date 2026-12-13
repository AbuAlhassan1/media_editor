import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/media_crop.dart';
import '../../domain/entities/media_edit.dart';
import '../../domain/entities/media_editor_input.dart';
import 'editor_media.dart';

@internal
class EditorCroppedMedia extends StatelessWidget {
  const EditorCroppedMedia({
    required this.input,
    required this.edit,
    required this.size,
    super.key,
  });

  final MediaEditorInput input;
  final MediaEdit edit;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final MediaCrop view = edit.crop.turned(edit.rotateTurns);
    final double width = size.width / view.width;
    final double height = size.height / view.height;

    return ClipRect(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PositionedDirectional(
              start: -view.left * width,
              top: -view.top * height,
              width: width,
              height: height,
              child: EditorMedia(input: input, edit: edit),
            ),
          ],
        ),
      ),
    );
  }
}
