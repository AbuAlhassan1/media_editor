import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../entities/media_editor_result.dart';
import '../repositories/editor_repository.dart';

@internal
class DiscardExport implements UseCase<DataState<void>, MediaEditorResult> {
  const DiscardExport(this._repository);

  final EditorRepository _repository;

  @override
  Future<DataState<void>> call(MediaEditorResult params) =>
      _repository.discard(params);
}
