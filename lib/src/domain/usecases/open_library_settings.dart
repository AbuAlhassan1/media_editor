import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../repositories/sticker_library_repository.dart';

@internal
class OpenLibrarySettings implements UseCase<DataState<void>, NoParams> {
  const OpenLibrarySettings(this._repository);

  final StickerLibraryRepository _repository;

  @override
  Future<DataState<void>> call(NoParams params) => _repository.openSettings();
}
