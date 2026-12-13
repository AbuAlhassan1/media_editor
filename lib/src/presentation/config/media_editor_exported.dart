import '../../domain/entities/media_editor_result.dart';

/// Receives the exported file. Return true to close the editor as done, or
/// false to delete the file and keep editing.
typedef MediaEditorExported = Future<bool> Function(MediaEditorResult result);
