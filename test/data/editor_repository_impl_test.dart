import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/data/repositories/editor_repository_impl.dart';
import 'package:media_editor/src/domain/entities/media_crop.dart';
import 'package:media_editor/src/domain/entities/media_edit.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure_kind.dart';
import 'package:media_editor/src/domain/entities/media_editor_input.dart';
import 'package:media_editor/src/domain/entities/media_editor_limits.dart';
import 'package:media_editor/src/domain/entities/media_editor_result.dart';
import 'package:media_editor/src/domain/entities/media_export.dart';
import 'package:media_editor/src/domain/entities/media_info.dart';
import 'package:media_editor/src/domain/resources/data_state.dart';
import 'package:media_editor/src/services/photo_renderer.dart';
import 'package:media_editor/src/services/video_renderer.dart';

import '../helpers/fakes.dart';

void main() {
  const MediaEditorInput video = MediaEditorInput(
    path: '/media/clip.mp4',
    isVideo: true,
  );
  const MediaEditorInput photo = MediaEditorInput(
    path: '/media/photo.jpg',
    isVideo: false,
  );
  const MediaInfo videoMedia = MediaInfo(
    width: 1080,
    height: 1920,
    duration: Duration(seconds: 20),
  );
  const MediaInfo photoMedia = MediaInfo(width: 3000, height: 4000);
  const MediaCrop crop = MediaCrop(
    left: 0.1,
    top: 0.2,
    width: 0.5,
    height: 0.25,
  );
  final DateTime now = DateTime(2026, 12, 12, 10);

  late Directory folder;
  late FakeVideoRenderer videos;
  late FakePhotoRenderer photos;
  late EditorRepositoryImpl repository;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('media_editor_test');
    videos = FakeVideoRenderer();
    photos = FakePhotoRenderer();
    repository = EditorRepositoryImpl(
      videos,
      photos,
      folder: folder,
      clock: () => now,
    );
  });

  tearDown(() => folder.deleteSync(recursive: true));

  String outputOf(String extension) =>
      '${folder.path}/media_editor_${now.microsecondsSinceEpoch}.$extension';

  T dataOf<T>(DataState<T> result) => switch (result) {
    DataSuccess(:final data) => data,
    DataFailed(:final failure) => fail('expected data, got $failure'),
  };

  MediaEditorFailure failureOf<T>(DataState<T> result) => switch (result) {
    DataSuccess() => fail('expected a failure'),
    DataFailed(:final failure) => failure,
  };

  test('a video reports its upright size and length', () async {
    expect(dataOf(await repository.media(video)), videoMedia);
  });

  test('a photo reports its size in whole pixels', () async {
    photos.photoSize = const Size(3000.4, 3999.6);

    expect(dataOf(await repository.media(photo)), photoMedia);
  });

  test('a media read error is the media failure', () async {
    videos.infoError = PlatformException(code: 'broken');
    photos.sizeError = const FileSystemException('missing');

    expect(
      failureOf(await repository.media(video)).kind,
      EditorRepositoryImpl.mediaKind,
    );
    expect(
      failureOf(await repository.media(photo)).kind,
      EditorRepositoryImpl.mediaKind,
    );
  });

  test('trim frames are taken from the middle of equal slices', () async {
    final List<Uint8List> frames = dataOf(
      await repository.frames(
        video,
        duration: const Duration(seconds: 8),
        count: 4,
        width: 120,
        height: 160,
      ),
    );

    expect(frames, hasLength(4));
    final (String path, List<Duration> at, int width, int height) call =
        videos.frameCalls.single;
    expect(call.$1, video.path);
    expect(call.$2, const [
      Duration(seconds: 1),
      Duration(seconds: 3),
      Duration(seconds: 5),
      Duration(seconds: 7),
    ]);
    expect((call.$3, call.$4), (120, 160));
  });

  test('a photo has no trim frames and asks for none', () async {
    final List<Uint8List> frames = dataOf(
      await repository.frames(
        photo,
        duration: Duration.zero,
        count: 8,
        width: 120,
        height: 160,
      ),
    );

    expect(frames, isEmpty);
    expect(videos.frameCalls, isEmpty);
  });

  test('a video export sends the crop in even pixels and its trim', () async {
    final MediaEdit edit = MediaEdit.initial(videoMedia).copyWith(
      trimStart: const Duration(seconds: 2),
      trimEnd: const Duration(seconds: 12),
      crop: crop,
      rotateTurns: 1,
    );
    final Uint8List overlay = Uint8List.fromList([1, 2, 3]);
    final List<DataState<MediaExport>> results = [];
    final StreamSubscription<DataState<MediaExport>> subscription = repository
        .export(video, edit: edit, media: videoMedia, overlay: overlay)
        .listen(results.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    final VideoRenderJob job = videos.jobs.single;
    expect(job.source, video.path);
    expect(job.output, outputOf(EditorRepositoryImpl.videoExtension));
    expect(job.start, const Duration(seconds: 2));
    expect(job.end, const Duration(seconds: 12));
    expect((job.cropX, job.cropY), (108, 384));
    expect((job.cropWidth, job.cropHeight), (540, 480));
    expect(job.rotateTurns, 1);
    expect((job.sourceWidth, job.sourceHeight), (1080, 1920));
    expect((job.outputWidth, job.outputHeight), (468, 832));
    expect(job.overlayPng, same(overlay));
  });

  test('a large video is scaled down onto the 1080 by 1920 canvas', () async {
    const MediaInfo wide = MediaInfo(
      width: 3840,
      height: 2160,
      duration: Duration(seconds: 5),
    );
    final StreamSubscription<DataState<MediaExport>> subscription = repository
        .export(video, edit: MediaEdit.initial(wide), media: wide)
        .listen((_) {});
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    final VideoRenderJob job = videos.jobs.single;
    expect((job.cropWidth, job.cropHeight), (3840, 2160));
    expect((job.outputWidth, job.outputHeight), (1080, 1920));
  });

  test(
    'a video export reports progress, then the new file and its cover',
    () async {
      final MediaEdit edit = MediaEdit.initial(videoMedia)
          .copyWith(trimEnd: const Duration(seconds: 10));
      final List<DataState<MediaExport>> results = [];
      final Completer<void> done = Completer<void>();
      repository
          .export(video, edit: edit, media: videoMedia)
          .listen(results.add, onDone: done.complete);
      await pumpEventQueue();

      videos.progress!.add(0.5);
      await pumpEventQueue();
      await videos.finish();
      await done.future;

      final List<MediaExport> values = results.map(dataOf).toList();
      expect(values.take(2), const [
        MediaExportProgress(0),
        MediaExportProgress(0.5),
      ]);
      final MediaEditorResult exported =
          (values.last as MediaExportDone).result;
      expect(exported.path, outputOf(EditorRepositoryImpl.videoExtension));
      expect(exported.isVideo, isTrue);
      expect(exported.duration, const Duration(seconds: 10));
      expect(exported.cover, samplePixel);
      final (String path, List<Duration> at, int width, int height) cover =
          videos.frameCalls.single;
      expect(cover.$1, exported.path);
      expect(cover.$2, const [Duration.zero]);
      expect((cover.$3, cover.$4), (338, 600));
    },
  );

  test('a video without a readable cover keeps the original cover', () async {
    videos.framesError = PlatformException(code: 'no frame');
    final MediaEditorInput withCover = MediaEditorInput(
      path: video.path,
      isVideo: true,
      cover: Uint8List.fromList([9]),
    );
    final Future<List<DataState<MediaExport>>> results = repository
        .export(
          withCover,
          edit: MediaEdit.initial(videoMedia),
          media: videoMedia,
        )
        .toList();
    await pumpEventQueue();
    await videos.finish();

    final MediaExport last = dataOf((await results).last);
    expect((last as MediaExportDone).result.cover, same(withCover.cover));
  });

  test('the size limits reach the renderers', () async {
    const MediaEditorLimits limits = MediaEditorLimits(
      maxVideoBytes: 15000000,
      maxPhotoBytes: 5000000,
    );
    final Future<List<DataState<MediaExport>>> results = repository
        .export(
          video,
          edit: MediaEdit.initial(videoMedia),
          media: videoMedia,
          limits: limits,
        )
        .toList();
    await pumpEventQueue();
    await videos.finish();
    await results;
    await repository
        .export(
          photo,
          edit: const MediaEdit(),
          media: photoMedia,
          limits: limits,
        )
        .toList();

    expect(videos.jobs.single.maxBytes, 15000000);
    expect(photos.jobs.single.maxBytes, 5000000);
  });

  test(
    'a video that ends up over its size limit fails and is deleted',
    () async {
      final Future<List<DataState<MediaExport>>> results = repository
          .export(
            video,
            edit: MediaEdit.initial(videoMedia),
            media: videoMedia,
            limits: const MediaEditorLimits(maxVideoBytes: 3),
          )
          .toList();
      await pumpEventQueue();
      final File output = File(outputOf(EditorRepositoryImpl.videoExtension))
        ..writeAsBytesSync([0, 1, 2, 3]);

      await videos.finish();
      final MediaEditorFailure failure = failureOf((await results).last);

      expect(failure.kind, MediaEditorFailureKind.export);
      expect(output.existsSync(), isFalse);
    },
  );

  test('a cancelled export is the cancelled failure', () async {
    final Future<List<DataState<MediaExport>>> results = repository
        .export(video, edit: MediaEdit.initial(videoMedia), media: videoMedia)
        .toList();
    await pumpEventQueue();

    expect(await repository.cancelExport(), isA<DataSuccess<void>>());
    final MediaEditorFailure failure = failureOf((await results).last);

    expect(failure.kind, MediaEditorFailureKind.cancelled);
    expect(videos.cancels, 1);
  });

  test('a failed export deletes its half-written file', () async {
    final Future<List<DataState<MediaExport>>> results = repository
        .export(video, edit: MediaEdit.initial(videoMedia), media: videoMedia)
        .toList();
    await pumpEventQueue();
    final File output = File(outputOf(EditorRepositoryImpl.videoExtension))
      ..writeAsBytesSync([0]);

    await videos.fail(PlatformException(code: 'encoder'));
    final MediaEditorFailure failure = failureOf((await results).last);

    expect(failure.kind, EditorRepositoryImpl.exportKind);
    expect(output.existsSync(), isFalse);
  });

  test('a photo export renders the crop and turns in the middle of the 9:16 '
      'canvas', () async {
    final Uint8List rendered = Uint8List.fromList([4, 5, 6]);
    photos.rendered = rendered;
    final MediaEdit edit = const MediaEdit().copyWith(
      crop: crop,
      rotateTurns: 3,
    );
    final Uint8List overlay = Uint8List.fromList([7]);

    final List<DataState<MediaExport>> results = await repository
        .export(photo, edit: edit, media: photoMedia, overlay: overlay)
        .toList();

    final PhotoRenderJob job = photos.jobs.single;
    expect(job.source, photo.path);
    expect(job.output, outputOf(EditorRepositoryImpl.photoExtension));
    expect(job.crop, const Rect.fromLTWH(0.1, 0.2, 0.5, 0.25));
    expect(job.rotateTurns, 3);
    expect((job.width, job.height), (990, 1760));
    expect(job.placement, const Rect.fromLTWH(0, 137.5, 990, 1485));
    expect(job.overlayPng, same(overlay));
    final List<MediaExport> values = results.map(dataOf).toList();
    expect(values.first, const MediaExportProgress(0));
    final MediaEditorResult exported = (values.last as MediaExportDone).result;
    expect(exported.path, job.output);
    expect(exported.isVideo, isFalse);
    expect(exported.cover, same(rendered));
  });

  test('a failed photo export is the export failure', () async {
    photos.renderError = const FileSystemException('full');

    final List<DataState<MediaExport>> results = await repository
        .export(photo, edit: const MediaEdit(), media: photoMedia)
        .toList();

    expect(failureOf(results.last).kind, EditorRepositoryImpl.exportKind);
  });

  test('a video that reports no length cannot be edited', () async {
    videos.videoInfo = const VideoInfo(
      duration: Duration.zero,
      width: 1080,
      height: 1920,
    );

    expect(
      failureOf(await repository.media(video)).kind,
      EditorRepositoryImpl.mediaKind,
    );
  });

  test('a video export left before it ends deletes its file and sends '
      'nothing more', () async {
    final List<DataState<MediaExport>> results = [];
    final StreamSubscription<DataState<MediaExport>> subscription = repository
        .export(video, edit: MediaEdit.initial(videoMedia), media: videoMedia)
        .listen(results.add);
    await pumpEventQueue();
    final File output = File(outputOf(EditorRepositoryImpl.videoExtension))
      ..writeAsBytesSync([0]);

    await subscription.cancel();
    await videos.finish();
    await untilDeleted(output);

    expect(output.existsSync(), isFalse);
    expect(results.map(dataOf), everyElement(isA<MediaExportProgress>()));
    expect(videos.frameCalls, isEmpty);
  });

  test('a photo export left before it ends deletes its file', () async {
    final Completer<void> gate = Completer<void>();
    photos.renderGate = gate;
    final StreamSubscription<DataState<MediaExport>> subscription = repository
        .export(photo, edit: const MediaEdit(), media: photoMedia)
        .listen((_) {});
    await pumpEventQueue();
    final File output = File(outputOf(EditorRepositoryImpl.photoExtension))
      ..writeAsBytesSync([0]);

    await subscription.cancel();
    gate.complete();
    await untilDeleted(output);

    expect(output.existsSync(), isFalse);
  });

  test('discarding an export deletes its file', () async {
    final File output = File('${folder.path}/media_editor_old.mp4')
      ..writeAsBytesSync([0]);

    final DataState<void> result = await repository.discard(
      MediaEditorResult(path: output.path, isVideo: true),
    );

    expect(result, isA<DataSuccess<void>>());
    expect(output.existsSync(), isFalse);
    expect(
      await repository.discard(
        MediaEditorResult(path: output.path, isVideo: true),
      ),
      isA<DataSuccess<void>>(),
    );
  });
}

Future<void> untilDeleted(File file) async {
  final DateTime deadline = DateTime.now().add(const Duration(seconds: 5));
  while (file.existsSync() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
