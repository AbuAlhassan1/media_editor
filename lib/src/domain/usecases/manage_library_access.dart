import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../repositories/sticker_library_repository.dart';

@internal
class ManageLibraryAccess implements UseCase<DataState<void>, NoParams> {
  const ManageLibraryAccess(this._repository);

  final StickerLibraryRepository _repository;

  @override
  Future<DataState<void>> call(NoParams params) => _repository.manageAccess();
}
