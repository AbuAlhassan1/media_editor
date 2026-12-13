import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../repositories/editor_repository.dart';

@internal
class CancelExport implements UseCase<DataState<void>, NoParams> {
  const CancelExport(this._repository);

  final EditorRepository _repository;

  @override
  Future<DataState<void>> call(NoParams params) => _repository.cancelExport();
}
