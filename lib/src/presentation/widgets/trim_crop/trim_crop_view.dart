import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_step.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_button.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_gap.dart';
import '../../helpers/editor_spacing.dart';
import '../editor_close_button.dart';
import '../editor_media_shade.dart';
import 'crop_area.dart';
import 'editor_aspect_chips.dart';
import '../decorate/editor_filter_tiles.dart';
import 'editor_filter_chips.dart';
import 'trim_bar.dart';
import 'trim_length.dart';

@internal
class TrimCropView extends StatelessWidget {
  const TrimCropView({super.key});

  static const double headerHeight = 48;

  @override
  Widget build(BuildContext context) {
    final MediaEditorState state = context.watch<MediaEditorBloc>().state;
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final Widget cropArea = CropArea(
      input: state.input!,
      media: state.media!,
      edit: state.edit,
    );

    if (config.fullScreenCrop) {
      return Stack(
        fit: StackFit.expand,
        children: [
          cropArea,
          const EditorMediaShade(),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(config),
                const Spacer(),
                ..._controls(state, config),
                Padding(
                  padding: _nextPadding(config),
                  child: Row(
                    children: [
                      Expanded(
                        child: EditorAspectChips.isShown(config)
                            ? const EditorAspectChips()
                            : const SizedBox.shrink(),
                      ),
                      SizedBox(width: EditorSpacing.s8 * scale),
                      _next(context, config),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(config),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: EditorSpacing.s16 * scale,
                vertical: EditorSpacing.s12 * scale,
              ),
              child: cropArea,
            ),
          ),
          if (EditorAspectChips.isShown(config)) ...[
            Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: EditorSpacing.s16 * scale,
              ),
              child: const EditorAspectChips(),
            ),
            SizedBox(height: EditorSpacing.s8 * scale),
          ],
          ..._controls(state, config),
          Padding(
            padding: _nextPadding(config),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _next(context, config),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(MediaEditorConfig config) {
    final double scale = config.scale;
    return SizedBox(
      height: headerHeight * scale,
      child: Stack(
        children: [
          Center(
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: EditorSpacing.s64 * scale,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  config.strings.trimTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: config.theme.title.copyWith(
                    color: config.theme.onMedia,
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: EditorGap.trim(
              EditorSpacing.s16 * scale,
              EditorCloseButton.slopOf(config.components),
            ),
            top: 0,
            bottom: 0,
            child: const Center(child: EditorCloseButton()),
          ),
        ],
      ),
    );
  }

  List<Widget> _controls(MediaEditorState state, MediaEditorConfig config) {
    final double scale = config.scale;
    return [
      if (!config.filtersOnDecorate)
        if (config.filterPreviews)
          const EditorFilterTiles()
        else
          Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: EditorSpacing.s16 * scale,
            ),
            child: const EditorFilterChips(),
          ),
      if (state.isVideo) ...[
        if (!config.filtersOnDecorate)
          SizedBox(height: EditorSpacing.s16 * scale),
        const TrimLength(),
        SizedBox(height: EditorSpacing.s8 * scale),
        Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: EditorSpacing.s16 * scale,
          ),
          child: const TrimBar(),
        ),
      ],
    ];
  }

  EdgeInsetsDirectional _nextPadding(MediaEditorConfig config) {
    final double scale = config.scale;
    final double slop = config.components.buttonSlop(
      MediaEditorButton.onDarkPill,
    );
    return EdgeInsetsDirectional.only(
      start: EditorSpacing.s16 * scale,
      end: EditorSpacing.s16 * scale,
      top: EditorGap.trim(EditorSpacing.s16 * scale, slop),
      bottom: EditorGap.trim(EditorSpacing.s16 * scale, slop),
    );
  }

  Widget _next(BuildContext context, MediaEditorConfig config) =>
      config.components.actionButton(
        style: MediaEditorButton.onDarkPill,
        label: config.strings.next,
        onPressed: () => context.read<MediaEditorBloc>().add(
          const MediaEditorStepSelected(EditorStep.decorate),
        ),
      );
}
