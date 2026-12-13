part of 'media_editor_bloc.dart';

@internal
enum MediaEditorStatus { loading, ready, failed }

@internal
enum MediaEditorExportStatus { idle, exporting, posting, posted }

@internal
class MediaEditorState extends Equatable {
  const MediaEditorState({
    this.status = MediaEditorStatus.loading,
    this.exportStatus = MediaEditorExportStatus.idle,
    this.step = EditorStep.trimCrop,
    this.input,
    this.media,
    this.frames = const [],
    this.edit = const MediaEdit(),
    this.selectedLayer,
    this.draggingLayer,
    this.isOverTrash = false,
    this.textDraft,
    this.progress = 0,
    this.failure,
  });

  final MediaEditorStatus status;
  final MediaEditorExportStatus exportStatus;
  final EditorStep step;
  final MediaEditorInput? input;
  final MediaInfo? media;
  final List<Uint8List> frames;
  final MediaEdit edit;
  final int? selectedLayer;
  final int? draggingLayer;
  final bool isOverTrash;
  final TextLayer? textDraft;
  final double progress;
  final MediaEditorFailure? failure;

  bool get isReady => status == MediaEditorStatus.ready;

  bool get isVideo => input?.isVideo ?? false;

  bool get isBusy =>
      exportStatus == MediaEditorExportStatus.exporting ||
      exportStatus == MediaEditorExportStatus.posting ||
      exportStatus == MediaEditorExportStatus.posted;

  bool get isEditingText => textDraft != null;

  bool get isDragging => draggingLayer != null;

  bool get canEdit => isReady && !isBusy;

  bool get hasLoadingSticker =>
      edit.layers.any((layer) => layer is StickerLayer && layer.isLoading);

  MediaEditorState copyWith({
    MediaEditorStatus? status,
    MediaEditorExportStatus? exportStatus,
    EditorStep? step,
    MediaEditorInput? input,
    MediaInfo? media,
    List<Uint8List>? frames,
    MediaEdit? edit,
    int? selectedLayer,
    bool clearSelected = false,
    int? draggingLayer,
    bool clearDragging = false,
    bool? isOverTrash,
    TextLayer? textDraft,
    bool clearTextDraft = false,
    double? progress,
    MediaEditorFailure? failure,
  }) {
    return MediaEditorState(
      status: status ?? this.status,
      exportStatus: exportStatus ?? this.exportStatus,
      step: step ?? this.step,
      input: input ?? this.input,
      media: media ?? this.media,
      frames: frames ?? this.frames,
      edit: edit ?? this.edit,
      selectedLayer: clearSelected ? null : selectedLayer ?? this.selectedLayer,
      draggingLayer: clearDragging ? null : draggingLayer ?? this.draggingLayer,
      isOverTrash: !clearDragging && (isOverTrash ?? this.isOverTrash),
      textDraft: clearTextDraft ? null : textDraft ?? this.textDraft,
      progress: progress ?? this.progress,
      failure: failure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    exportStatus,
    step,
    input,
    media,
    frames,
    edit,
    selectedLayer,
    draggingLayer,
    isOverTrash,
    textDraft,
    progress,
    failure,
  ];
}
