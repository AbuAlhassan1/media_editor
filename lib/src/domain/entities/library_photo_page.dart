import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import 'library_photo.dart';

@internal
class LibraryPhotoPage extends Equatable {
  const LibraryPhotoPage({required this.items, required this.hasMore});

  final List<LibraryPhoto> items;
  final bool hasMore;

  @override
  List<Object?> get props => [items, hasMore];
}
