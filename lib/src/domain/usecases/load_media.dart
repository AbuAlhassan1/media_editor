import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../entities/media_editor_input.dart';
import '../entities/media_info.dart';
import '../repositories/editor_repository.dart';

@internal
class LoadMedia implements UseCase<DataState<MediaInfo>, MediaEditorInput> {
  const LoadMedia(this._repository);

  final EditorRepository _repository;

  @override
  Future<DataState<MediaInfo>> call(MediaEditorInput params) =>
      _repository.media(params);
}
