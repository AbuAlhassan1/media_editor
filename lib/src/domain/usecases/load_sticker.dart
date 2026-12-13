import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../entities/library_photo.dart';
import '../repositories/sticker_library_repository.dart';

@internal
class LoadSticker implements UseCase<DataState<Uint8List>, LibraryPhoto> {
  const LoadSticker(this._repository);

  final StickerLibraryRepository _repository;

  @override
  Future<DataState<Uint8List>> call(LibraryPhoto params) =>
      _repository.sticker(params);
}
