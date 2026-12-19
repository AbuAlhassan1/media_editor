import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_layer.dart';
import '../../../domain/entities/editor_step.dart';
import '../../../domain/entities/editor_text_color.dart';
import '../../../domain/entities/library_photo.dart';
import '../../../domain/entities/media_aspect.dart';
import '../../../domain/entities/media_crop.dart';
import '../../../domain/entities/media_edit.dart';
import '../../../domain/entities/media_editor_failure.dart';
import '../../../domain/entities/media_editor_failure_kind.dart';
import '../../../domain/entities/media_editor_input.dart';
import '../../../domain/entities/media_editor_limits.dart';
import '../../../domain/entities/media_editor_result.dart';
import '../../../domain/entities/media_export.dart';
import '../../../domain/entities/media_filter.dart';
import '../../../domain/entities/media_info.dart';
import '../../../domain/resources/data_state.dart';
import '../../../domain/usecase/usecase.dart';
import '../../../domain/usecases/cancel_export.dart';
import '../../../domain/usecases/discard_export.dart';
import '../../../domain/usecases/export_edit.dart';
import '../../../domain/usecases/load_media.dart';
import '../../../domain/usecases/load_sticker.dart';
import '../../../domain/usecases/load_trim_frames.dart';
import '../../config/media_editor_exported.dart';

part 'media_editor_event.dart';
part 'media_editor_state.dart';

@internal
class MediaEditorBloc extends Bloc<MediaEditorEvent, MediaEditorState> {
  MediaEditorBloc(
    this._loadMedia,
    this._loadFrames,
    this._export,
    this._cancelExport,
    this._discardExport,
    this._loadSticker,
    this._publish, {
    this._limits = const MediaEditorLimits(),
    this._aspect = MediaAspect.free,
  }) : super(const MediaEditorState()) {
    on<MediaEditorOpened>(_onOpened);
    on<MediaEditorRetried>(_onRetried);
    on<MediaEditorTrimStartChanged>(
      (event, emit) => _edit(emit, (edit, media) {
        return edit.withTrimStart(
          event.start,
          media,
          limit: _limits.maxVideoLength,
        );
      }),
    );
    on<MediaEditorTrimEndChanged>(
      (event, emit) => _edit(emit, (edit, media) {
        return edit.withTrimEnd(
          event.end,
          media,
          limit: _limits.maxVideoLength,
        );
      }),
    );
    on<MediaEditorCropChanged>(
      (event, emit) => _edit(emit, (edit, _) => edit.withCrop(event.crop)),
    );
    on<MediaEditorAspectSelected>(
      (event, emit) => _edit(emit, (edit, media) {
        return edit.withAspect(event.aspect, media);
      }),
    );
    on<MediaEditorFilterSelected>(
      (event, emit) =>
          _edit(emit, (edit, _) => edit.copyWith(filter: event.filter)),
    );
    on<MediaEditorRotatePressed>(
      (event, emit) => _edit(emit, (edit, media) => edit.rotated(media)),
    );
    on<MediaEditorStepSelected>(_onStepSelected);
    on<MediaEditorStickerPicked>(_onStickerPicked);
    on<MediaEditorTextStarted>(_onTextStarted);
    on<MediaEditorTextChanged>(
      (event, emit) => _editText(emit, (text) => text.edited(text: event.text)),
    );
    on<MediaEditorTextColorSelected>(
      (event, emit) =>
          _editText(emit, (text) => text.edited(color: event.color)),
    );
    on<MediaEditorTextFillToggled>(
      (event, emit) =>
          _editText(emit, (text) => text.edited(filled: !text.filled)),
    );
    on<MediaEditorTextSizeChanged>(
      (event, emit) => _editText(emit, (text) => text.edited(size: event.size)),
    );
    on<MediaEditorTextSubmitted>(_onTextSubmitted);
    on<MediaEditorLayerSelected>((event, emit) {
      if (!state.canEdit) return;
      emit(
        state.copyWith(
          selectedLayer: event.layerId,
          clearSelected: event.layerId == null,
        ),
      );
    });
    on<MediaEditorLayerDragStarted>((event, emit) {
      if (!state.canEdit) return;
      emit(
        state.copyWith(
          selectedLayer: event.layerId,
          draggingLayer: event.layerId,
          isOverTrash: false,
        ),
      );
    });
    on<MediaEditorLayerOverTrashChanged>((event, emit) {
      if (!state.isDragging) return;
      emit(state.copyWith(isOverTrash: event.isOverTrash));
    });
    on<MediaEditorStickerShapeChanged>(_onStickerShapeChanged);
    on<MediaEditorLayerMoved>(_onLayerMoved);
    on<MediaEditorLayerDragEnded>(_onLayerDragEnded);
    on<MediaEditorShareRequested>(_onShareRequested);
    on<MediaEditorExportCancelled>(_onExportCancelled);
    on<_MediaEditorExportUpdated>(_onExportUpdated);
    on<_MediaEditorExportEnded>(_onExportEnded);
  }

  static const int frameCount = 8;
  static const int frameWidth = 120;
  static const int frameHeight = 160;
  static const double minLayerScale = 0.25;
  static const double maxLayerScale = 6;
  static const double minDragCenter = -1;
  static const double maxDragCenter = 2;
  static const int _newLayer = 0;

  final LoadMedia _loadMedia;
  final LoadTrimFrames _loadFrames;
  final ExportEdit _export;
  final CancelExport _cancelExport;
  final DiscardExport _discardExport;
  final LoadSticker _loadSticker;
  final MediaEditorExported _publish;
  final MediaEditorLimits _limits;
  final MediaAspect _aspect;
  StreamSubscription<DataState<MediaExport>>? _exporting;
  int _attempt = 0;
  int _loads = 0;
  int _lastLayer = _newLayer;

  @override
  Future<void> close() async {
    _attempt++;
    final bool wasExporting =
        state.exportStatus == MediaEditorExportStatus.exporting;
    await _exporting?.cancel();
    _exporting = null;
    if (wasExporting) await _cancelExport(const NoParams());
    return super.close();
  }

  Future<void> _onOpened(
    MediaEditorOpened event,
    Emitter<MediaEditorState> emit,
  ) => _open(emit, event.input);

  Future<void> _onRetried(
    MediaEditorRetried event,
    Emitter<MediaEditorState> emit,
  ) async {
    final MediaEditorInput? input = state.input;
    if (input != null && state.status == MediaEditorStatus.failed) {
      await _open(emit, input);
    }
  }

  Future<void> _open(
    Emitter<MediaEditorState> emit,
    MediaEditorInput input,
  ) async {
    final int load = ++_loads;
    emit(state.copyWith(status: MediaEditorStatus.loading, input: input));
    final DataState<MediaInfo> media = await _loadMedia(input);
    if (load != _loads) return;
    switch (media) {
      case DataFailed(:final failure):
        emit(
          state.copyWith(status: MediaEditorStatus.failed, failure: failure),
        );
      case DataSuccess(:final data):
        emit(
          state.copyWith(
            status: MediaEditorStatus.ready,
            media: data,
            edit: MediaEdit.initial(
              data,
              limit: _limits.maxVideoLength,
            ).withAspect(_aspect, data),
          ),
        );
        if (input.isVideo) await _showFrames(emit, input, data, load);
    }
  }

  Future<void> _showFrames(
    Emitter<MediaEditorState> emit,
    MediaEditorInput input,
    MediaInfo media,
    int load,
  ) async {
    final DataState<List<Uint8List>> frames = await _loadFrames(
      LoadTrimFramesParams(
        input: input,
        duration: media.duration,
        count: frameCount,
        width: frameWidth,
        height: frameHeight,
      ),
    );
    if (load != _loads) return;
    if (frames case DataSuccess(:final data)) {
      emit(state.copyWith(frames: data));
    }
  }

  void _edit(
    Emitter<MediaEditorState> emit,
    MediaEdit Function(MediaEdit edit, MediaInfo media) change,
  ) {
    final MediaInfo? media = state.media;
    if (!state.canEdit || media == null) return;
    emit(state.copyWith(edit: change(state.edit, media)));
  }

  void _onStepSelected(
    MediaEditorStepSelected event,
    Emitter<MediaEditorState> emit,
  ) {
    if (!state.canEdit || event.step == state.step) return;
    emit(
      state.copyWith(
        step: event.step,
        clearSelected: true,
        clearDragging: true,
        clearTextDraft: true,
      ),
    );
  }

  Future<void> _onStickerPicked(
    MediaEditorStickerPicked event,
    Emitter<MediaEditorState> emit,
  ) async {
    if (!state.canEdit) return;
    final int id = ++_lastLayer;
    emit(
      state.copyWith(
        edit: state.edit.copyWith(
          layers: [
            ...state.edit.layers,
            StickerLayer(id: id),
          ],
        ),
        selectedLayer: id,
      ),
    );
    final DataState<Uint8List> sticker = await _loadSticker(event.photo);
    emit(
      state.copyWith(
        edit: state.edit.copyWith(
          layers: [
            for (final EditorLayer layer in state.edit.layers)
              if (layer.id != id)
                layer
              else if (sticker case DataSuccess(:final data)
                  when layer is StickerLayer)
                layer.loaded(data),
          ],
        ),
        failure: switch (sticker) {
          DataFailed(:final failure) => failure,
          DataSuccess() => null,
        },
        clearSelected: sticker is DataFailed && state.selectedLayer == id,
      ),
    );
  }

  void _onTextStarted(
    MediaEditorTextStarted event,
    Emitter<MediaEditorState> emit,
  ) {
    if (!state.canEdit) return;
    final TextLayer? existing = state.edit.layers
        .whereType<TextLayer>()
        .where((layer) => layer.id == event.layerId)
        .firstOrNull;
    emit(
      state.copyWith(
        textDraft: existing ?? const TextLayer(id: _newLayer),
        clearSelected: true,
      ),
    );
  }

  void _editText(
    Emitter<MediaEditorState> emit,
    TextLayer Function(TextLayer text) change,
  ) {
    final TextLayer? text = state.textDraft;
    if (text == null || state.isBusy) return;
    emit(state.copyWith(textDraft: change(text)));
  }

  void _onTextSubmitted(
    MediaEditorTextSubmitted event,
    Emitter<MediaEditorState> emit,
  ) {
    final TextLayer? text = state.textDraft;
    if (text == null || state.isBusy) return;
    final List<EditorLayer> layers = state.edit.layers;
    final List<EditorLayer> changed;
    if (text.id == _newLayer) {
      changed = text.isEmpty
          ? layers
          : [
              ...layers,
              TextLayer(
                id: ++_lastLayer,
                text: text.text,
                color: text.color,
                size: text.size,
                filled: text.filled,
              ),
            ];
    } else {
      changed = [
        for (final EditorLayer layer in layers)
          if (layer.id != text.id) layer else if (!text.isEmpty) text,
      ];
    }
    emit(
      state.copyWith(
        edit: state.edit.copyWith(layers: changed),
        clearTextDraft: true,
        clearSelected: true,
      ),
    );
  }

  void _onStickerShapeChanged(
    MediaEditorStickerShapeChanged event,
    Emitter<MediaEditorState> emit,
  ) {
    if (!state.canEdit) return;
    final bool isSticker = state.edit.layers.any(
      (layer) => layer.id == event.layerId && layer is StickerLayer,
    );
    if (!isSticker) return;
    emit(
      state.copyWith(
        edit: state.edit.copyWith(
          layers: [
            for (final EditorLayer layer in state.edit.layers)
              layer is StickerLayer && layer.id == event.layerId
                  ? layer.reshaped()
                  : layer,
          ],
        ),
        selectedLayer: event.layerId,
      ),
    );
  }

  void _onLayerMoved(
    MediaEditorLayerMoved event,
    Emitter<MediaEditorState> emit,
  ) {
    if (!state.canEdit) return;
    emit(
      state.copyWith(
        edit: state.edit.copyWith(
          layers: [
            for (final EditorLayer layer in state.edit.layers)
              layer.id == event.layerId
                  ? layer.placed(
                      centerX: event.centerX
                          .clamp(minDragCenter, maxDragCenter)
                          .toDouble(),
                      centerY: event.centerY
                          .clamp(minDragCenter, maxDragCenter)
                          .toDouble(),
                      scale: event.scale
                          .clamp(minLayerScale, maxLayerScale)
                          .toDouble(),
                      rotation: event.rotation,
                    )
                  : layer,
          ],
        ),
      ),
    );
  }

  void _onLayerDragEnded(
    MediaEditorLayerDragEnded event,
    Emitter<MediaEditorState> emit,
  ) {
    final int? dragging = state.draggingLayer;
    if (dragging == null) return;
    if (!event.remove || !state.canEdit) {
      emit(
        state.copyWith(
          edit: state.edit.copyWith(
            layers: [
              for (final EditorLayer layer in state.edit.layers)
                layer.id == dragging
                    ? layer.placed(
                        centerX: layer.centerX.clamp(0, 1).toDouble(),
                        centerY: layer.centerY.clamp(0, 1).toDouble(),
                        scale: layer.scale,
                        rotation: layer.rotation,
                      )
                    : layer,
            ],
          ),
          clearDragging: true,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        edit: state.edit.copyWith(
          layers: [
            for (final EditorLayer layer in state.edit.layers)
              if (layer.id != dragging) layer,
          ],
        ),
        clearDragging: true,
        clearSelected: true,
      ),
    );
  }

  Future<void> _onShareRequested(
    MediaEditorShareRequested event,
    Emitter<MediaEditorState> emit,
  ) async {
    final MediaEditorInput? input = state.input;
    final MediaInfo? media = state.media;
    if (!state.canEdit ||
        state.hasLoadingSticker ||
        input == null ||
        media == null) {
      return;
    }
    final int attempt = ++_attempt;
    final StreamSubscription<DataState<MediaExport>>? previous = _exporting;
    _exporting = null;
    emit(
      state.copyWith(
        exportStatus: MediaEditorExportStatus.exporting,
        progress: 0,
        clearSelected: true,
        clearDragging: true,
        clearTextDraft: true,
      ),
    );
    _exporting =
        _export(
          ExportEditParams(
            input: input,
            edit: state.edit,
            media: media,
            overlay: event.overlay,
            limits: _limits,
          ),
        ).listen(
          (result) {
            if (!isClosed) add(_MediaEditorExportUpdated(result, attempt));
          },
          onDone: () {
            if (!isClosed) add(_MediaEditorExportEnded(attempt));
          },
        );
    await previous?.cancel();
  }

  Future<void> _onExportCancelled(
    MediaEditorExportCancelled event,
    Emitter<MediaEditorState> emit,
  ) async {
    if (state.exportStatus != MediaEditorExportStatus.exporting) return;
    _attempt++;
    emit(
      state.copyWith(exportStatus: MediaEditorExportStatus.idle, progress: 0),
    );
    await _cancelExport(const NoParams());
  }

  Future<void> _onExportUpdated(
    _MediaEditorExportUpdated event,
    Emitter<MediaEditorState> emit,
  ) async {
    if (event.attempt != _attempt) {
      if (event.result case DataSuccess(data: MediaExportDone(:final result))) {
        await _discardExport(result);
      }
      return;
    }
    switch (event.result) {
      case DataSuccess(data: MediaExportProgress(:final progress)):
        emit(state.copyWith(progress: progress));
      case DataSuccess(data: MediaExportDone(:final result)):
        await _postExport(emit, result);
      case DataFailed(
        failure: MediaEditorFailure(kind: MediaEditorFailureKind.cancelled),
      ):
        emit(
          state.copyWith(
            exportStatus: MediaEditorExportStatus.idle,
            progress: 0,
          ),
        );
      case DataFailed(:final failure):
        emit(
          state.copyWith(
            exportStatus: MediaEditorExportStatus.idle,
            progress: 0,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _postExport(
    Emitter<MediaEditorState> emit,
    MediaEditorResult exported,
  ) async {
    emit(
      state.copyWith(
        exportStatus: MediaEditorExportStatus.posting,
        progress: 1,
      ),
    );
    if (await _published(exported)) {
      emit(state.copyWith(exportStatus: MediaEditorExportStatus.posted));
      return;
    }
    await _discardExport(exported);
    emit(
      state.copyWith(exportStatus: MediaEditorExportStatus.idle, progress: 0),
    );
  }

  Future<bool> _published(MediaEditorResult exported) async {
    try {
      return await _publish(exported);
    } on Object {
      return false;
    }
  }

  void _onExportEnded(
    _MediaEditorExportEnded event,
    Emitter<MediaEditorState> emit,
  ) {
    if (event.attempt != _attempt ||
        state.exportStatus != MediaEditorExportStatus.exporting) {
      return;
    }
    emit(
      state.copyWith(
        exportStatus: MediaEditorExportStatus.idle,
        progress: 0,
        failure: const MediaEditorFailure(MediaEditorFailureKind.export),
      ),
    );
  }
}
