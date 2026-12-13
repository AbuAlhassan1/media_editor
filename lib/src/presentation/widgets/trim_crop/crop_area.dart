import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/media_edit.dart';
import '../../../domain/entities/media_editor_input.dart';
import '../../../domain/entities/media_info.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../helpers/media_editor_handlers.dart';
import '../editor_media.dart';
import 'crop_frame.dart';

@internal
class CropArea extends StatelessWidget {
  const CropArea({
    required this.input,
    required this.media,
    required this.edit,
    super.key,
  });

  final MediaEditorInput input;
  final MediaInfo media;
  final MediaEdit edit;

  @override
  Widget build(BuildContext context) {
    final (double width, double height) = edit.viewSize(media);
    final int turns = edit.rotateTurns;

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size area = constraints.biggest;
        final Size fitted = applyBoxFit(
          BoxFit.contain,
          Size(width, height),
          area,
        ).destination;
        final Rect mediaRect = Alignment.center.inscribe(
          fitted,
          Offset.zero & area,
        );

        return Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              PositionedDirectional(
                start: mediaRect.left,
                top: mediaRect.top,
                width: mediaRect.width,
                height: mediaRect.height,
                child: EditorMedia(input: input, edit: edit),
              ),
              Positioned.fill(
                child: CropFrame(
                  mediaRect: mediaRect,
                  crop: edit.crop.turned(turns),
                  ratio: edit.aspect.ratio,
                  onTap: input.isVideo
                      ? () => toggleEditorVideo(context)
                      : null,
                  onChanged: (crop) => context.read<MediaEditorBloc>().add(
                    MediaEditorCropChanged(crop.unturned(turns)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
