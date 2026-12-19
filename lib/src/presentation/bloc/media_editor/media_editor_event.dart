part of 'media_editor_bloc.dart';

@internal
sealed class MediaEditorEvent extends Equatable {
  const MediaEditorEvent();

  @override
  List<Object?> get props => [];
}

@internal
final class MediaEditorOpened extends MediaEditorEvent {
  const MediaEditorOpened(this.input);

  final MediaEditorInput input;

  @override
  List<Object?> get props => [input];
}

@internal
final class MediaEditorRetried extends MediaEditorEvent {
  const MediaEditorRetried();
}

@internal
final class MediaEditorTrimStartChanged extends MediaEditorEvent {
  const MediaEditorTrimStartChanged(this.start);

  final Duration start;

  @override
  List<Object?> get props => [start];
}

@internal
final class MediaEditorFilterSelected extends MediaEditorEvent {
  const MediaEditorFilterSelected(this.filter);

  final MediaFilter filter;

  @override
  List<Object?> get props => [filter];
}

@internal
final class MediaEditorTrimEndChanged extends MediaEditorEvent {
  const MediaEditorTrimEndChanged(this.end);

  final Duration end;

  @override
  List<Object?> get props => [end];
}

@internal
final class MediaEditorCropChanged extends MediaEditorEvent {
  const MediaEditorCropChanged(this.crop);

  final MediaCrop crop;

  @override
  List<Object?> get props => [crop];
}

@internal
final class MediaEditorAspectSelected extends MediaEditorEvent {
  const MediaEditorAspectSelected(this.aspect);

  final MediaAspect aspect;

  @override
  List<Object?> get props => [aspect];
}

@internal
final class MediaEditorRotatePressed extends MediaEditorEvent {
  const MediaEditorRotatePressed();
}

@internal
final class MediaEditorStepSelected extends MediaEditorEvent {
  const MediaEditorStepSelected(this.step);

  final EditorStep step;

  @override
  List<Object?> get props => [step];
}

@internal
final class MediaEditorStickerPicked extends MediaEditorEvent {
  const MediaEditorStickerPicked(this.photo);

  final LibraryPhoto photo;

  @override
  List<Object?> get props => [photo];
}

@internal
final class MediaEditorTextStarted extends MediaEditorEvent {
  const MediaEditorTextStarted({this.layerId});

  final int? layerId;

  @override
  List<Object?> get props => [layerId];
}

@internal
final class MediaEditorTextChanged extends MediaEditorEvent {
  const MediaEditorTextChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

@internal
final class MediaEditorTextColorSelected extends MediaEditorEvent {
  const MediaEditorTextColorSelected(this.color);

  final EditorTextColor color;

  @override
  List<Object?> get props => [color];
}

@internal
final class MediaEditorTextFillToggled extends MediaEditorEvent {
  const MediaEditorTextFillToggled();
}

@internal
final class MediaEditorTextSizeChanged extends MediaEditorEvent {
  const MediaEditorTextSizeChanged(this.size);

  final double size;

  @override
  List<Object?> get props => [size];
}

@internal
final class MediaEditorTextSubmitted extends MediaEditorEvent {
  const MediaEditorTextSubmitted();
}

@internal
final class MediaEditorLayerSelected extends MediaEditorEvent {
  const MediaEditorLayerSelected(this.layerId);

  final int? layerId;

  @override
  List<Object?> get props => [layerId];
}

@internal
final class MediaEditorStickerShapeChanged extends MediaEditorEvent {
  const MediaEditorStickerShapeChanged(this.layerId);

  final int layerId;

  @override
  List<Object?> get props => [layerId];
}

@internal
final class MediaEditorLayerDragStarted extends MediaEditorEvent {
  const MediaEditorLayerDragStarted(this.layerId);

  final int layerId;

  @override
  List<Object?> get props => [layerId];
}

@internal
final class MediaEditorLayerMoved extends MediaEditorEvent {
  const MediaEditorLayerMoved({
    required this.layerId,
    required this.centerX,
    required this.centerY,
    required this.scale,
    required this.rotation,
  });

  final int layerId;
  final double centerX;
  final double centerY;
  final double scale;
  final double rotation;

  @override
  List<Object?> get props => [layerId, centerX, centerY, scale, rotation];
}

@internal
final class MediaEditorLayerOverTrashChanged extends MediaEditorEvent {
  const MediaEditorLayerOverTrashChanged(this.isOverTrash);

  final bool isOverTrash;

  @override
  List<Object?> get props => [isOverTrash];
}

@internal
final class MediaEditorLayerDragEnded extends MediaEditorEvent {
  const MediaEditorLayerDragEnded({required this.remove});

  final bool remove;

  @override
  List<Object?> get props => [remove];
}

@internal
final class MediaEditorShareRequested extends MediaEditorEvent {
  const MediaEditorShareRequested({this.overlay});

  final Uint8List? overlay;

  @override
  List<Object?> get props => [
    overlay == null ? null : identityHashCode(overlay),
  ];
}

@internal
final class MediaEditorExportCancelled extends MediaEditorEvent {
  const MediaEditorExportCancelled();
}

final class _MediaEditorExportUpdated extends MediaEditorEvent {
  const _MediaEditorExportUpdated(this.result, this.attempt);

  final DataState<MediaExport> result;
  final int attempt;

  @override
  List<Object?> get props => [result, attempt];
}

final class _MediaEditorExportEnded extends MediaEditorEvent {
  const _MediaEditorExportEnded(this.attempt);

  final int attempt;

  @override
  List<Object?> get props => [attempt];
}
