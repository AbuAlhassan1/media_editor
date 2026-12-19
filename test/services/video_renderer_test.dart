import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:media_editor/src/services/video_renderer.dart';

class _FakeEditor extends ProVideoEditor {
  int rotation = 0;
  bool holds = false;
  Object? error;
  final List<(String, VideoRenderData)> renders = [];
  final List<String> cancels = [];
  final Map<String, Completer<void>> _running = {};

  @override
  void initializeStream() {}

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async => VideoMetadata(
    duration: const Duration(seconds: 12),
    extension: 'mp4',
    fileSize: 0,
    resolution: const Size(1080, 1920),
    rotation: rotation,
    bitrate: 0,
  );

  @override
  Future<String> renderVideoToFile(
    String filePath,
    VideoRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    renders.add((filePath, value));
    await Future<void>.delayed(Duration.zero);
    progressCtrl.add(ProgressModel(id: value.id, progress: 0.5));
    await Future<void>.delayed(Duration.zero);
    final Object? failure = error;
    if (failure != null) throw failure;
    if (holds) {
      final Completer<void> done = Completer<void>();
      _running[value.id] = done;
      await done.future;
    }
    File(filePath).writeAsBytesSync([0]);
    progressCtrl.add(ProgressModel(id: value.id, progress: 1));
    await Future<void>.delayed(Duration.zero);
    return filePath;
  }

  @override
  Future<void> cancel(String taskId) async {
    cancels.add(taskId);
    _running.remove(taskId)?.completeError(const RenderCanceledException());
  }
}

void main() {
  late Directory folder;
  late _FakeEditor editor;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('video_renderer_test');
    editor = _FakeEditor();
  });

  tearDown(() => folder.deleteSync(recursive: true));

  VideoRenderJob job({
    bool crops = true,
    Uint8List? overlay,
    int? maxBytes,
    List<double>? colorMatrix,
  }) => VideoRenderJob(
    source: '/media/clip.mp4',
    output: '${folder.path}/edited.mp4',
    start: const Duration(seconds: 1),
    end: const Duration(seconds: 4),
    sourceWidth: 1080,
    sourceHeight: 1920,
    cropX: crops ? 100 : 0,
    cropY: crops ? 200 : 0,
    cropWidth: crops ? 800 : 1080,
    cropHeight: crops ? 800 : 1920,
    rotateTurns: 1,
    outputWidth: 1080,
    outputHeight: 1920,
    overlayPng: overlay,
    maxBytes: maxBytes,
    colorMatrix: colorMatrix,
  );

  test('the info carries the display size, length and file rotation', () async {
    editor.rotation = 90;

    final VideoInfo info = await proVideoEditorRendererOver(editor)
        .info('/media/clip.mp4');

    expect((info.width, info.height), (1080, 1920));
    expect(info.duration, const Duration(seconds: 12));
    expect(info.rotation, 90);
  });

  test('without an overlay one pass trims, crops, turns and sets the clip on '
      'the canvas', () async {
    final List<double> progress = await proVideoEditorRendererOver(editor)
        .render(job())
        .toList();

    final (String path, VideoRenderData data) = editor.renders.single;
    expect(path, '${folder.path}/edited.mp4');
    expect(data.startTime, const Duration(seconds: 1));
    expect(data.endTime, const Duration(seconds: 4));
    expect(data.transform!.x, 100);
    expect(data.transform!.width, 800);
    expect(data.transform!.rotateTurns, 1);
    expect(data.transform!.scaleX, isNull);
    expect(data.transform!.scaleY, isNull);
    expect(data.qualityConfig!.preset, VideoQualityPreset.custom);
    expect(data.qualityConfig!.resolution, const Size(1080, 1920));
    expect(data.imageLayers, isNull);
    expect(progress, [0.5, 1]);
  });

  test('the full frame sends no crop', () async {
    await proVideoEditorRendererOver(editor).render(job(crops: false)).toList();

    final ExportTransform transform = editor.renders.single.$2.transform!;
    expect(
      (transform.x, transform.y, transform.width, transform.height),
      (null, null, null, null),
    );
    expect(transform.rotateTurns, 1);
  });

  test('an overlay is laid over the finished canvas in a second pass that '
      'is then removed', () async {
    final Uint8List overlay = Uint8List.fromList([1]);

    final List<double> progress = await proVideoEditorRendererOver(editor)
        .render(job(overlay: overlay))
        .toList();

    expect(editor.renders, hasLength(2));
    final (String basePath, VideoRenderData first) = editor.renders.first;
    final (String outputPath, VideoRenderData second) = editor.renders.last;
    expect(basePath, '${folder.path}/edited_base.mp4');
    expect(first.imageLayers, isNull);
    expect(first.transform!.width, 800);
    expect(first.transform!.rotateTurns, 1);
    expect(first.startTime, const Duration(seconds: 1));
    expect(first.qualityConfig!.resolution, const Size(1080, 1920));
    expect(outputPath, '${folder.path}/edited.mp4');
    expect(second.transform, isNull);
    expect(second.startTime, isNull);
    expect(second.videoSegments!.single.video.file!.path, basePath);
    expect(second.imageLayers, hasLength(1));
    expect(second.qualityConfig!.resolution, const Size(1080, 1920));
    expect(progress, [0.25, 0.5, 0.75, 1]);
    expect(File(basePath).existsSync(), isFalse);
    expect(File(outputPath).existsSync(), isTrue);
  });

  test('the finished file has its index at the start, the first of two passes '
      'does not need it', () async {
    await proVideoEditorRendererOver(editor).render(job()).toList();
    await proVideoEditorRendererOver(editor)
        .render(job(overlay: Uint8List.fromList([1])))
        .toList();

    final List<bool> fastStarts = [
      for (final (String _, VideoRenderData data) in editor.renders)
        data.shouldOptimizeForNetworkUse,
    ];
    expect(fastStarts, [true, false, true]);
  });

  test('a size limit lowers the bitrate of both passes', () async {
    await proVideoEditorRendererOver(editor)
        .render(job(overlay: Uint8List.fromList([1]), maxBytes: 1000 * 1000))
        .toList();

    final List<int> bitrates = [
      for (final (String _, VideoRenderData data) in editor.renders)
        data.qualityConfig!.bitrate,
    ];
    expect(bitrates, [2144000, 2144000]);
  });

  test('without a size limit the bitrate is the default', () async {
    await proVideoEditorRendererOver(editor).render(job()).toList();

    expect(
      editor.renders.single.$2.qualityConfig!.bitrate,
      VideoQualityPreset.custom.bitrate,
    );
  });

  test('a color matrix filters the video in the first pass only, so the '
      'overlay keeps its colors', () async {
    const List<double> matrix = <double>[
      1, 0, 0, 0, 0, //
      0, 1, 0, 0, 0, //
      0, 0, 1, 0, 0, //
      0, 0, 0, 1, 0, //
    ];

    await proVideoEditorRendererOver(editor)
        .render(job(overlay: Uint8List.fromList([1]), colorMatrix: matrix))
        .toList();

    expect(editor.renders.first.$2.colorFilters.single.matrix, matrix);
    expect(editor.renders.last.$2.colorFilters, isEmpty);
  });

  test('a cancelled render ends with VideoRenderCancelled', () async {
    editor.holds = true;
    final ProVideoEditorRenderer renderer = proVideoEditorRendererOver(editor);
    final Future<List<double>> progress = renderer.render(job()).toList();
    await pumpEventQueue();

    await renderer.cancel();

    await expectLater(progress, throwsA(isA<VideoRenderCancelled>()));
    expect(editor.cancels, [editor.renders.single.$2.id]);
  });

  test('cancelling the first of two passes removes it and stops', () async {
    editor.holds = true;
    final ProVideoEditorRenderer renderer = proVideoEditorRendererOver(editor);
    final Future<List<double>> progress = renderer
        .render(job(overlay: Uint8List(1)))
        .toList();
    await pumpEventQueue();
    File('${folder.path}/edited_base.mp4').writeAsBytesSync([0]);

    await renderer.cancel();

    await expectLater(progress, throwsA(isA<VideoRenderCancelled>()));
    expect(editor.renders, hasLength(1));
    expect(File('${folder.path}/edited_base.mp4').existsSync(), isFalse);
  });

  test('a failed pass is reported and leaves no first pass behind', () async {
    editor.error = StateError('encoder');

    await expectLater(
      proVideoEditorRendererOver(editor)
          .render(job(overlay: Uint8List(1)))
          .toList(),
      throwsA(isA<StateError>()),
    );
    expect(File('${folder.path}/edited_base.mp4').existsSync(), isFalse);
  });
}
