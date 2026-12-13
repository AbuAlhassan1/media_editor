import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/library_photo.dart';
import '../../bloc/sticker_picker/sticker_picker_bloc.dart';
import '../../config/media_editor_components.dart';
import '../../config/media_editor_scope.dart';

@internal
class StickerGrid extends StatelessWidget {
  const StickerGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final List<LibraryPhoto> items = context
        .select<StickerPickerBloc, List<LibraryPhoto>>(
          (bloc) => bloc.state.items,
        );
    final MediaEditorComponents components = MediaEditorScope.of(context)
        .config
        .components;

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter <
            components.galleryLoadMoreExtent) {
          context.read<StickerPickerBloc>().add(
            const StickerPickerMoreRequested(),
          );
        }
        return false;
      },
      child: GridView.builder(
        gridDelegate: components.galleryGridDelegate(),
        itemCount: items.length,
        itemBuilder: (context, index) => components.galleryCell(
          id: items[index].id,
          onPressed: () => Navigator.of(context).pop(items[index]),
        ),
      ),
    );
  }
}
