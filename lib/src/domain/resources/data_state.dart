import 'package:meta/meta.dart';

import '../entities/media_editor_failure.dart';

@internal
sealed class DataState<T> {
  const DataState();
}

@internal
final class DataSuccess<T> extends DataState<T> {
  const DataSuccess(this.data);
  final T data;
}

@internal
final class DataFailed<T> extends DataState<T> {
  const DataFailed(this.failure);
  final MediaEditorFailure failure;
}
