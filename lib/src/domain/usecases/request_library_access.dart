import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../entities/library_access.dart';
import '../repositories/sticker_library_repository.dart';

@internal
class RequestLibraryAccess
    implements UseCase<DataState<LibraryAccess>, NoParams> {
  const RequestLibraryAccess(this._repository);

  final StickerLibraryRepository _repository;

  @override
  Future<DataState<LibraryAccess>> call(NoParams params) =>
      _repository.requestAccess();
}
