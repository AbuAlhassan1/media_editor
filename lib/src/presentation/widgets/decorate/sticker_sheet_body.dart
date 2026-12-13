import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../bloc/sticker_picker/sticker_picker_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../lifecycle_watcher.dart';
import 'sticker_grid.dart';

@internal
class StickerSheetBody extends StatelessWidget {
  const StickerSheetBody({super.key});

  @override
  Widget build(BuildContext context) {
    final StickerPickerBloc bloc = context.read<StickerPickerBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    void manage() => bloc.add(const StickerPickerManageRequested());

    return LifecycleWatcher(
      onResume: () => bloc.add(const StickerPickerResumed()),
      child: BlocBuilder<StickerPickerBloc, StickerPickerState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.access != current.access ||
            previous.isEmpty != current.isEmpty,
        builder: (context, state) => switch (state.status) {
          StickerPickerStatus.loading => Center(
            child: config.components.loader(color: config.theme.sheetLoader),
          ),
          StickerPickerStatus.ready => Column(
            children: [
              if (state.isLimited)
                config.components.limitedBar(onManage: manage),
              Expanded(
                child: state.isEmpty
                    ? SingleChildScrollView(
                        child: config.components.sheetMessage(
                          title: config.strings.stickersEmpty,
                          action: state.isLimited
                              ? config.components.button(
                                  label: config.strings.manage,
                                  onPressed: manage,
                                )
                              : null,
                        ),
                      )
                    : const StickerGrid(),
              ),
            ],
          ),
          StickerPickerStatus.denied => SingleChildScrollView(
            child: config.components.sheetMessage(
              photoAccessArt: true,
              title: config.strings.deniedTitle,
              body: config.strings.deniedBody,
              action: config.components.button(
                label: config.strings.openSettings,
                onPressed: () =>
                    bloc.add(const StickerPickerSettingsRequested()),
              ),
            ),
          ),
          StickerPickerStatus.failed => SingleChildScrollView(
            child: config.components.sheetMessage(
              title: config.strings.loadFailed,
              action: config.components.button(
                label: config.strings.retry,
                secondary: true,
                onPressed: () => bloc.add(const StickerPickerOpened()),
              ),
            ),
          ),
        },
      ),
    );
  }
}
