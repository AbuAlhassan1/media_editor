import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_text_color.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_text_colors.dart';

@internal
class TextColorSwatches extends StatelessWidget {
  const TextColorSwatches({super.key});

  static const double size = 30;

  @override
  Widget build(BuildContext context) {
    final EditorTextColor selected = context
        .select<MediaEditorBloc, EditorTextColor>(
          (bloc) => bloc.state.textDraft?.color ?? EditorTextColor.white,
        );
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final EditorTextColor color in EditorTextColor.values)
          config.components.pressable(
            label: config.strings.color(color),
            selected: color == selected,
            shape: CircleBorder(
              side: BorderSide(
                color: config.theme.frame,
                width:
                    (color == selected
                        ? config.theme.frameWidth * 2
                        : config.theme.frameWidth) *
                    scale,
              ),
            ),
            color: EditorTextColors.of(config.theme, color),
            slop: EdgeInsets.all(config.components.slopFor(size * scale)),
            onPressed: () => bloc.add(MediaEditorTextColorSelected(color)),
            child: SizedBox.square(dimension: size * scale),
          ),
      ],
    );
  }
}
