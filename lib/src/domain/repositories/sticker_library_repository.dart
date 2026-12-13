import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../entities/library_access.dart';
import '../entities/library_photo.dart';
import '../entities/library_photo_page.dart';
import '../resources/data_state.dart';

@internal
abstract interface class StickerLibraryRepository {
  Future<DataState<LibraryAccess>> requestAccess();

  Future<DataState<LibraryAccess>> access();

  Future<DataState<LibraryPhotoPage>> photos({
    required int index,
    required int size,
  });

  Future<DataState<Uint8List>> sticker(LibraryPhoto photo);

  Future<DataState<void>> openSettings();

  Future<DataState<void>> manageAccess();
}
