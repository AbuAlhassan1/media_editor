import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../entities/media_editor_input.dart';
import '../entities/media_editor_limits.dart';
import '../entities/media_edit.dart';
import '../entities/media_export.dart';
import '../entities/media_info.dart';
import '../repositories/editor_repository.dart';

@internal
class ExportEditParams {
  const ExportEditParams({
    required this.input,
    required this.edit,
    required this.media,
    this.overlay,
    this.limits = const MediaEditorLimits(),
  });

  final MediaEditorInput input;
  final MediaEdit edit;
  final MediaInfo media;
  final Uint8List? overlay;
  final MediaEditorLimits limits;
}

@internal
class ExportEdit
    implements StreamUseCase<DataState<MediaExport>, ExportEditParams> {
  const ExportEdit(this._repository);

  final EditorRepository _repository;

  @override
  Stream<DataState<MediaExport>> call(ExportEditParams params) =>
      _repository.export(
        params.input,
        edit: params.edit,
        media: params.media,
        overlay: params.overlay,
        limits: params.limits,
      );
}
