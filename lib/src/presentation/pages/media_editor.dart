import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/editor_repository_impl.dart';
import '../../data/repositories/sticker_library_repository_impl.dart';
import '../../domain/entities/media_editor_input.dart';
import '../../domain/entities/media_editor_result.dart';
import '../../domain/repositories/editor_repository.dart';
import '../../domain/repositories/sticker_library_repository.dart';
import '../../domain/usecases/cancel_export.dart';
import '../../domain/usecases/discard_export.dart';
import '../../domain/usecases/export_edit.dart';
import '../../domain/usecases/load_media.dart';
import '../../domain/usecases/load_sticker.dart';
import '../../domain/usecases/load_trim_frames.dart';
import '../../services/media_editor_services.dart';
import '../../services/media_library.dart';
import '../../services/video_playback.dart';
import '../bloc/media_editor/media_editor_bloc.dart';
import '../config/media_editor_config.dart';
import '../config/media_editor_exported.dart';
import '../config/media_editor_scope.dart';
import '../helpers/editor_gate.dart';
import '../widgets/media_editor_view.dart';

/// A full-screen editor for one photo or video.
///
/// The first step trims, crops and rotates. The second adds text and
/// stickers. Share exports a new file and calls [onExported].
class MediaEditor extends StatefulWidget {
  /// Creates an editor for [input].
  const MediaEditor({
    required this.input,
    required this.config,
    required this.onExported,
    required this.onClosed,
    this.services,
    super.key,
  });

  /// The photo or video to edit.
  final MediaEditorInput input;

  /// The theme, strings, components and scale of the editor.
  final MediaEditorConfig config;

  /// Receives the exported file. The file is in a temporary folder: move or
  /// upload it before returning true.
  final MediaEditorExported onExported;

  /// Called when the editor wants to close: true after [onExported] returned
  /// true, false when the user tapped the close button. Pop the editor's
  /// route here.
  ///
  /// A system back on the trim and crop step pops the route directly,
  /// without calling [onClosed]. On the decorate step it goes back to trim
  /// and crop, and while exporting it is ignored.
  final ValueChanged<bool> onClosed;

  /// The photo library, renderers and video player the editor uses.
  /// Defaults to the real ones over `photo_manager`, `pro_video_editor` and
  /// `video_player`.
  final MediaEditorServices? services;

  @override
  State<MediaEditor> createState() => _MediaEditorState();
}

class _MediaEditorState extends State<MediaEditor> {
  late final MediaEditorServices _services =
      widget.services ??
      MediaEditorServices(library: PhotoManagerMediaLibrary());
  late final EditorRepository _editor = EditorRepositoryImpl(
    _services.videos,
    _services.photos,
    folder: _services.folder,
    clock: _services.clock,
  );
  late final StickerLibraryRepository _stickers = StickerLibraryRepositoryImpl(
    _services.library,
  );

  Future<bool> _publish(MediaEditorResult result) => widget.onExported(result);

  @override
  Widget build(BuildContext context) {
    return MediaEditorScope(
      config: widget.config,
      onClosed: widget.onClosed,
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<VideoPlayback>(
            create: (_) => _services.playback(),
            dispose: (playback) => unawaited(playback.close()),
          ),
          RepositoryProvider<MediaLibrary>.value(value: _services.library),
          RepositoryProvider<StickerLibraryRepository>.value(value: _stickers),
          RepositoryProvider<EditorGate>(create: (_) => EditorGate()),
        ],
        child: BlocProvider<MediaEditorBloc>(
          create: (_) => MediaEditorBloc(
            LoadMedia(_editor),
            LoadTrimFrames(_editor),
            ExportEdit(_editor),
            CancelExport(_editor),
            DiscardExport(_editor),
            LoadSticker(_stickers),
            _publish,
            limits: widget.config.limits,
            aspect: widget.config.aspects.first,
          )..add(MediaEditorOpened(widget.input)),
          child: const MediaEditorView(),
        ),
      ),
    );
  }
}
