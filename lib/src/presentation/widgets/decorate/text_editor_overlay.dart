import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_button.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';
import 'text_color_swatches.dart';
import 'text_editor_field.dart';
import 'text_size_slider.dart';
import 'text_style_pill.dart';

@internal
class TextEditorOverlay extends StatelessWidget {
  const TextEditorOverlay({super.key});

  static const double dimOpacity = 0.45;
  static const double barTop = 8;
  static const double sliderTop = 124;
  static const double sliderEnd = 20;

  @override
  Widget build(BuildContext context) {
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final double doneSlop = config.components.buttonSlop(
      MediaEditorButton.onDarkPill,
    );
    final double sliderSlop = config.components.slopFor(
      TextSizeSlider.trackWidth * scale,
    );

    return Positioned.fill(
      child: ColoredBox(
        color: config.theme.shade.withValues(alpha: dimOpacity),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => bloc.add(const MediaEditorTextSubmitted()),
                ),
              ),
              Center(
                child: Padding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: EditorSpacing.s64 * scale,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        TextEditorField(maxWidth: constraints.maxWidth),
                  ),
                ),
              ),
              PositionedDirectional(
                top: barTop * scale,
                start: 0,
                end: 0,
                child: const Center(child: TextStylePill()),
              ),
              PositionedDirectional(
                top: barTop * scale - doneSlop,
                end: EditorSpacing.s16 * scale,
                child: config.components.actionButton(
                  style: MediaEditorButton.onDarkPill,
                  label: config.strings.done,
                  onPressed: () => bloc.add(const MediaEditorTextSubmitted()),
                ),
              ),
              PositionedDirectional(
                top: sliderTop * scale,
                end: sliderEnd * scale - sliderSlop,
                child: const TextSizeSlider(),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom:
                    MediaQuery.viewInsetsOf(context).bottom +
                    EditorSpacing.s8 * scale,
                child: const Center(child: TextColorSwatches()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
