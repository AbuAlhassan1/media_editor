// The SDK's Material rather than material_ui: these widgets look up the
// Theme, MaterialLocalizations and ScaffoldMessenger of the host app's
// MaterialApp, and most apps still build it from flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/editor_step.dart';
import '../bloc/media_editor/media_editor_bloc.dart';
import '../config/media_editor_config.dart';
import '../config/media_editor_scope.dart';
import '../helpers/media_editor_handlers.dart';
import 'decorate/decorate_view.dart';
import 'editor_export_overlay.dart';
import 'trim_crop/trim_crop_view.dart';

@internal
class MediaEditorView extends StatelessWidget {
  const MediaEditorView({super.key});

  @override
  Widget build(BuildContext context) {
    final MediaEditorState state = context.watch<MediaEditorBloc>().state;
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    if (state.status == MediaEditorStatus.failed) {
      return config.components.failureView(
        onRetry: () =>
            context.read<MediaEditorBloc>().add(const MediaEditorRetried()),
      );
    }

    return BlocListener<MediaEditorBloc, MediaEditorState>(
      listenWhen: mediaEditorChanged,
      listener: onMediaEditorChange,
      child: PopScope(
        canPop:
            state.step == EditorStep.trimCrop &&
            !state.isEditingText &&
            state.exportStatus != MediaEditorExportStatus.exporting &&
            state.exportStatus != MediaEditorExportStatus.posting,
        onPopInvokedWithResult: (didPop, _) =>
            onMediaEditorBack(context, didPop),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: config.theme.shade,
            resizeToAvoidBottomInset: false,
            body: Stack(
              fit: StackFit.expand,
              children: [
                if (!state.isReady)
                  Center(
                    child: config.components.loader(
                      color: config.theme.onMediaIcon,
                    ),
                  )
                else if (state.step == EditorStep.trimCrop)
                  const TrimCropView()
                else
                  const DecorateView(),
                const EditorExportOverlay(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
