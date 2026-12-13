import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/editor_step.dart';
import '../../domain/entities/library_photo.dart';
import '../../domain/entities/media_canvas.dart';
import '../../domain/entities/media_editor_failure.dart';
import '../../domain/entities/media_editor_failure_kind.dart';
import '../../domain/entities/media_info.dart';
import '../../domain/repositories/sticker_library_repository.dart';
import '../../services/media_library.dart';
import '../../services/video_playback.dart';
import '../bloc/media_editor/media_editor_bloc.dart';
import '../config/media_editor_config.dart';
import '../config/media_editor_scope.dart';
import '../widgets/decorate/sticker_sheet.dart';
import 'editor_gate.dart';

@internal
bool mediaEditorChanged(MediaEditorState previous, MediaEditorState current) =>
    previous.exportStatus != current.exportStatus ||
    (current.failure != null && previous.failure != current.failure);

@internal
void onMediaEditorChange(BuildContext context, MediaEditorState state) {
  final MediaEditorScope scope = MediaEditorScope.read(context);
  if (state.exportStatus == MediaEditorExportStatus.posted) {
    scope.onClosed(true);
    return;
  }
  final MediaEditorFailure? failure = state.failure;
  if (failure != null &&
      failure.kind != MediaEditorFailureKind.cancelled &&
      state.status != MediaEditorStatus.failed) {
    _showFailure(context, scope.config, failure.kind);
  }
}

@internal
void closeMediaEditor(BuildContext context) =>
    MediaEditorScope.read(context).onClosed(false);

@internal
void onMediaEditorBack(BuildContext context, bool didPop) {
  final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
  if (didPop || bloc.state.isBusy) return;
  if (bloc.state.isEditingText) {
    bloc.add(const MediaEditorTextSubmitted());
    return;
  }
  if (bloc.state.step == EditorStep.decorate) {
    bloc.add(const MediaEditorStepSelected(EditorStep.trimCrop));
  }
}

@internal
void toggleEditorVideo(BuildContext context) {
  final VideoPlayback playback = context.read<VideoPlayback>();
  unawaited(playback.isPlaying ? playback.pause() : playback.play());
}

@internal
Future<void> openStickerSheet(BuildContext context) async {
  final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
  final MediaEditorScope scope = MediaEditorScope.read(context);
  final MediaLibrary library = context.read<MediaLibrary>();
  final StickerLibraryRepository stickers = context
      .read<StickerLibraryRepository>();
  final EditorGate gate = context.read<EditorGate>();
  final LibraryPhoto? photo = await gate.run<LibraryPhoto>(
    () => scope.config.components.showSheet<LibraryPhoto>(
      context: context,
      builder: (_) => MediaEditorScope(
        config: scope.config,
        onClosed: scope.onClosed,
        child: MultiRepositoryProvider(
          providers: [
            RepositoryProvider<MediaLibrary>.value(value: library),
            RepositoryProvider<StickerLibraryRepository>.value(value: stickers),
          ],
          child: const StickerSheet(),
        ),
      ),
    ),
  );
  if (photo != null && !bloc.isClosed) {
    bloc.add(MediaEditorStickerPicked(photo));
  }
}

@internal
Future<void> shareEdit(BuildContext context, GlobalKey canvas) async {
  final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
  final MediaEditorState state = bloc.state;
  final MediaInfo? media = state.media;
  if (!state.canEdit || state.hasLoadingSticker || media == null) return;
  Uint8List? overlay;
  if (state.edit.layers.isNotEmpty) {
    final MediaCanvas frame = state.edit.canvas(media);
    overlay = await _capture(canvas, frame.width, frame.height);
    if (overlay == null) {
      if (context.mounted) {
        _showFailure(
          context,
          MediaEditorScope.read(context).config,
          MediaEditorFailureKind.export,
        );
      }
      return;
    }
  }
  if (!bloc.isClosed) bloc.add(MediaEditorShareRequested(overlay: overlay));
}

void _showFailure(
  BuildContext context,
  MediaEditorConfig config,
  MediaEditorFailureKind kind,
) => config.components.showError(context, config.strings.failure(kind));

Future<Uint8List?> _capture(GlobalKey canvas, int width, int height) async {
  final RenderObject? render = canvas.currentContext?.findRenderObject();
  if (render is! RenderRepaintBoundary || render.size.width <= 0) return null;
  try {
    final ui.Image captured = await render.toImage(
      pixelRatio: width / render.size.width,
    );
    final ui.Image image = await _sized(captured, width, height);
    final ByteData? png = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();
    return png?.buffer.asUint8List();
  } on Object {
    return null;
  }
}

Future<ui.Image> _sized(ui.Image image, int width, int height) async {
  if (image.width == width && image.height == height) return image;
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  final ui.Picture picture = recorder.endRecording();
  image.dispose();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}
