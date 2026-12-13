import 'package:meta/meta.dart';

import '../../domain/entities/library_access.dart';
import '../../domain/entities/library_photo.dart';
import '../../services/media_library.dart';

@internal
abstract final class LibraryMappers {
  static LibraryPhoto photo(LibraryItem item) => LibraryPhoto(id: item.id);

  static LibraryAccess access(MediaLibraryAccess access) => switch (access) {
    MediaLibraryAccess.full => LibraryAccess.full,
    MediaLibraryAccess.limited => LibraryAccess.limited,
    MediaLibraryAccess.denied => LibraryAccess.denied,
  };
}
