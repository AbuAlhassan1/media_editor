import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/media_aspect.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_button.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';

@internal
class EditorAspectChips extends StatelessWidget {
  const EditorAspectChips({super.key});

  static bool isShown(MediaEditorConfig config) =>
      config.aspects.length > 1 || config.rotate;

  @override
  Widget build(BuildContext context) {
    final MediaAspect aspect = context.select<MediaEditorBloc, MediaAspect>(
      (bloc) => bloc.state.edit.aspect,
    );
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final bool offersAspects = config.aspects.length > 1;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: EditorSpacing.s8 * scale,
      children: [
        if (offersAspects)
          Expanded(
            child: config.components.choiceChips<MediaAspect>(
              items: config.aspects,
              value: aspect,
              itemLabel: config.strings.aspect,
              onChanged: (item) => bloc.add(MediaEditorAspectSelected(item)),
            ),
          ),
        if (config.rotate)
          config.components.actionButton(
            style: MediaEditorButton.choiceChip,
            label: config.strings.rotate,
            onPressed: () => bloc.add(const MediaEditorRotatePressed()),
          ),
      ],
    );
  }
}
