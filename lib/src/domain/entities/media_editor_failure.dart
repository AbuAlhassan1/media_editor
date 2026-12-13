import 'package:equatable/equatable.dart';

import 'media_editor_failure_kind.dart';

/// A failure the editor reports, shown with `MediaEditorStrings.failure`.
final class MediaEditorFailure extends Equatable {
  /// Creates a failure of the given [kind].
  const MediaEditorFailure(this.kind);

  /// What went wrong.
  final MediaEditorFailureKind kind;

  @override
  List<Object?> get props => [kind];
}
