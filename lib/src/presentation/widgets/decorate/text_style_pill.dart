import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';
import 'editor_tool.dart';

@internal
class TextStylePill extends StatelessWidget {
  const TextStylePill({super.key});

  static const double height = 32;

  @override
  Widget build(BuildContext context) {
    final bool filled = context.select<MediaEditorBloc, bool>(
      (bloc) => bloc.state.textDraft?.filled ?? false,
    );
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final Color text = config.theme.onMedia;

    return config.components.pressable(
      label: config.strings.textBackground,
      selected: filled,
      shape: const StadiumBorder(),
      color: config.theme.shade.withValues(alpha: EditorTool.fillOpacity),
      slop: EdgeInsets.symmetric(
        vertical: config.components.slopFor(height * scale),
      ),
      onPressed: () => context.read<MediaEditorBloc>().add(
        const MediaEditorTextFillToggled(),
      ),
      child: SizedBox(
        height: height * scale,
        child: Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: EditorSpacing.s12 * scale,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: EditorSpacing.s6 * scale,
            children: [
              Text(
                config.strings.textGlyph,
                style: config.theme.toolLabel.copyWith(color: text),
              ),
              Text(
                filled ? config.strings.textFilled : config.strings.textPlain,
                style: config.theme.pillLabel.copyWith(color: text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
