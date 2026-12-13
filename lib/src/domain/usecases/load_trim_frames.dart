import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../usecase/usecase.dart';
import '../entities/media_editor_input.dart';
import '../repositories/editor_repository.dart';

@internal
class LoadTrimFramesParams {
  const LoadTrimFramesParams({
    required this.input,
    required this.duration,
    required this.count,
    required this.width,
    required this.height,
  });

  final MediaEditorInput input;
  final Duration duration;
  final int count;
  final int width;
  final int height;
}

@internal
class LoadTrimFrames
    implements UseCase<DataState<List<Uint8List>>, LoadTrimFramesParams> {
  const LoadTrimFrames(this._repository);

  final EditorRepository _repository;

  @override
  Future<DataState<List<Uint8List>>> call(LoadTrimFramesParams params) =>
      _repository.frames(
        params.input,
        duration: params.duration,
        count: params.count,
        width: params.width,
        height: params.height,
      );
}
