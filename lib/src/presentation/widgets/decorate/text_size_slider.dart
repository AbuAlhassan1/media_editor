import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_layer.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';

@internal
class TextSizeSlider extends StatelessWidget {
  const TextSizeSlider({super.key});

  static const double trackWidth = 6;
  static const double trackHeight = 180;
  static const double thumbSize = 20;
  static const double step = 0.1;

  @override
  Widget build(BuildContext context) {
    final double size = context.select<MediaEditorBloc, double>(
      (bloc) => bloc.state.textDraft?.size ?? TextLayer.defaultSize,
    );
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final double height = trackHeight * scale;
    final double thumb = thumbSize * scale;
    final double increased = (size + step).clamp(0, 1).toDouble();
    final double decreased = (size - step).clamp(0, 1).toDouble();
    void sizeAt(Offset point) => bloc.add(
      MediaEditorTextSizeChanged(1 - (point.dy / height).clamp(0, 1)),
    );

    return Semantics(
      slider: true,
      label: config.strings.textSize,
      value: config.strings.percent(size),
      increasedValue: config.strings.percent(increased),
      decreasedValue: config.strings.percent(decreased),
      onIncrease: () => bloc.add(MediaEditorTextSizeChanged(increased)),
      onDecrease: () => bloc.add(MediaEditorTextSizeChanged(decreased)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => sizeAt(details.localPosition),
        onVerticalDragUpdate: (details) => sizeAt(details.localPosition),
        child: SizedBox(
          width: config.theme.tapTarget * scale,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: AlignmentDirectional.topCenter,
            children: [
              SizedBox(
                width: trackWidth * scale,
                height: height,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: config.theme.frame.withValues(
                      alpha: config.theme.trackOpacity,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: (1 - size) * height - thumb / 2,
                child: SizedBox.square(
                  dimension: thumb,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: const CircleBorder(),
                      color: config.theme.frame,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
