import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:media_editor/src/domain/entities/library_access.dart';
import 'package:media_editor/src/domain/entities/library_photo.dart';
import 'package:media_editor/src/domain/entities/library_photo_page.dart';
import 'package:media_editor/src/domain/entities/media_edit.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure.dart';
import 'package:media_editor/src/domain/entities/media_editor_input.dart';
import 'package:media_editor/src/domain/entities/media_editor_limits.dart';
import 'package:media_editor/src/domain/entities/media_editor_result.dart';
import 'package:media_editor/src/domain/entities/media_export.dart';
import 'package:media_editor/src/domain/entities/media_info.dart';
import 'package:media_editor/src/domain/repositories/editor_repository.dart';
import 'package:media_editor/src/domain/repositories/sticker_library_repository.dart';
import 'package:media_editor/src/domain/resources/data_state.dart';
import 'package:media_editor/src/domain/usecases/export_edit.dart';
import 'package:media_editor/src/services/media_library.dart';
import 'package:media_editor/src/services/photo_renderer.dart';
import 'package:media_editor/src/services/video_playback.dart';
import 'package:media_editor/src/services/video_renderer.dart';

final Uint8List samplePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

List<LibraryItem> sampleLibrary([int count = 12]) => [
  for (int index = 0; index < count; index++)
    LibraryItem(
      id: 'item$index',
      isVideo: index == 1 || index == 4,
      duration: index == 1
          ? const Duration(seconds: 14)
          : index == 4
          ? const Duration(minutes: 1, seconds: 5)
          : Duration.zero,
    ),
];

List<LibraryPhoto> samplePhotos([int count = 12]) => [
  for (int index = 0; index < count; index++) LibraryPhoto(id: 'photo$index'),
];

class FakeMediaLibrary implements MediaLibrary {
  FakeMediaLibrary({List<LibraryItem>? items})
    : items = items ?? sampleLibrary();

  List<LibraryItem> items;
  MediaLibraryAccess requested = MediaLibraryAccess.full;
  MediaLibraryAccess current = MediaLibraryAccess.full;
  Object? error;
  bool hasFile = true;
  Uint8List? cover;
  Uint8List? sticker;
  Completer<void>? stickerGate;
  final List<(int, int)> pages = [];
  final List<bool> photosOnly = [];
  final List<(String, int)> stickers = [];
  int requests = 0;
  int settings = 0;
  int manages = 0;

  @override
  Future<MediaLibraryAccess> requestAccess() async {
    requests++;
    final Object? error = this.error;
    if (error != null) throw error;
    return requested;
  }

  @override
  Future<MediaLibraryAccess> access() async => current;

  @override
  Future<void> openSettings() async => settings++;

  @override
  Future<void> manageLimited() async => manages++;

  @override
  Future<List<LibraryItem>> recent({
    required int page,
    required int size,
    bool photosOnly = false,
  }) async {
    pages.add((page, size));
    this.photosOnly.add(photosOnly);
    final Object? error = this.error;
    if (error != null) throw error;
    return items.skip(page * size).take(size).toList();
  }

  @override
  Future<File?> file(String id) async {
    final Object? error = this.error;
    if (error != null) throw error;
    return hasFile ? File('/media/$id') : null;
  }

  @override
  Future<Uint8List?> thumbnailBytes(String id, {required int size}) async =>
      cover ?? samplePixel;

  @override
  Future<Uint8List?> imageBytes(String id, {required int maxSide}) async {
    stickers.add((id, maxSide));
    await stickerGate?.future;
    final Object? error = this.error;
    if (error != null) throw error;
    return hasFile ? sticker ?? samplePixel : null;
  }

  @override
  ImageProvider thumbnail(String id, {required int size}) =>
      MemoryImage(samplePixel);
}

class FakeVideoRenderer implements VideoRenderer {
  VideoInfo videoInfo = const VideoInfo(
    duration: Duration(seconds: 20),
    width: 1080,
    height: 1920,
  );
  Object? infoError;
  Object? framesError;
  List<Uint8List>? frameBytes;
  StreamController<double>? progress;
  final List<VideoRenderJob> jobs = [];
  final List<(String, List<Duration>, int, int)> frameCalls = [];
  int cancels = 0;

  @override
  Future<VideoInfo> info(String path) async {
    final Object? error = infoError;
    if (error != null) throw error;
    return videoInfo;
  }

  @override
  Future<List<Uint8List>> frames(
    String path, {
    required List<Duration> at,
    required int width,
    required int height,
  }) async {
    frameCalls.add((path, at, width, height));
    final Object? error = framesError;
    if (error != null) throw error;
    return frameBytes ?? [for (final Duration _ in at) samplePixel];
  }

  @override
  Stream<double> render(VideoRenderJob job) {
    jobs.add(job);
    final StreamController<double> controller = StreamController<double>();
    progress = controller;
    return controller.stream;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    final StreamController<double>? controller = progress;
    if (controller == null || controller.isClosed) return;
    controller.addError(const VideoRenderCancelled());
    await controller.close();
  }

  Future<void> finish() async => progress?.close();

  Future<void> fail(Object error) async {
    progress?.addError(error);
    await progress?.close();
  }
}

class FakePhotoRenderer implements PhotoRenderer {
  Size photoSize = const Size(3000, 4000);
  Object? sizeError;
  Object? renderError;
  Uint8List? rendered;
  Completer<void>? renderGate;
  final List<PhotoRenderJob> jobs = [];

  @override
  Future<Size> size(String path) async {
    final Object? error = sizeError;
    if (error != null) throw error;
    return photoSize;
  }

  @override
  Future<Uint8List> render(PhotoRenderJob job) async {
    jobs.add(job);
    await renderGate?.future;
    final Object? error = renderError;
    if (error != null) throw error;
    return rendered ?? samplePixel;
  }
}

class FakeVideoPlayback implements VideoPlayback {
  final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  final List<String> calls = [];
  String? path;
  bool playing = false;
  Duration at = Duration.zero;

  @override
  Listenable get changes => _changes;

  @override
  bool get isReady => path != null;

  @override
  Duration get position => at;

  @override
  bool get isPlaying => playing;

  @override
  Future<void> open(String path) async {
    calls.add('open $path');
    this.path = path;
    playing = true;
    _changes.value++;
  }

  @override
  Future<void> play() async {
    calls.add('play');
    playing = true;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing = false;
  }

  @override
  Future<void> loop(Duration start, Duration end) async =>
      calls.add('loop ${start.inSeconds}-${end.inSeconds}');

  @override
  Widget view() => const ColoredBox(color: Color(0xFF444444));

  @override
  Future<void> close() async => calls.add('close');
}

class FakeEditorRepository implements EditorRepository {
  MediaInfo videoMedia = const MediaInfo(
    width: 1080,
    height: 1920,
    duration: Duration(seconds: 20),
  );
  MediaInfo photoMedia = const MediaInfo(width: 3000, height: 4000);
  DataState<MediaInfo>? mediaResult;
  DataState<List<Uint8List>>? framesResult;
  StreamController<DataState<MediaExport>>? exporting;
  final List<ExportEditParams> exports = [];
  final List<MediaEditorResult> discarded = [];
  final List<int> frameCounts = [];
  int cancels = 0;
  int abandoned = 0;

  @override
  Future<DataState<MediaInfo>> media(MediaEditorInput input) async =>
      mediaResult ?? DataSuccess(input.isVideo ? videoMedia : photoMedia);

  @override
  Future<DataState<List<Uint8List>>> frames(
    MediaEditorInput input, {
    required Duration duration,
    required int count,
    required int width,
    required int height,
  }) async {
    frameCounts.add(count);
    return framesResult ??
        DataSuccess([for (int index = 0; index < count; index++) samplePixel]);
  }

  @override
  Stream<DataState<MediaExport>> export(
    MediaEditorInput input, {
    required MediaEdit edit,
    required MediaInfo media,
    Uint8List? overlay,
    MediaEditorLimits limits = const MediaEditorLimits(),
  }) {
    exports.add(
      ExportEditParams(
        input: input,
        edit: edit,
        media: media,
        overlay: overlay,
        limits: limits,
      ),
    );
    final StreamController<DataState<MediaExport>> controller =
        StreamController<DataState<MediaExport>>(onCancel: () => abandoned++);
    exporting = controller;
    return controller.stream;
  }

  @override
  Future<DataState<void>> cancelExport() async {
    cancels++;
    return const DataSuccess(null);
  }

  @override
  Future<DataState<void>> discard(MediaEditorResult exported) async {
    discarded.add(exported);
    return const DataSuccess(null);
  }

  void progress(double value) =>
      exporting?.add(DataSuccess(MediaExportProgress(value)));

  Future<void> finish(MediaEditorResult result) async {
    exporting?.add(DataSuccess(MediaExportDone(result)));
    await exporting?.close();
  }

  Future<void> fail(MediaEditorFailure failure) async {
    exporting?.add(DataFailed(failure));
    await exporting?.close();
  }
}

class FakeStickerLibraryRepository implements StickerLibraryRepository {
  FakeStickerLibraryRepository({List<LibraryPhoto>? items})
    : items = items ?? samplePhotos();

  List<LibraryPhoto> items;
  LibraryAccess requested = LibraryAccess.full;
  LibraryAccess current = LibraryAccess.full;
  DataState<LibraryAccess>? requestResult;
  DataState<LibraryPhotoPage>? pageResult;
  DataState<Uint8List>? stickerResult;
  Completer<void>? stickerGate;
  Completer<void>? pageGate;
  final List<int> pages = [];
  final List<LibraryPhoto> stickers = [];
  int requests = 0;
  int checks = 0;
  int settings = 0;
  int manages = 0;

  @override
  Future<DataState<LibraryAccess>> requestAccess() async {
    requests++;
    return requestResult ?? DataSuccess(requested);
  }

  @override
  Future<DataState<LibraryAccess>> access() async {
    checks++;
    return DataSuccess(current);
  }

  @override
  Future<DataState<LibraryPhotoPage>> photos({
    required int index,
    required int size,
  }) async {
    pages.add(index);
    await pageGate?.future;
    final DataState<LibraryPhotoPage>? result = pageResult;
    if (result != null) return result;
    final List<LibraryPhoto> slice = items
        .skip(index * size)
        .take(size)
        .toList();
    return DataSuccess(
      LibraryPhotoPage(items: slice, hasMore: slice.length == size),
    );
  }

  @override
  Future<DataState<Uint8List>> sticker(LibraryPhoto photo) async {
    stickers.add(photo);
    await stickerGate?.future;
    return stickerResult ?? DataSuccess(samplePixel);
  }

  @override
  Future<DataState<void>> openSettings() async {
    settings++;
    return const DataSuccess(null);
  }

  @override
  Future<DataState<void>> manageAccess() async {
    manages++;
    return const DataSuccess(null);
  }
}
