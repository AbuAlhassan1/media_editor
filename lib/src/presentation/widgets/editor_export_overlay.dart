import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../bloc/media_editor/media_editor_bloc.dart';
import '../config/media_editor_config.dart';
import '../config/media_editor_scope.dart';
import '../helpers/editor_opacity.dart';
import '../helpers/editor_spacing.dart';

@internal
class EditorExportOverlay extends StatelessWidget {
  const EditorExportOverlay({super.key});

  static const double ringSize = 44;

  @override
  Widget build(BuildContext context) {
    final MediaEditorState state = context.watch<MediaEditorBloc>().state;
    if (!state.isBusy) return const SizedBox.shrink();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final String percent = config.strings.percent(state.progress);

    return Positioned.fill(
      child: ColoredBox(
        color: config.theme.shade.withValues(alpha: EditorOpacity.dim),
        child: Center(
          child: Semantics(
            liveRegion: true,
            label: config.strings.exporting,
            value: percent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: config.components.progressRing(
                    progress: state.progress,
                    size: ringSize,
                  ),
                ),
                SizedBox(height: EditorSpacing.s12 * scale),
                ExcludeSemantics(
                  child: Text(
                    config.strings.exporting,
                    textAlign: TextAlign.center,
                    style: config.theme.status.copyWith(
                      color: config.theme.onMedia,
                    ),
                  ),
                ),
                SizedBox(height: EditorSpacing.s4 * scale),
                ExcludeSemantics(
                  child: Text(
                    percent,
                    style: config.theme.caption.copyWith(
                      color: config.theme.onMedia,
                    ),
                  ),
                ),
                if (state.exportStatus ==
                    MediaEditorExportStatus.exporting) ...[
                  SizedBox(height: EditorSpacing.s8 * scale),
                  config.components.textButton(
                    label: config.strings.cancel,
                    color: config.theme.onMedia,
                    onPressed: () => context.read<MediaEditorBloc>().add(
                      const MediaEditorExportCancelled(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
