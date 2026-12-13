import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../../domain/entities/library_access.dart';
import '../../domain/entities/library_photo.dart';
import '../../domain/entities/library_photo_page.dart';
import '../../domain/entities/media_editor_failure.dart';
import '../../domain/entities/media_editor_failure_kind.dart';
import '../../domain/repositories/sticker_library_repository.dart';
import '../../domain/resources/data_state.dart';
import '../../services/media_library.dart';
import '../mappers/library_mappers.dart';

@internal
class StickerLibraryRepositoryImpl implements StickerLibraryRepository {
  StickerLibraryRepositoryImpl(this._library);

  static const int stickerSide = 720;

  final MediaLibrary _library;

  @override
  Future<DataState<LibraryAccess>> requestAccess() => _guarded(
    () async => LibraryMappers.access(await _library.requestAccess()),
  );

  @override
  Future<DataState<LibraryAccess>> access() =>
      _guarded(() async => LibraryMappers.access(await _library.access()));

  @override
  Future<DataState<LibraryPhotoPage>> photos({
    required int index,
    required int size,
  }) => _guarded(() async {
    final List<LibraryItem> items = await _library.recent(
      page: index,
      size: size,
      photosOnly: true,
    );
    return LibraryPhotoPage(
      items: [for (final LibraryItem item in items) LibraryMappers.photo(item)],
      hasMore: items.length == size,
    );
  });

  @override
  Future<DataState<Uint8List>> sticker(LibraryPhoto photo) async {
    final DataState<Uint8List?> bytes = await _guarded(
      () => _library.imageBytes(photo.id, maxSide: stickerSide),
    );
    return switch (bytes) {
      DataFailed(:final failure) => DataFailed(failure),
      DataSuccess(data: null) => const DataFailed(
        MediaEditorFailure(MediaEditorFailureKind.media),
      ),
      DataSuccess(:final data?) => DataSuccess(data),
    };
  }

  @override
  Future<DataState<void>> openSettings() => _guarded(_library.openSettings);

  @override
  Future<DataState<void>> manageAccess() => _guarded(_library.manageLimited);

  Future<DataState<T>> _guarded<T>(Future<T> Function() request) async {
    try {
      return DataSuccess<T>(await request());
    } on Object {
      return const DataFailed(
        MediaEditorFailure(MediaEditorFailureKind.gallery),
      );
    }
  }
}
