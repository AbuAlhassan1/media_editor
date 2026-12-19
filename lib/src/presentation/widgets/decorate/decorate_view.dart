import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_button.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_gap.dart';
import '../../helpers/editor_spacing.dart';
import '../../helpers/layer_gesture_tracker.dart';
import '../../helpers/media_editor_handlers.dart';
import '../editor_close_button.dart';
import '../editor_media_shade.dart';
import '../trim_crop/editor_filter_chips.dart';
import 'editor_filter_tiles.dart';
import 'decorate_canvas.dart';
import 'editor_tool.dart';
import 'editor_tools.dart';
import 'text_editor_overlay.dart';
import 'trash_target.dart';

@internal
class DecorateView extends StatefulWidget {
  const DecorateView({super.key});

  static const double closeTop = 14;
  static const double toolsTop = 64;
  static const double toolsTopUnderShare = 84;

  @override
  State<DecorateView> createState() => _DecorateViewState();
}

class _DecorateViewState extends State<DecorateView> {
  final GlobalKey _canvas = GlobalKey();
  final GlobalKey _trash = GlobalKey();
  late final LayerGestureTracker _tracker;
  bool _filtersOpen = false;

  @override
  void initState() {
    super.initState();
    _tracker = LayerGestureTracker(
      bloc: context.read<MediaEditorBloc>(),
      canvasKey: _canvas,
      trashKey: _trash,
    );
  }

  @override
  void dispose() {
    _tracker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MediaEditorState state = context.watch<MediaEditorBloc>().state;
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final double shareSlop = config.components.buttonSlop(
      MediaEditorButton.onDarkPill,
    );
    final double closeSlop = EditorCloseButton.slopOf(config.components);
    final Widget share = config.components.actionButton(
      style: MediaEditorButton.onDarkPill,
      label: config.strings.share,
      onPressed: () => shareEdit(context, _canvas),
    );

    return BlocListener<MediaEditorBloc, MediaEditorState>(
      listenWhen: (previous, current) =>
          !previous.isOverTrash && current.isOverTrash,
      listener: (_, _) => HapticFeedback.mediumImpact(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _tracker.down,
            onPointerMove: _tracker.move,
            onPointerUp: _tracker.up,
            onPointerCancel: _tracker.up,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecorateCanvas(canvasKey: _canvas, onGrab: _tracker.grab),
                const EditorMediaShade(),
                SafeArea(
                  child: Stack(
                    children: [
                      PositionedDirectional(
                        top: DecorateView.closeTop * scale - closeSlop,
                        start: EditorGap.trim(
                          EditorSpacing.s16 * scale,
                          closeSlop,
                        ),
                        child: const EditorCloseButton(),
                      ),
                      if (config.shareOnTop)
                        PositionedDirectional(
                          top:
                              (DecorateView.closeTop +
                                  EditorCloseButton.size / 2) *
                              scale,
                          end: EditorGap.trim(
                            EditorSpacing.s16 * scale,
                            shareSlop,
                          ),
                          child: FractionalTranslation(
                            translation: const Offset(0, -0.5),
                            child: share,
                          ),
                        ),
                      PositionedDirectional(
                        top:
                            (config.shareOnTop
                                    ? DecorateView.toolsTopUnderShare
                                    : DecorateView.toolsTop) *
                                scale -
                            EditorTool.slopOf(config),
                        end: EditorSpacing.s16 * scale,
                        child: EditorTools(
                          filtersOpen: _filtersOpen,
                          onFilters:
                              config.filtersOnDecorate && config.filtersAsTool
                              ? () =>
                                    setState(() => _filtersOpen = !_filtersOpen)
                              : null,
                        ),
                      ),
                      if (state.isDragging)
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: EditorSpacing.s16 * scale,
                          child: Center(
                            child: TrashTarget(
                              key: _trash,
                              isOver: state.isOverTrash,
                            ),
                          ),
                        )
                      else
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: EditorGap.trim(
                            EditorSpacing.s16 * scale,
                            shareSlop,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (config.filtersOnDecorate &&
                                  (!config.filtersAsTool || _filtersOpen)) ...[
                                if (config.filterPreviews)
                                  const EditorFilterTiles()
                                else
                                  Padding(
                                    padding: EdgeInsetsDirectional.symmetric(
                                      horizontal: EditorSpacing.s16 * scale,
                                    ),
                                    child: const EditorFilterChips(),
                                  ),
                                if (!config.shareOnTop)
                                  SizedBox(
                                    height: EditorGap.trim(
                                      EditorSpacing.s16 * scale,
                                      shareSlop,
                                    ),
                                  ),
                              ],
                              if (!config.shareOnTop)
                                Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    end: EditorSpacing.s16 * scale,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: share,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (state.isEditingText) const TextEditorOverlay(),
        ],
      ),
    );
  }
}
