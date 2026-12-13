import 'package:meta/meta.dart';

import '../entities/library_photo_page.dart';
import '../repositories/sticker_library_repository.dart';
import '../resources/data_state.dart';
import '../usecase/usecase.dart';

@internal
class LoadLibraryPhotosParams {
  const LoadLibraryPhotosParams({required this.index, required this.size});

  final int index;
  final int size;
}

@internal
class LoadLibraryPhotos
    implements UseCase<DataState<LibraryPhotoPage>, LoadLibraryPhotosParams> {
  const LoadLibraryPhotos(this._repository);

  final StickerLibraryRepository _repository;

  @override
  Future<DataState<LibraryPhotoPage>> call(LoadLibraryPhotosParams params) =>
      _repository.photos(index: params.index, size: params.size);
}
