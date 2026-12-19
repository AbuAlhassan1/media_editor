import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_step.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_icon.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_gap.dart';
import '../../helpers/editor_spacing.dart';
import '../../helpers/media_editor_handlers.dart';
import 'editor_tool.dart';

@internal
class EditorTools extends StatelessWidget {
  const EditorTools({this.filtersOpen = false, this.onFilters, super.key});

  /// Whether the filters are shown, which marks the filters tool.
  final bool filtersOpen;

  /// Shows or hides the filters; the filters tool shows only when set.
  final VoidCallback? onFilters;

  @override
  Widget build(BuildContext context) {
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: EditorGap.trim(
        (config.toolLabels ? EditorSpacing.s14 : EditorSpacing.s12) * scale,
        EditorTool.slopOf(config) * 2,
      ),
      children: [
        EditorTool(
          text: config.strings.textGlyph,
          label: config.strings.text,
          onPressed: () => bloc.add(const MediaEditorTextStarted()),
        ),
        if (onFilters case final VoidCallback toggle)
          EditorTool(
            icon: MediaEditorIcon.filter,
            label: config.strings.filters,
            selected: filtersOpen,
            onPressed: toggle,
          ),
        EditorTool(
          icon: MediaEditorIcon.sticker,
          label: config.strings.stickers,
          onPressed: () => openStickerSheet(context),
        ),
        EditorTool(
          icon: MediaEditorIcon.crop,
          label: config.strings.trimTitle,
          onPressed: () =>
              bloc.add(const MediaEditorStepSelected(EditorStep.trimCrop)),
        ),
      ],
    );
  }
}
