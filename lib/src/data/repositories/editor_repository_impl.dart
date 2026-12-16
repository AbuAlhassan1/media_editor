import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:meta/meta.dart';

import '../../domain/entities/media_canvas.dart';
import '../../domain/entities/media_crop.dart';
import '../../domain/entities/media_edit.dart';
import '../../domain/entities/media_editor_failure.dart';
import '../../domain/entities/media_editor_failure_kind.dart';
import '../../domain/entities/media_editor_input.dart';
import '../../domain/entities/media_editor_limits.dart';
import '../../domain/entities/media_editor_result.dart';
import '../../domain/entities/media_export.dart';
import '../../domain/entities/media_info.dart';
import '../../domain/repositories/editor_repository.dart';
import '../../domain/resources/data_state.dart';
import '../../services/photo_renderer.dart';
import '../../services/video_renderer.dart';

@internal
class EditorRepositoryImpl implements EditorRepository {
  EditorRepositoryImpl(
    this._videos,
    this._photos, {
    Directory? folder,
    DateTime Function()? clock,
  }) : _folder = folder ?? Directory.systemTemp,
       _clock = clock ?? DateTime.now;

  static const MediaEditorFailureKind mediaKind = MediaEditorFailureKind.media;
  static const MediaEditorFailureKind exportKind =
      MediaEditorFailureKind.export;
  static const int coverSide = 600;
  static const String outputPrefix = 'media_editor_';
  static const String videoExtension = 'mp4';
  static const String photoExtension = 'jpg';

  final VideoRenderer _videos;
  final PhotoRenderer _photos;
  final Directory _folder;
  final DateTime Function() _clock;

  @override
  Future<DataState<MediaInfo>> media(MediaEditorInput input) => _guarded(
    mediaKind,
    () async {
      if (input.isVideo) {
        final VideoInfo info = await _videos.info(input.path);
        if (info.duration <= Duration.zero) throw StateError(mediaKind.name);
        return MediaInfo(
          width: info.width,
          height: info.height,
          duration: info.duration,
        );
      }
      final Size size = await _photos.size(input.path);
      return MediaInfo(width: size.width.round(), height: size.height.round());
    },
  );

  @override
  Future<DataState<List<Uint8List>>> frames(
    MediaEditorInput input, {
    required Duration duration,
    required int count,
    required int width,
    required int height,
  }) => _guarded(mediaKind, () async {
    if (!input.isVideo || count <= 0) return const <Uint8List>[];
    final Duration step = duration ~/ count;
    return _videos.frames(
      input.path,
      at: [
        for (int index = 0; index < count; index++) step * index + step ~/ 2,
      ],
      width: width,
      height: height,
    );
  });

  @override
  Stream<DataState<MediaExport>> export(
    MediaEditorInput input, {
    required MediaEdit edit,
    required MediaInfo media,
    Uint8List? overlay,
    MediaEditorLimits limits = const MediaEditorLimits(),
  }) {
    late final _ExportRun run;
    run = _ExportRun(
      StreamController<DataState<MediaExport>>(
        onListen: () => unawaited(
          input.isVideo
              ? _exportVideo(run, input, edit, media, overlay, limits)
              : _exportPhoto(run, input, edit, media, overlay, limits),
        ),
        onCancel: () => run.cancelled = true,
      ),
    );
    return run.results.stream;
  }

  @override
  Future<DataState<void>> cancelExport() =>
      _guarded(exportKind, _videos.cancel);

  @override
  Future<DataState<void>> discard(MediaEditorResult exported) =>
      _guarded(exportKind, () => _delete(exported.path));

  Future<void> _exportVideo(
    _ExportRun run,
    MediaEditorInput input,
    MediaEdit edit,
    MediaInfo media,
    Uint8List? overlay,
    MediaEditorLimits limits,
  ) async {
    final String output = _output(videoExtension);
    final (int x, int y, int width, int height) = edit.cropPixels(media);
    final MediaCanvas canvas = edit.canvas(media);
    final int outputWidth = canvas.width;
    final int outputHeight = canvas.height;
    final Stream<double> progress = _videos.render(
      VideoRenderJob(
        source: input.path,
        output: output,
        start: edit.trimStart,
        end: edit.trimEnd,
        sourceWidth: media.width,
        sourceHeight: media.height,
        cropX: x,
        cropY: y,
        cropWidth: width,
        cropHeight: height,
        rotateTurns: edit.rotateTurns,
        outputWidth: outputWidth,
        outputHeight: outputHeight,
        overlayPng: overlay,
        maxBytes: limits.maxVideoBytes,
        colorMatrix: edit.filter.matrix,
      ),
    );
    run.results.add(const DataSuccess(MediaExportProgress(0)));
    try {
      await for (final double value in progress) {
        run.results.add(DataSuccess(MediaExportProgress(value)));
      }
    } on VideoRenderCancelled {
      await _fail(
        run,
        output,
        const MediaEditorFailure(MediaEditorFailureKind.cancelled),
      );
      return;
    } on Object {
      await _fail(run, output, const MediaEditorFailure(exportKind));
      return;
    }
    if (!run.cancelled && await _exceeds(output, limits.maxVideoBytes)) {
      await _fail(run, output, const MediaEditorFailure(exportKind));
      return;
    }
    final Uint8List? cover = run.cancelled
        ? null
        : await _videoCover(output, outputWidth, outputHeight);
    await _finish(
      run,
      MediaEditorResult(
        path: output,
        isVideo: true,
        duration: edit.length,
        cover: cover ?? input.cover,
      ),
    );
  }

  Future<void> _exportPhoto(
    _ExportRun run,
    MediaEditorInput input,
    MediaEdit edit,
    MediaInfo media,
    Uint8List? overlay,
    MediaEditorLimits limits,
  ) async {
    run.results.add(const DataSuccess(MediaExportProgress(0)));
    final String output = _output(photoExtension);
    final MediaCrop crop = edit.crop;
    final MediaCanvas canvas = edit.canvas(media);
    final Uint8List photo;
    try {
      photo = await _photos.render(
        PhotoRenderJob(
          source: input.path,
          output: output,
          crop: Rect.fromLTWH(crop.left, crop.top, crop.width, crop.height),
          rotateTurns: edit.rotateTurns,
          width: canvas.width,
          height: canvas.height,
          placement: Rect.fromLTWH(
            canvas.mediaLeft,
            canvas.mediaTop,
            canvas.mediaWidth,
            canvas.mediaHeight,
          ),
          overlayPng: overlay,
          maxBytes: limits.maxPhotoBytes,
          colorMatrix: edit.filter.matrix,
        ),
      );
    } on Object {
      await _fail(run, output, const MediaEditorFailure(exportKind));
      return;
    }
    await _finish(
      run,
      MediaEditorResult(path: output, isVideo: false, cover: photo),
    );
  }

  Future<void> _finish(_ExportRun run, MediaEditorResult exported) async {
    if (run.cancelled) {
      await _deleteQuietly(exported.path);
    } else {
      run.results.add(DataSuccess(MediaExportDone(exported)));
    }
    await run.results.close();
  }

  Future<Uint8List?> _videoCover(String output, int width, int height) async {
    final double scale = math.min(1, coverSide / math.max(width, height));
    try {
      final List<Uint8List> frames = await _videos.frames(
        output,
        at: const [Duration.zero],
        width: math.max(1, (width * scale).round()),
        height: math.max(1, (height * scale).round()),
      );
      return frames.firstOrNull;
    } on Object {
      return null;
    }
  }

  Future<void> _fail(
    _ExportRun run,
    String output,
    MediaEditorFailure failure,
  ) async {
    await _deleteQuietly(output);
    if (!run.cancelled) run.results.add(DataFailed(failure));
    await run.results.close();
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      await _delete(path);
    } on Object {
      return;
    }
  }

  String _output(String extension) {
    return '${_folder.path}/$outputPrefix${_clock().microsecondsSinceEpoch}.$extension';
  }

  Future<bool> _exceeds(String path, int? maxBytes) async {
    if (maxBytes == null) return false;
    final File file = File(path);
    return await file.exists() && await file.length() > maxBytes;
  }

  Future<void> _delete(String path) async {
    final File file = File(path);
    if (await file.exists()) await file.delete();
  }

  Future<DataState<T>> _guarded<T>(
    MediaEditorFailureKind kind,
    Future<T> Function() request,
  ) async {
    try {
      return DataSuccess<T>(await request());
    } on Object {
      return DataFailed(MediaEditorFailure(kind));
    }
  }
}

class _ExportRun {
  _ExportRun(this.results);

  final StreamController<DataState<MediaExport>> results;
  bool cancelled = false;
}
