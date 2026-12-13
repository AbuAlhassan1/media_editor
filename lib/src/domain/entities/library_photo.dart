import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

@internal
class LibraryPhoto extends Equatable {
  const LibraryPhoto({required this.id});

  final String id;

  @override
  List<Object?> get props => [id];
}
