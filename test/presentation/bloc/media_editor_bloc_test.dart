import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure_kind.dart';
import 'package:media_editor/src/domain/entities/media_editor_result.dart';
import 'package:media_editor/src/domain/resources/data_state.dart';
import 'package:media_editor/src/domain/entities/editor_step.dart';
import 'package:media_editor/src/domain/entities/library_photo.dart';
import 'package:media_editor/src/domain/entities/media_aspect.dart';
import 'package:media_editor/src/domain/entities/media_crop.dart';
import 'package:media_editor/src/domain/entities/media_editor_input.dart';
import 'package:media_editor/src/domain/entities/media_editor_limits.dart';
import 'package:media_editor/src/domain/entities/editor_layer.dart';
import 'package:media_editor/src/domain/entities/sticker_shape.dart';
import 'package:media_editor/src/domain/entities/media_info.dart';
import 'package:media_editor/src/domain/entities/editor_text_color.dart';
import 'package:media_editor/src/domain/usecases/cancel_export.dart';
import 'package:media_editor/src/domain/usecases/discard_export.dart';
import 'package:media_editor/src/domain/usecases/export_edit.dart';
import 'package:media_editor/src/domain/usecases/load_sticker.dart';
import 'package:media_editor/src/domain/usecases/load_media.dart';
import 'package:media_editor/src/domain/usecases/load_trim_frames.dart';
import 'package:media_editor/src/presentation/bloc/media_editor/media_editor_bloc.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeEditorRepository editor;
  late FakeStickerLibraryRepository library;
  late List<MediaEditorResult> posts;
  late bool postAnswer;
  Completer<void>? postGate;
  Object? postError;
  late MediaEditorBloc bloc;

  const MediaEditorInput video = MediaEditorInput(
    path: '/media/clip.mp4',
    isVideo: true,
  );
  const MediaEditorInput photo = MediaEditorInput(
    path: '/media/photo.jpg',
    isVideo: false,
  );
  const MediaEditorResult exported = MediaEditorResult(
    path: '/tmp/media_editor_1.mp4',
    isVideo: true,
    duration: Duration(seconds: 20),
  );
  const LibraryPhoto stickerItem = LibraryPhoto(id: 'item0');

  setUp(() {
    editor = FakeEditorRepository();
    library = FakeStickerLibraryRepository();
    posts = [];
    postAnswer = true;
    postGate = null;
    postError = null;
    bloc = MediaEditorBloc(
      LoadMedia(editor),
      LoadTrimFrames(editor),
      ExportEdit(editor),
      CancelExport(editor),
      DiscardExport(editor),
      LoadSticker(library),
      (MediaEditorResult result) async {
        posts.add(result);
        await postGate?.future;
        final Object? error = postError;
        if (error != null) throw error;
        return postAnswer;
      },
    );
  });

  tearDown(() => bloc.close());

  Future<void> send(MediaEditorEvent event) async {
    bloc.add(event);
    await pumpEventQueue();
  }

  Future<void> open([MediaEditorInput input = video]) =>
      send(MediaEditorOpened(input));

  Future<void> addText(String text) async {
    await send(const MediaEditorTextStarted());
    await send(MediaEditorTextChanged(text));
    await send(const MediaEditorTextSubmitted());
  }

  Future<void> share() async {
    await send(MediaEditorShareRequested(overlay: Uint8List.fromList([1, 2])));
  }

  group('loading', () {
    test('a video opens ready with its frames and the whole length', () async {
      await open();

      expect(bloc.state.status, MediaEditorStatus.ready);
      expect(bloc.state.input, video);
      expect(bloc.state.media, editor.videoMedia);
      expect(bloc.state.isVideo, isTrue);
      expect(bloc.state.edit.trimStart, Duration.zero);
      expect(bloc.state.edit.trimEnd, const Duration(seconds: 20));
      expect(bloc.state.frames, hasLength(MediaEditorBloc.frameCount));
      expect(editor.frameCounts, [MediaEditorBloc.frameCount]);
      expect(bloc.state.step, EditorStep.trimCrop);
    });

    test('a photo opens ready and asks for no frames', () async {
      await open(photo);

      expect(bloc.state.status, MediaEditorStatus.ready);
      expect(bloc.state.isVideo, isFalse);
      expect(bloc.state.frames, isEmpty);
      expect(editor.frameCounts, isEmpty);
    });

    test('with limits a long video keeps only what they allow, the handles '
        'cannot select more and the export carries them', () async {
      const MediaEditorLimits limits = MediaEditorLimits(
        maxVideoLength: Duration(seconds: 20),
        maxVideoBytes: 15000000,
      );
      await bloc.close();
      bloc = MediaEditorBloc(
        LoadMedia(editor),
        LoadTrimFrames(editor),
        ExportEdit(editor),
        CancelExport(editor),
        DiscardExport(editor),
        LoadSticker(library),
        (MediaEditorResult result) async => true,
        limits: limits,
      );
      editor.videoMedia = const MediaInfo(
        width: 1080,
        height: 1920,
        duration: Duration(minutes: 3),
      );

      await open();
      expect(bloc.state.edit.trimEnd, const Duration(seconds: 20));

      await send(const MediaEditorTrimEndChanged(Duration(seconds: 90)));
      expect(bloc.state.edit.trimEnd, const Duration(seconds: 20));

      await send(const MediaEditorTrimStartChanged(Duration(seconds: 5)));
      await send(const MediaEditorTrimEndChanged(Duration(seconds: 90)));
      expect(bloc.state.edit.trimEnd, const Duration(seconds: 25));

      await share();
      expect(editor.exports.single.limits, limits);
    });

    test('a long video keeps the first sixty seconds', () async {
      editor.videoMedia = const MediaInfo(
        width: 1080,
        height: 1920,
        duration: Duration(minutes: 3),
      );

      await open();

      expect(bloc.state.edit.trimEnd, const Duration(seconds: 60));
    });

    test('frames that fail to load leave the editor usable', () async {
      editor.framesResult = const DataFailed(
        MediaEditorFailure(MediaEditorFailureKind.media),
      );

      await open();

      expect(bloc.state.status, MediaEditorStatus.ready);
      expect(bloc.state.frames, isEmpty);
    });

    test('media that cannot be read fails and retry loads it again', () async {
      editor.mediaResult = const DataFailed(
        MediaEditorFailure(MediaEditorFailureKind.media),
      );

      await open();

      expect(bloc.state.status, MediaEditorStatus.failed);
      expect(
        bloc.state.failure,
        const MediaEditorFailure(MediaEditorFailureKind.media),
      );

      editor.mediaResult = null;
      await send(const MediaEditorRetried());

      expect(bloc.state.status, MediaEditorStatus.ready);
      expect(bloc.state.failure, isNull);
    });

    test('retry does nothing once the editor is ready', () async {
      await open();

      await send(const MediaEditorRetried());

      expect(editor.frameCounts, hasLength(1));
    });
  });

  group('trim and crop', () {
    test('the trim handles keep one to sixty seconds between them', () async {
      await open();

      await send(const MediaEditorTrimStartChanged(Duration(seconds: 5)));
      await send(const MediaEditorTrimEndChanged(Duration(seconds: 5)));

      expect(bloc.state.edit.trimStart, const Duration(seconds: 5));
      expect(bloc.state.edit.trimEnd, const Duration(seconds: 6));

      await send(const MediaEditorTrimStartChanged(Duration(seconds: 30)));

      expect(bloc.state.edit.trimStart, const Duration(seconds: 5));
      expect(bloc.state.edit.length, const Duration(seconds: 1));
    });

    test('a crop is kept inside the media', () async {
      await open(photo);

      await send(
        const MediaEditorCropChanged(
          MediaCrop(left: 0.8, top: -0.2, width: 0.5, height: 0.5),
        ),
      );

      final MediaCrop crop = bloc.state.edit.crop;
      expect(crop.left + crop.width, lessThanOrEqualTo(1));
      expect(crop.top, greaterThanOrEqualTo(0));
    });

    test('a square aspect centres a square crop on the media', () async {
      await open(photo);

      await send(const MediaEditorAspectSelected(MediaAspect.square));

      expect(bloc.state.edit.aspect, MediaAspect.square);
      expect(bloc.state.edit.crop.width, 1);
      expect(bloc.state.edit.crop.height, closeTo(0.75, 1e-9));
      expect(bloc.state.edit.crop.top, closeTo(0.125, 1e-9));
    });

    test('rotating turns a quarter each press and wraps after four', () async {
      await open(photo);

      for (int press = 1; press <= 4; press++) {
        await send(const MediaEditorRotatePressed());
        expect(bloc.state.edit.rotateTurns, press % 4);
      }
    });

    test('nothing is edited before the media is ready', () async {
      editor.mediaResult = const DataFailed(
        MediaEditorFailure(MediaEditorFailureKind.media),
      );
      await open();

      await send(const MediaEditorRotatePressed());
      await send(const MediaEditorStepSelected(EditorStep.decorate));

      expect(bloc.state.edit.rotateTurns, 0);
      expect(bloc.state.step, EditorStep.trimCrop);
    });
  });

  group('steps and layers', () {
    test('changing step clears the selection and any text draft', () async {
      await open();
      await send(const MediaEditorStepSelected(EditorStep.decorate));
      await send(const MediaEditorStickerPicked(stickerItem));
      await send(const MediaEditorTextStarted());

      await send(const MediaEditorStepSelected(EditorStep.trimCrop));

      expect(bloc.state.step, EditorStep.trimCrop);
      expect(bloc.state.selectedLayer, isNull);
      expect(bloc.state.textDraft, isNull);
      expect(bloc.state.edit.layers, hasLength(1));
    });

    test('a picked sticker becomes a selected layer in the middle', () async {
      await open();

      await send(const MediaEditorStickerPicked(stickerItem));

      final EditorLayer layer = bloc.state.edit.layers.single;
      expect(layer, isA<StickerLayer>());
      expect((layer as StickerLayer).bytes, samplePixel);
      expect((layer.centerX, layer.centerY), (0.5, 0.5));
      expect(bloc.state.selectedLayer, layer.id);
      expect(library.stickers, [stickerItem]);
    });

    test(
      'a sticker that cannot be read is reported and adds nothing',
      () async {
        library.stickerResult = const DataFailed(
          MediaEditorFailure(MediaEditorFailureKind.gallery),
        );
        await open();

        await send(const MediaEditorStickerPicked(stickerItem));

        expect(bloc.state.edit.layers, isEmpty);
        expect(
          bloc.state.failure,
          const MediaEditorFailure(MediaEditorFailureKind.gallery),
        );

        await send(const MediaEditorRotatePressed());

        expect(bloc.state.failure, isNull);
      },
    );

    test('a picked sticker shows at once as a loading layer, then fills in, '
        'and sharing waits for it', () async {
      final Completer<void> gate = Completer<void>();
      library.stickerGate = gate;
      await open();

      bloc.add(const MediaEditorStickerPicked(stickerItem));
      await pumpEventQueue();

      final StickerLayer loading =
          bloc.state.edit.layers.single as StickerLayer;
      expect(loading.isLoading, isTrue);
      expect(bloc.state.selectedLayer, loading.id);
      expect(bloc.state.hasLoadingSticker, isTrue);

      await send(const MediaEditorShareRequested());
      expect(editor.exports, isEmpty);

      gate.complete();
      await pumpEventQueue();

      final StickerLayer loaded = bloc.state.edit.layers.single as StickerLayer;
      expect(loaded.id, loading.id);
      expect(loaded.bytes, samplePixel);
      expect(bloc.state.hasLoadingSticker, isFalse);
    });

    test(
      'a loading sticker that was moved keeps its place when it fills in',
      () async {
        final Completer<void> gate = Completer<void>();
        library.stickerGate = gate;
        await open();
        bloc.add(const MediaEditorStickerPicked(stickerItem));
        await pumpEventQueue();
        final int id = bloc.state.edit.layers.single.id;

        await send(
          MediaEditorLayerMoved(
            layerId: id,
            centerX: 0.2,
            centerY: 0.7,
            scale: 2,
            rotation: 0.5,
          ),
        );
        gate.complete();
        await pumpEventQueue();

        final StickerLayer layer =
            bloc.state.edit.layers.single as StickerLayer;
        expect(layer.isLoading, isFalse);
        expect(
          (layer.centerX, layer.centerY, layer.scale, layer.rotation),
          (0.2, 0.7, 2.0, 0.5),
        );
      },
    );

    test('moving a layer follows far past the edges and keeps its scale in '
        'range', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      final int id = bloc.state.edit.layers.single.id;

      await send(
        MediaEditorLayerMoved(
          layerId: id,
          centerX: 1.4,
          centerY: 0.3,
          scale: 20,
          rotation: 0.7,
        ),
      );

      EditorLayer layer = bloc.state.edit.layers.single;
      expect((layer.centerX, layer.centerY), (1.4, 0.3));
      expect(layer.scale, MediaEditorBloc.maxLayerScale);
      expect(layer.rotation, 0.7);

      await send(
        MediaEditorLayerMoved(
          layerId: id,
          centerX: -3,
          centerY: 5,
          scale: 0.01,
          rotation: -0.2,
        ),
      );

      layer = bloc.state.edit.layers.single;
      expect(layer.centerX, MediaEditorBloc.minDragCenter);
      expect(layer.centerY, MediaEditorBloc.maxDragCenter);
      expect(layer.scale, MediaEditorBloc.minLayerScale);
      expect(layer.rotation, -0.2);
    });

    test('a layer let go outside the canvas comes back to its edge', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      await send(const MediaEditorStickerPicked(stickerItem));
      final EditorLayer other = bloc.state.edit.layers.first;
      final int id = bloc.state.edit.layers.last.id;

      await send(MediaEditorLayerDragStarted(id));
      await send(
        MediaEditorLayerMoved(
          layerId: id,
          centerX: 1.4,
          centerY: -0.3,
          scale: 2,
          rotation: 0.5,
        ),
      );
      await send(const MediaEditorLayerDragEnded(remove: false));

      final EditorLayer layer = bloc.state.edit.layers.last;
      expect((layer.centerX, layer.centerY), (1, 0));
      expect(layer.scale, 2);
      expect(layer.rotation, 0.5);
      expect(bloc.state.edit.layers.first, other);
      expect(bloc.state.isDragging, isFalse);
    });

    test('tapping selects a layer and tapping outside clears it', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      await send(const MediaEditorStickerPicked(stickerItem));
      final int first = bloc.state.edit.layers.first.id;

      await send(MediaEditorLayerSelected(first));
      expect(bloc.state.selectedLayer, first);

      await send(const MediaEditorLayerSelected(null));
      expect(bloc.state.selectedLayer, isNull);
    });

    test('a new sticker starts as a square', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));

      expect(
        (bloc.state.edit.layers.single as StickerLayer).shape,
        StickerShape.square,
      );
    });

    test('changing a sticker shape moves it to the next one, selects it and '
        'keeps where it is', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      await send(const MediaEditorStickerPicked(stickerItem));
      final StickerLayer first = bloc.state.edit.layers.first as StickerLayer;
      final StickerLayer second = bloc.state.edit.layers.last as StickerLayer;

      await send(MediaEditorStickerShapeChanged(first.id));

      final StickerLayer changed = bloc.state.edit.layers.first as StickerLayer;
      expect(changed.shape, StickerShape.roundedSquare);
      expect(changed.placement, first.placement);
      expect(changed.bytes, same(first.bytes));
      expect(bloc.state.selectedLayer, first.id);
      expect(bloc.state.edit.layers.last, second);

      for (int step = 0; step < 4; step++) {
        await send(MediaEditorStickerShapeChanged(first.id));
      }

      expect(
        (bloc.state.edit.layers.first as StickerLayer).shape,
        StickerShape.square,
      );
    });

    test('a shape change on a text layer is ignored', () async {
      await open();
      await addText('Hello');
      final EditorLayer text = bloc.state.edit.layers.single;
      final MediaEditorState before = bloc.state;

      await send(MediaEditorStickerShapeChanged(text.id));

      expect(bloc.state, before);
    });

    test('a layer dropped on the trash is removed', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      await addText('Hello');
      final int sticker = bloc.state.edit.layers.first.id;

      await send(MediaEditorLayerDragStarted(sticker));
      expect(bloc.state.isDragging, isTrue);
      expect(bloc.state.selectedLayer, sticker);

      await send(const MediaEditorLayerDragEnded(remove: true));

      expect(bloc.state.isDragging, isFalse);
      expect(bloc.state.selectedLayer, isNull);
      expect(bloc.state.edit.layers.single, isA<TextLayer>());
    });

    test('a layer dropped elsewhere stays', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      final int sticker = bloc.state.edit.layers.single.id;

      await send(MediaEditorLayerDragStarted(sticker));
      await send(const MediaEditorLayerDragEnded(remove: false));

      expect(bloc.state.isDragging, isFalse);
      expect(bloc.state.edit.layers, hasLength(1));
    });

    test('a dragged layer over the trash sets the flag and leaving clears '
        'it', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      final int sticker = bloc.state.edit.layers.single.id;
      await send(MediaEditorLayerDragStarted(sticker));
      expect(bloc.state.isOverTrash, isFalse);

      await send(const MediaEditorLayerOverTrashChanged(true));
      expect(bloc.state.isOverTrash, isTrue);

      await send(const MediaEditorLayerOverTrashChanged(false));
      expect(bloc.state.isOverTrash, isFalse);
    });

    test('over the trash is ignored while no layer is dragged', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      final MediaEditorState before = bloc.state;

      await send(const MediaEditorLayerOverTrashChanged(true));

      expect(bloc.state, before);
      expect(bloc.state.isOverTrash, isFalse);
    });

    test('ending a drag clears over the trash, kept or removed', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      await send(const MediaEditorStickerPicked(stickerItem));
      final int first = bloc.state.edit.layers.first.id;
      final int second = bloc.state.edit.layers.last.id;

      await send(MediaEditorLayerDragStarted(first));
      await send(const MediaEditorLayerOverTrashChanged(true));
      await send(const MediaEditorLayerDragEnded(remove: false));

      expect(bloc.state.isOverTrash, isFalse);
      expect(bloc.state.edit.layers, hasLength(2));

      await send(MediaEditorLayerDragStarted(second));
      await send(const MediaEditorLayerOverTrashChanged(true));
      await send(const MediaEditorLayerDragEnded(remove: true));

      expect(bloc.state.isOverTrash, isFalse);
      expect(bloc.state.edit.layers.single.id, first);
    });

    test('starting a drag clears over the trash', () async {
      await open();
      await send(const MediaEditorStickerPicked(stickerItem));
      final int sticker = bloc.state.edit.layers.single.id;
      await send(MediaEditorLayerDragStarted(sticker));
      await send(const MediaEditorLayerOverTrashChanged(true));

      await send(MediaEditorLayerDragStarted(sticker));

      expect(bloc.state.isDragging, isTrue);
      expect(bloc.state.isOverTrash, isFalse);
    });
  });

  group('text', () {
    test('new text takes its colour, fill and size when done', () async {
      await open();

      await send(const MediaEditorTextStarted());
      expect(bloc.state.isEditingText, isTrue);
      await send(const MediaEditorTextChanged('Hello'));
      await send(const MediaEditorTextColorSelected(EditorTextColor.amber));
      await send(const MediaEditorTextFillToggled());
      await send(const MediaEditorTextSizeChanged(1.5));
      await send(const MediaEditorTextSubmitted());

      final TextLayer layer = bloc.state.edit.layers.single as TextLayer;
      expect(layer.text, 'Hello');
      expect(layer.color, EditorTextColor.amber);
      expect(layer.filled, isTrue);
      expect(layer.size, 1);
      expect(layer.id, greaterThan(0));
      expect(bloc.state.isEditingText, isFalse);
    });

    test('blank new text adds no layer', () async {
      await open();

      await addText('   ');

      expect(bloc.state.edit.layers, isEmpty);
      expect(bloc.state.isEditingText, isFalse);
    });

    test('editing a text layer changes it in place', () async {
      await open();
      await addText('Hello');
      final int id = bloc.state.edit.layers.single.id;
      await send(
        MediaEditorLayerMoved(
          layerId: id,
          centerX: 0.2,
          centerY: 0.8,
          scale: 2,
          rotation: 0,
        ),
      );

      await send(MediaEditorTextStarted(layerId: id));
      expect(bloc.state.textDraft?.text, 'Hello');
      await send(const MediaEditorTextChanged('Bye'));
      await send(const MediaEditorTextSubmitted());

      final TextLayer layer = bloc.state.edit.layers.single as TextLayer;
      expect(layer.id, id);
      expect(layer.text, 'Bye');
      expect((layer.centerX, layer.centerY, layer.scale), (0.2, 0.8, 2));
    });

    test('clearing a text layer removes it', () async {
      await open();
      await addText('Hello');
      final int id = bloc.state.edit.layers.single.id;

      await send(MediaEditorTextStarted(layerId: id));
      await send(const MediaEditorTextChanged(''));
      await send(const MediaEditorTextSubmitted());

      expect(bloc.state.edit.layers, isEmpty);
    });

    test('each new layer gets its own id', () async {
      await open();
      await addText('One');
      await send(const MediaEditorStickerPicked(stickerItem));
      await addText('Two');

      final Set<int> ids = {
        for (final EditorLayer layer in bloc.state.edit.layers) layer.id,
      };
      expect(ids, hasLength(3));
    });
  });

  group('export', () {
    test(
      'share exports the edit with the overlay and shows progress',
      () async {
        await open();
        await send(const MediaEditorTrimStartChanged(Duration(seconds: 2)));

        await share();

        expect(bloc.state.exportStatus, MediaEditorExportStatus.exporting);
        expect(bloc.state.isBusy, isTrue);
        final ExportEditParams params = editor.exports.single;
        expect(params.input, video);
        expect(params.media, editor.videoMedia);
        expect(params.edit.trimStart, const Duration(seconds: 2));
        expect(params.overlay, [1, 2]);

        editor.progress(0.4);
        await pumpEventQueue();

        expect(bloc.state.progress, 0.4);
      },
    );

    test('a finished export is published and the editor is done', () async {
      await open();
      await share();

      await editor.finish(exported);
      await pumpEventQueue();

      expect(posts, [exported]);
      expect(bloc.state.exportStatus, MediaEditorExportStatus.posted);
      expect(bloc.state.progress, 1);
      expect(editor.discarded, isEmpty);

      await bloc.close();

      expect(editor.discarded, isEmpty);
    });

    test(
      'a refused publish deletes the export and lets the user retry',
      () async {
        postAnswer = false;
        await open();
        await share();

        await editor.finish(exported);
        await pumpEventQueue();

        expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
        expect(bloc.state.failure, isNull);
        expect(editor.discarded, [exported]);
        expect(bloc.state.canEdit, isTrue);
      },
    );

    test('a publish that throws is treated as refused', () async {
      postError = StateError('host');
      await open();
      await share();

      await editor.finish(exported);
      await pumpEventQueue();

      expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
      expect(editor.discarded, [exported]);
    });

    test('a failed export is reported and nothing is published', () async {
      await open();
      await share();

      await editor.fail(
        const MediaEditorFailure(MediaEditorFailureKind.export),
      );
      await pumpEventQueue();

      expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
      expect(bloc.state.progress, 0);
      expect(
        bloc.state.failure,
        const MediaEditorFailure(MediaEditorFailureKind.export),
      );
      expect(posts, isEmpty);
    });

    test('an export that ends without a result is a failure', () async {
      await open();
      await share();

      await editor.exporting!.close();
      await pumpEventQueue();

      expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
      expect(
        bloc.state.failure,
        const MediaEditorFailure(MediaEditorFailureKind.export),
      );
    });

    test('cancelling stops the export quietly', () async {
      await open();
      await share();

      await send(const MediaEditorExportCancelled());

      expect(editor.cancels, 1);
      expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
      expect(bloc.state.failure, isNull);

      await editor.fail(
        const MediaEditorFailure(MediaEditorFailureKind.cancelled),
      );
      await pumpEventQueue();

      expect(bloc.state.failure, isNull);
      expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
    });

    test(
      'an export that finishes after cancel is deleted, not published',
      () async {
        await open();
        await share();
        await send(const MediaEditorExportCancelled());

        await editor.finish(exported);
        await pumpEventQueue();

        expect(posts, isEmpty);
        expect(editor.discarded, [exported]);
        expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
      },
    );

    test('a cancelled failure from the renderer is not an error', () async {
      await open();
      await share();

      await editor.fail(
        const MediaEditorFailure(MediaEditorFailureKind.cancelled),
      );
      await pumpEventQueue();

      expect(bloc.state.exportStatus, MediaEditorExportStatus.idle);
      expect(bloc.state.failure, isNull);
    });

    test('nothing can be edited or shared twice while exporting', () async {
      await open();
      await share();

      await send(const MediaEditorRotatePressed());
      await send(const MediaEditorStickerPicked(stickerItem));
      await send(const MediaEditorTextStarted());
      await share();

      expect(bloc.state.edit.rotateTurns, 0);
      expect(bloc.state.edit.layers, isEmpty);
      expect(bloc.state.isEditingText, isFalse);
      expect(editor.exports, hasLength(1));
    });

    test(
      'closing while the result is published leaves its file to the host',
      () async {
        postGate = Completer<void>();
        await open();
        await share();
        await editor.finish(exported);
        await pumpEventQueue();

        expect(bloc.state.exportStatus, MediaEditorExportStatus.posting);

        await bloc.close();
        postGate!.complete();
        await pumpEventQueue();

        expect(editor.discarded, isEmpty);
        expect(editor.cancels, 0);
      },
    );

    test('sharing again lets go of the earlier export', () async {
      await open();
      await share();
      await send(const MediaEditorExportCancelled());

      await share();

      expect(editor.exports, hasLength(2));
      expect(editor.abandoned, 1);
      expect(bloc.state.exportStatus, MediaEditorExportStatus.exporting);
    });

    test('closing while exporting cancels the export', () async {
      await open();
      await share();

      await bloc.close();

      expect(editor.cancels, 1);
      expect(posts, isEmpty);
    });
  });
}
