import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/repositories/sticker_library_repository.dart';
import '../../../domain/usecases/check_library_access.dart';
import '../../../domain/usecases/load_library_photos.dart';
import '../../../domain/usecases/manage_library_access.dart';
import '../../../domain/usecases/open_library_settings.dart';
import '../../../domain/usecases/request_library_access.dart';
import '../../bloc/sticker_picker/sticker_picker_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';
import 'sticker_sheet_body.dart';

@internal
class StickerSheet extends StatelessWidget {
  const StickerSheet({super.key});

  static const double heightFactor = 0.6;

  @override
  Widget build(BuildContext context) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    return BlocProvider<StickerPickerBloc>(
      create: (context) {
        final StickerLibraryRepository stickers = context
            .read<StickerLibraryRepository>();
        return StickerPickerBloc(
          RequestLibraryAccess(stickers),
          CheckLibraryAccess(stickers),
          LoadLibraryPhotos(stickers),
          OpenLibrarySettings(stickers),
          ManageLibraryAccess(stickers),
        )..add(const StickerPickerOpened());
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: EditorSpacing.s16 * scale),
          config.components.sheetHeading(config.strings.stickersTitle),
          SizedBox(height: EditorSpacing.s16 * scale),
          SizedBox(
            height: MediaQuery.sizeOf(context).height * heightFactor,
            child: const StickerSheetBody(),
          ),
        ],
      ),
    );
  }
}
