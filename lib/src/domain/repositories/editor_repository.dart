import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../resources/data_state.dart';
import '../entities/media_editor_input.dart';
import '../entities/media_editor_limits.dart';
import '../entities/media_editor_result.dart';
import '../entities/media_edit.dart';
import '../entities/media_export.dart';
import '../entities/media_info.dart';

@internal
abstract interface class EditorRepository {
  Future<DataState<MediaInfo>> media(MediaEditorInput input);

  Future<DataState<List<Uint8List>>> frames(
    MediaEditorInput input, {
    required Duration duration,
    required int count,
    required int width,
    required int height,
  });

  Stream<DataState<MediaExport>> export(
    MediaEditorInput input, {
    required MediaEdit edit,
    required MediaInfo media,
    Uint8List? overlay,
    MediaEditorLimits limits = const MediaEditorLimits(),
  });

  Future<DataState<void>> cancelExport();

  Future<DataState<void>> discard(MediaEditorResult exported);
}
