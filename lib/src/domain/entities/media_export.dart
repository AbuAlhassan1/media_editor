import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import 'media_editor_result.dart';

@internal
sealed class MediaExport extends Equatable {
  const MediaExport();
}

@internal
final class MediaExportProgress extends MediaExport {
  const MediaExportProgress(this.progress);

  final double progress;

  @override
  List<Object?> get props => [progress];
}

@internal
final class MediaExportDone extends MediaExport {
  const MediaExportDone(this.result);

  final MediaEditorResult result;

  @override
  List<Object?> get props => [result];
}
