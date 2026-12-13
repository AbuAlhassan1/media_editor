/// What went wrong in the editor.
enum MediaEditorFailureKind {
  /// The photo or video could not be read.
  media,

  /// The photo library could not be read.
  gallery,

  /// The export failed.
  export,

  /// The user cancelled the export.
  cancelled,
}
