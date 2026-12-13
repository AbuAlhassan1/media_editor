import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/data/repositories/sticker_library_repository_impl.dart';
import 'package:media_editor/src/domain/entities/library_access.dart';
import 'package:media_editor/src/domain/entities/library_photo.dart';
import 'package:media_editor/src/domain/entities/library_photo_page.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure_kind.dart';
import 'package:media_editor/src/domain/resources/data_state.dart';
import 'package:media_editor/src/services/media_library.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeMediaLibrary library;
  late StickerLibraryRepositoryImpl repository;

  setUp(() {
    library = FakeMediaLibrary(items: sampleLibrary(70));
    repository = StickerLibraryRepositoryImpl(library);
  });

  T dataOf<T>(DataState<T> result) => switch (result) {
    DataSuccess(:final data) => data,
    DataFailed(:final failure) => fail('expected data, got $failure'),
  };

  MediaEditorFailure failureOf<T>(DataState<T> result) => switch (result) {
    DataSuccess() => fail('expected a failure'),
    DataFailed(:final failure) => failure,
  };

  test('each library answer becomes the matching access', () async {
    for (final (MediaLibraryAccess given, LibraryAccess expected) in const [
      (MediaLibraryAccess.full, LibraryAccess.full),
      (MediaLibraryAccess.limited, LibraryAccess.limited),
      (MediaLibraryAccess.denied, LibraryAccess.denied),
    ]) {
      library
        ..requested = given
        ..current = given;
      expect(dataOf(await repository.requestAccess()), expected);
      expect(dataOf(await repository.access()), expected);
    }
  });

  test('a sticker page asks the library for photos only', () async {
    final LibraryPhotoPage first = dataOf(
      await repository.photos(index: 0, size: 60),
    );
    final LibraryPhotoPage second = dataOf(
      await repository.photos(index: 1, size: 60),
    );

    expect(library.photosOnly, [true, true]);
    expect(library.pages, [(0, 60), (1, 60)]);
    expect(first.items.first, const LibraryPhoto(id: 'item0'));
    expect(first.hasMore, isTrue);
    expect(second.hasMore, isFalse);
  });

  test('a sticker is the photo bytes at the sticker size', () async {
    final Uint8List bytes = dataOf(
      await repository.sticker(const LibraryPhoto(id: 'item0')),
    );

    expect(bytes, samplePixel);
    expect(library.stickers, [
      ('item0', StickerLibraryRepositoryImpl.stickerSide),
    ]);
  });

  test('a sticker without a file is the media failure', () async {
    library.hasFile = false;

    final MediaEditorFailure failure = failureOf(
      await repository.sticker(const LibraryPhoto(id: 'item0')),
    );

    expect(failure.kind, MediaEditorFailureKind.media);
  });

  test('a platform error is the gallery failure and is never thrown', () async {
    library.error = PlatformException(code: 'denied');

    expect(
      failureOf(await repository.requestAccess()).kind,
      MediaEditorFailureKind.gallery,
    );
    expect(
      failureOf(await repository.photos(index: 0, size: 60)).kind,
      MediaEditorFailureKind.gallery,
    );
    expect(
      failureOf(await repository.sticker(const LibraryPhoto(id: 'item0'))).kind,
      MediaEditorFailureKind.gallery,
    );
  });
}
