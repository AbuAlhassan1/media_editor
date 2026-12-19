/// A photo and video editor: trim, crop, rotate, stickers and text, exported
/// as a new 9:16 file.
///
/// Open a [MediaEditor] with a [MediaEditorInput] and a [MediaEditorConfig],
/// for example `MediaEditorConfig.material()`, and receive the exported file
/// in `onExported`.
library;

export 'src/domain/entities/editor_text_color.dart' show EditorTextColor;
export 'src/domain/entities/media_aspect.dart' show MediaAspect;
export 'src/domain/entities/media_editor_failure_kind.dart'
    show MediaEditorFailureKind;
export 'src/domain/entities/media_editor_input.dart' show MediaEditorInput;
export 'src/domain/entities/media_editor_limits.dart' show MediaEditorLimits;
export 'src/domain/entities/media_editor_result.dart' show MediaEditorResult;
export 'src/domain/entities/media_filter.dart' show MediaFilter;
export 'src/presentation/config/media_editor_button.dart'
    show MediaEditorButton;
export 'src/presentation/config/media_editor_components.dart'
    show MediaEditorComponents;
export 'src/presentation/config/media_editor_config.dart'
    show MediaEditorConfig;
export 'src/presentation/config/media_editor_exported.dart'
    show MediaEditorExported;
export 'src/presentation/config/media_editor_icon.dart' show MediaEditorIcon;
export 'src/presentation/config/media_editor_strings.dart'
    show MediaEditorStrings;
export 'src/presentation/config/media_editor_theme.dart' show MediaEditorTheme;
export 'src/presentation/defaults/material_media_editor_components.dart'
    show MaterialMediaEditorComponents;
export 'src/presentation/pages/media_editor.dart' show MediaEditor;
export 'src/presentation/widgets/crop/crop_overlay_painter.dart'
    show CropOverlayPainter;
export 'src/services/jpeg_image_codec.dart' show JpegImageCodec;
export 'src/services/media_editor_services.dart' show MediaEditorServices;
export 'src/services/media_library.dart'
    show
        LibraryItem,
        MediaLibrary,
        MediaLibraryAccess,
        PhotoManagerMediaLibrary;
export 'src/services/photo_renderer.dart'
    show JpegPhotoRenderer, PhotoRenderJob, PhotoRenderer;
export 'src/services/video_playback.dart'
    show VideoPlayback, VideoPlayerPlayback;
export 'src/services/video_renderer.dart'
    show
        ProVideoEditorRenderer,
        VideoInfo,
        VideoRenderCancelled,
        VideoRenderJob,
        VideoRenderer;
