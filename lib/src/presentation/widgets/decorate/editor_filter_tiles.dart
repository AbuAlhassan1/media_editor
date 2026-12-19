import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/media_editor_input.dart';
import '../../../domain/entities/media_filter.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';

/// The color filters as a row of small portrait tiles, each showing the
/// media with that filter, and the filter's name under it.
@internal
class EditorFilterTiles extends StatelessWidget {
  const EditorFilterTiles({super.key});

  static const double tileWidth = 58;
  static const double tileHeight = 84;
  static const double tileRadius = 10;
  static const double gap = 10;

  @override
  Widget build(BuildContext context) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final (MediaFilter filter, int turns, Uint8List? frame) = context
        .select<MediaEditorBloc, (MediaFilter, int, Uint8List?)>(
          (bloc) => (
            bloc.state.edit.filter,
            bloc.state.edit.rotateTurns,
            bloc.state.frames.isEmpty ? null : bloc.state.frames.first,
          ),
        );
    final MediaEditorInput? input = context
        .select<MediaEditorBloc, MediaEditorInput?>((bloc) => bloc.state.input);
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: EditorSpacing.s16 * scale,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final MediaFilter item in MediaFilter.values) ...[
            if (item != MediaFilter.values.first) SizedBox(width: gap * scale),
            _EditorFilterTile(
              filter: item,
              selected: item == filter,
              label: config.strings.filter(item),
              thumbnail: _thumbnail(context, input, frame, turns),
              onTap: () => bloc.add(MediaEditorFilterSelected(item)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _thumbnail(
    BuildContext context,
    MediaEditorInput? input,
    Uint8List? frame,
    int turns,
  ) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final Widget shade = ColoredBox(color: config.theme.shade);
    if (input == null) return shade;
    final int cacheWidth =
        (tileWidth * config.scale * MediaQuery.devicePixelRatioOf(context) * 2)
            .round();
    final Uint8List? still = input.isVideo ? frame ?? input.cover : null;
    final Widget image = input.isVideo
        ? still == null
              ? shade
              : Image.memory(still, fit: BoxFit.cover, gaplessPlayback: true)
        : Image.file(
            File(input.path),
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => shade,
          );
    return RotatedBox(quarterTurns: turns, child: image);
  }
}

class _EditorFilterTile extends StatelessWidget {
  const _EditorFilterTile({
    required this.filter,
    required this.selected,
    required this.label,
    required this.thumbnail,
    required this.onTap,
  });

  final MediaFilter filter;
  final bool selected;
  final String label;
  final Widget thumbnail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final List<double>? matrix = filter.matrix;
    final double radius = EditorFilterTiles.tileRadius * scale;
    final double ring = config.theme.frameWidth * scale;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: EditorFilterTiles.tileWidth * scale,
              height: EditorFilterTiles.tileHeight * scale,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: selected
                      ? config.theme.frame
                      : config.theme.frame.withValues(alpha: 0),
                  width: ring,
                ),
              ),
              padding: EdgeInsets.all(ring),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius - ring),
                child: SizedBox.expand(
                  child: matrix == null
                      ? thumbnail
                      : ColorFiltered(
                          colorFilter: ColorFilter.matrix(matrix),
                          child: thumbnail,
                        ),
                ),
              ),
            ),
            SizedBox(height: EditorSpacing.s6 * scale),
            Text(
              label,
              maxLines: 1,
              style: config.theme.caption.copyWith(
                color: config.theme.onMedia,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
