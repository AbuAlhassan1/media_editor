import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:media_editor/src/domain/entities/editor_layer.dart';
import 'package:media_editor/src/domain/entities/media_editor_input.dart';
import 'package:media_editor/src/domain/entities/media_filter.dart';
import 'package:media_editor/src/domain/entities/sticker_shape.dart';
import 'package:media_editor/src/presentation/bloc/media_editor/media_editor_bloc.dart';
import 'package:media_editor/src/presentation/widgets/decorate/decorate_view.dart';
import 'package:media_editor/src/presentation/widgets/decorate/editor_tool.dart';
import 'package:media_editor/src/presentation/widgets/decorate/editor_tools.dart';
import 'package:media_editor/src/presentation/widgets/decorate/layer_canvas.dart';
import 'package:media_editor/src/presentation/widgets/decorate/sticker_layer_view.dart';
import 'package:media_editor/src/presentation/widgets/decorate/sticker_sheet.dart';
import 'package:media_editor/src/presentation/widgets/decorate/text_editor_overlay.dart';
import 'package:media_editor/src/presentation/widgets/decorate/text_layer_view.dart';
import 'package:media_editor/src/presentation/widgets/decorate/trash_target.dart';
import 'package:media_editor/src/presentation/widgets/editor_close_button.dart';
import 'package:media_editor/src/presentation/widgets/editor_cropped_media.dart';
import 'package:media_editor/src/presentation/widgets/editor_export_overlay.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/editor_aspect_chips.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/trim_bar.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/trim_crop_view.dart';
import 'package:media_editor/src/services/media_library.dart';

import '../helpers/editor_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/test_components.dart';

void main() {
  const MediaEditorInput video = MediaEditorInput(
    path: '/media/clip.mp4',
    isVideo: true,
  );
  const MediaEditorInput photo = MediaEditorInput(
    path: '/media/missing-photo.jpg',
    isVideo: false,
  );

  late EditorHarness harness;

  Future<void> open(
    WidgetTester tester, {
    MediaEditorInput input = video,
    Object? sizeError,
    FakeMediaLibrary? media,
  }) async {
    harness = EditorHarness(library: media, sizeError: sizeError);
    await harness.open(tester, input);
  }

  Future<void> useArabic(WidgetTester tester) => harness.useArabic(tester);

  Future<void> goToDecorate(WidgetTester tester) async {
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }

  testWidgets('a filter colors the preview on both steps and the exported '
      'video, and Original takes it off', (tester) async {
    await open(tester);
    for (final String label in ['Original', 'B&W', 'Warm', 'Cool', 'Vivid']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byType(ColorFiltered), findsNothing);

    await tester.tap(find.text('B&W'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<ColorFiltered>(find.byType(ColorFiltered)).colorFilter,
      ColorFilter.matrix(MediaFilter.mono.matrix!),
    );

    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    expect(find.byType(ColorFiltered), findsNothing);

    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();
    await goToDecorate(tester);
    expect(find.byType(ColorFiltered), findsOneWidget);

    await tester.tap(find.text('Share now'));
    await tester.pump();
    await tester.pump();

    expect(harness.videos.jobs.single.colorMatrix, MediaFilter.warm.matrix);
    await harness.videos.finish();
    await tester.pumpAndSettle();
  });

  testWidgets('a video opens on trim and crop with the close button at '
      'the left, the aspects, the trim bar and Next', (tester) async {
    await open(tester);

    expect(find.byType(TrimCropView), findsOneWidget);
    expect(find.text('Trim and crop'), findsOneWidget);
    expect(find.byType(EditorAspectChips), findsOneWidget);
    for (final String label in ['Free', '9:16', '1:1', '4:5', 'Rotate']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byType(TrimBar), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(
      harness.playback.calls,
      containsAllInOrder(['loop 0-20', 'open ${video.path}']),
    );
    expect(harness.videos.frameCalls, hasLength(1));
    expect(
      tester.getCenter(find.byType(EditorCloseButton)).dx,
      lessThan(393 / 2),
    );
    expect(tester.getCenter(find.text('Next')).dx, greaterThan(393 / 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('in Arabic the close button is at the right and Next at the '
      'left, but the trim bar still runs left to right', (tester) async {
    await open(tester);
    await useArabic(tester);

    expect(
      tester.getCenter(find.byType(EditorCloseButton)).dx,
      greaterThan(393 / 2),
    );
    final Rect start = tester.getRect(find.bySemanticsLabel('بداية المقطع'));
    final Rect end = tester.getRect(find.bySemanticsLabel('نهاية المقطع'));
    expect(start.left, lessThan(end.left));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a photo has no trim bar', (tester) async {
    await open(tester, input: photo);

    expect(find.byType(TrimCropView), findsOneWidget);
    expect(find.byType(TrimBar), findsNothing);
    expect(harness.playback.calls, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Next opens the decorate step with the tools at the right and '
      'the crop tool goes back', (tester) async {
    await open(tester);

    await goToDecorate(tester);

    expect(find.byType(DecorateView), findsOneWidget);
    expect(find.text('Share now'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Stickers'), findsOneWidget);
    expect(
      tester.getRect(find.byType(EditorTools)).right,
      greaterThan(393 - 24),
    );

    await tester.tap(find.text('Trim and crop'));
    await tester.pumpAndSettle();

    expect(find.byType(TrimCropView), findsOneWidget);
  });

  testWidgets('in Arabic the decorate tools sit at the left', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await useArabic(tester);

    expect(tester.getRect(find.byType(EditorTools)).left, lessThan(24));
    expect(
      tester.getCenter(find.byType(EditorCloseButton)).dx,
      greaterThan(393 / 2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('typed text becomes a layer on the canvas', (tester) async {
    await open(tester);
    await goToDecorate(tester);

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();

    expect(find.byType(TextEditorOverlay), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byType(TextEditorOverlay), findsNothing);
    expect(
      find.descendant(
        of: find.byType(TextLayerView),
        matching: find.text('Hello'),
      ),
      findsOneWidget,
    );
  });

  Future<void> addText(WidgetTester tester, String text) async {
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  }

  Future<void> dragLayerTo(
    WidgetTester tester,
    Finder layer,
    Offset Function() target,
  ) async {
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(layer),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveTo(target());
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('a text being edited is not drawn on the canvas', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addText(tester, 'Hello');

    await tester.tap(find.byType(TextLayerView));
    await tester.pumpAndSettle();

    expect(find.byType(TextEditorOverlay), findsOneWidget);
    expect(find.byType(TextLayerView), findsNothing);
  });

  testWidgets('a layer dropped on the trash is deleted', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addText(tester, 'Hello');

    await dragLayerTo(
      tester,
      find.byType(TextLayerView),
      () => tester.getCenter(find.byType(TrashTarget)),
    );

    expect(find.byType(TextLayerView), findsNothing);
    expect(find.byType(TrashTarget), findsNothing);
  });

  testWidgets('a layer dropped low but away from the trash stays', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);
    await addText(tester, 'Hello');

    await dragLayerTo(
      tester,
      find.byType(TextLayerView),
      () => Offset(24, tester.getCenter(find.byType(TrashTarget)).dy),
    );

    expect(find.byType(TextLayerView), findsOneWidget);
  });

  testWidgets('a photo picked from the sticker sheet becomes a sticker', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);

    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();

    expect(find.byType(StickerSheet), findsOneWidget);
    expect(find.text('Choose a sticker'), findsOneWidget);

    await tester.tap(find.byType(TestGalleryCell).first);
    await tester.pumpAndSettle();

    expect(find.byType(StickerSheet), findsNothing);
    expect(find.byType(StickerLayerView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a gallery with no photos shows the empty sticker sheet', (
    tester,
  ) async {
    await open(tester, media: FakeMediaLibrary(items: []));
    await goToDecorate(tester);

    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();

    expect(find.text('No photos to use as stickers'), findsOneWidget);
    expect(find.byType(TestLimitedBar), findsNothing);
    expect(find.text('Manage'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('limited access shows the bar and manage on the empty sheet', (
    tester,
  ) async {
    final FakeMediaLibrary media = FakeMediaLibrary(items: [])
      ..requested = MediaLibraryAccess.limited
      ..current = MediaLibraryAccess.limited;
    await open(tester, media: media);
    await goToDecorate(tester);

    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();

    expect(find.byType(TestLimitedBar), findsOneWidget);
    expect(find.text('No photos to use as stickers'), findsOneWidget);
    expect(find.text('Manage'), findsNWidgets(2));

    media.items = sampleLibrary(3);
    await tester.tap(find.text('Manage').last);
    await tester.pumpAndSettle();

    expect(media.manages, 1);
    expect(find.text('No photos to use as stickers'), findsNothing);
    expect(find.byType(TestGalleryCell), findsNWidgets(3));
  });

  MediaEditorBloc editorOf(WidgetTester tester) =>
      tester.element(find.byType(DecorateView)).read<MediaEditorBloc>();

  EditorLayer onlyLayer(WidgetTester tester) =>
      editorOf(tester).state.edit.layers.single;

  Future<void> addSticker(WidgetTester tester) async {
    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TestGalleryCell).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final Finder sticker = find.byType(StickerLayerView);
    final StickerLayer layer = tester.widget<StickerLayerView>(sticker).layer;
    await tester.runAsync(
      () => precacheImage(MemoryImage(layer.bytes!), tester.element(sticker)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a dragged layer moves exactly as far as the finger', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);
    await addText(tester, 'Hello');
    final Offset start = tester.getCenter(find.byType(TextLayerView));

    final TestGesture gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(100, 40));
    await tester.pump();

    expect(
      tester.getCenter(find.byType(TextLayerView)),
      offsetMoreOrLessEquals(start + const Offset(100, 40)),
    );

    await gesture.up();
    await tester.pumpAndSettle();

    expect(
      tester.getCenter(find.byType(TextLayerView)),
      offsetMoreOrLessEquals(start + const Offset(100, 40)),
    );
  });

  testWidgets('a second finger anywhere pinches the grabbed sticker', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    final Offset center = tester.getCenter(find.byType(StickerLayerView));
    final double scale = onlyLayer(tester).scale;

    final TestGesture first = await tester.startGesture(center, pointer: 1);
    final TestGesture second = await tester.createGesture(pointer: 2);
    await second.down(center + const Offset(0, 150));
    await tester.pump();
    await second.moveTo(center + const Offset(0, 300));
    await tester.pump();

    expect(onlyLayer(tester).scale, moreOrLessEquals(scale * 2));
    expect(
      tester.getCenter(find.byType(StickerLayerView)),
      offsetMoreOrLessEquals(center),
    );

    await second.up();
    await first.up();
    await tester.pumpAndSettle();

    expect(onlyLayer(tester).scale, moreOrLessEquals(scale * 2));
    expect(editorOf(tester).state.isDragging, isFalse);
  });

  Uint8List wideSticker() {
    final img.Image image = img.Image(width: 280, height: 140);
    img.fill(image, color: img.ColorRgb8(0, 0, 255));
    return img.encodePng(image);
  }

  StickerShape shapeOf(WidgetTester tester) =>
      (onlyLayer(tester) as StickerLayer).shape;

  Future<void> tapSticker(WidgetTester tester) async {
    await tester.tap(find.byType(StickerLayerView));
    await tester.pumpAndSettle();
  }

  testWidgets('each tap on a sticker gives it the next shape, sized to match, '
      'and the fifth brings back the square', (tester) async {
    await open(tester, media: FakeMediaLibrary()..sticker = wideSticker());
    await goToDecorate(tester);
    await addSticker(tester);
    final Finder sticker = find.byType(StickerLayerView);
    final Offset center = tester.getCenter(sticker);

    Finder clipOf<T extends Widget>() =>
        find.descendant(of: sticker, matching: find.byType(T));

    expect(shapeOf(tester), StickerShape.square);
    expect(tester.getSize(sticker), const Size(140, 140));
    expect(clipOf<ClipRRect>(), findsNothing);
    expect(clipOf<ClipOval>(), findsNothing);

    await tapSticker(tester);
    expect(shapeOf(tester), StickerShape.roundedSquare);
    expect(tester.getSize(sticker), const Size(140, 140));
    expect(clipOf<ClipRRect>(), findsOneWidget);

    await tapSticker(tester);
    expect(shapeOf(tester), StickerShape.original);
    expect(tester.getSize(sticker), const Size(140, 70));
    expect(clipOf<ClipRRect>(), findsNothing);

    await tapSticker(tester);
    expect(shapeOf(tester), StickerShape.roundedOriginal);
    expect(tester.getSize(sticker), const Size(140, 70));
    expect(clipOf<ClipRRect>(), findsOneWidget);

    await tapSticker(tester);
    expect(shapeOf(tester), StickerShape.circle);
    expect(tester.getSize(sticker), const Size(140, 140));
    expect(clipOf<ClipOval>(), findsOneWidget);

    await tapSticker(tester);
    expect(shapeOf(tester), StickerShape.square);
    expect(tester.getSize(sticker), const Size(140, 140));
    expect(tester.getCenter(sticker), offsetMoreOrLessEquals(center));
    expect(editorOf(tester).state.selectedLayer, onlyLayer(tester).id);
  });

  testWidgets('a picked sticker shows a loading placeholder until its photo '
      'arrives, and Share waits for it', (tester) async {
    final Completer<void> gate = Completer<void>();
    await open(tester, media: FakeMediaLibrary()..stickerGate = gate);
    await goToDecorate(tester);
    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TestGalleryCell).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final Finder sticker = find.byType(StickerLayerView);
    expect(sticker, findsOneWidget);
    expect(tester.getSize(sticker), const Size(140, 140));
    expect(
      find.descendant(of: sticker, matching: find.byType(TestSkeleton)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sticker, matching: find.byType(Image)),
      findsNothing,
    );
    expect(editorOf(tester).state.hasLoadingSticker, isTrue);

    gate.complete();
    await tester.pump();
    final StickerLayer layer = tester.widget<StickerLayerView>(sticker).layer;
    await tester.runAsync(
      () => precacheImage(MemoryImage(layer.bytes!), tester.element(sticker)),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: sticker, matching: find.byType(TestSkeleton)),
      findsNothing,
    );
    expect(
      find.descendant(of: sticker, matching: find.byType(Image)),
      findsOneWidget,
    );
    expect(editorOf(tester).state.hasLoadingSticker, isFalse);
  });

  testWidgets('dragging a sticker moves it and keeps its shape', (
    tester,
  ) async {
    await open(tester, media: FakeMediaLibrary()..sticker = wideSticker());
    await goToDecorate(tester);
    await addSticker(tester);
    final Offset start = tester.getCenter(find.byType(StickerLayerView));

    await tester.dragFrom(start, const Offset(60, 30));
    await tester.pumpAndSettle();

    expect(shapeOf(tester), StickerShape.square);
    expect(
      tester.getCenter(find.byType(StickerLayerView)),
      offsetMoreOrLessEquals(start + const Offset(60, 30)),
    );
    expect(tester.getSize(find.byType(StickerLayerView)), const Size(140, 140));
  });

  testWidgets('tapping a text layer still opens it for editing', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);
    await addText(tester, 'Hello');

    await tester.tap(find.byType(TextLayerView));
    await tester.pumpAndSettle();

    expect(find.byType(TextEditorOverlay), findsOneWidget);
    expect(editorOf(tester).state.textDraft?.text, 'Hello');
  });

  testWidgets('tapping a sticker selects it and empty space deselects', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);

    await tester.tap(find.byType(StickerLayerView));
    await tester.pump();

    expect(editorOf(tester).state.selectedLayer, onlyLayer(tester).id);

    await tester.tapAt(
      tester.getTopLeft(find.byType(LayerCanvas)) + const Offset(8, 8),
    );
    await tester.pump();

    expect(editorOf(tester).state.selectedLayer, isNull);
  });

  testWidgets('a sticker in the black space above a square crop stays where '
      'it was let go', (tester) async {
    await open(tester);
    await tester.tap(find.text('1:1'));
    await tester.pumpAndSettle();
    await goToDecorate(tester);
    await addSticker(tester);
    final Rect canvas = tester.getRect(find.byType(LayerCanvas));
    final Rect media = tester.getRect(find.byType(EditorCroppedMedia));
    final Offset start = tester.getCenter(find.byType(StickerLayerView));
    final Offset target = Offset(media.center.dx, (canvas.top + media.top) / 2);

    expect(media.width, moreOrLessEquals(media.height));
    expect(media.top - canvas.top, greaterThan(40));

    final TestGesture gesture = await tester.startGesture(start);
    await gesture.moveTo(target);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final Rect sticker = tester.getRect(find.byType(StickerLayerView));
    expect(sticker.center, offsetMoreOrLessEquals(target));
    expect(sticker.bottom, lessThan(media.top + sticker.height / 2));
    expect(canvas.contains(sticker.center), isTrue);
    expect(onlyLayer(tester).centerY, greaterThan(0));
    expect(
      onlyLayer(tester).centerY,
      lessThan((media.top - canvas.top) / canvas.height),
    );
  });

  testWidgets('a sticker dragged below the canvas follows the finger and '
      'comes back to its edge on release', (tester) async {
    await open(tester);
    await tester.tap(find.text('1:1'));
    await tester.pumpAndSettle();
    await goToDecorate(tester);
    await addSticker(tester);
    final Rect canvas = tester.getRect(find.byType(LayerCanvas));
    final Offset start = tester.getCenter(find.byType(StickerLayerView));
    final Offset target = Offset(canvas.left + 40, canvas.bottom + 60);

    final TestGesture gesture = await tester.startGesture(start);
    await gesture.moveTo(target);
    await tester.pump();

    expect(
      tester.getCenter(find.byType(StickerLayerView)),
      offsetMoreOrLessEquals(target),
    );
    expect(find.byType(TrashTarget), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(StickerLayerView), findsOneWidget);
    expect(
      tester.getCenter(find.byType(StickerLayerView)),
      offsetMoreOrLessEquals(Offset(target.dx, canvas.bottom)),
    );
    expect(onlyLayer(tester).centerY, 1);
  });

  List<Object?> recordHaptics(WidgetTester tester) {
    final List<Object?> haptics = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return haptics;
  }

  Color? trashFill(WidgetTester tester) {
    final DecoratedBox fill = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(TrashTarget),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    return (fill.decoration as ShapeDecoration).color;
  }

  final Color danger = testTheme().danger;
  final Color trashShade = testTheme().shade.withValues(
    alpha: EditorTool.fillOpacity,
  );
  const String mediumImpact = 'HapticFeedbackType.mediumImpact';

  Future<TestGesture> liftLayer(WidgetTester tester, Finder layer) async {
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(layer),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pumpAndSettle();
    return gesture;
  }

  Offset trashCenter(WidgetTester tester) =>
      tester.getCenter(find.byType(TrashTarget));

  Offset besideTrash(WidgetTester tester) => Offset(24, trashCenter(tester).dy);

  testWidgets('a layer held over the trash turns it red with one haptic', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    final List<Object?> haptics = recordHaptics(tester);

    final TestGesture gesture = await liftLayer(
      tester,
      find.byType(StickerLayerView),
    );

    expect(trashFill(tester), trashShade);
    expect(haptics, isEmpty);

    await gesture.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    expect(editorOf(tester).state.isOverTrash, isTrue);
    expect(trashFill(tester), danger);
    expect(haptics, [mediumImpact]);

    await gesture.moveBy(const Offset(4, 0));
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);
    expect(haptics, [mediumImpact]);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('moving off the trash brings back its fill without a haptic, '
      'and moving back on gives a second haptic', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addText(tester, 'Hello');
    final List<Object?> haptics = recordHaptics(tester);
    final TestGesture gesture = await liftLayer(
      tester,
      find.byType(TextLayerView),
    );
    await gesture.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    await gesture.moveTo(besideTrash(tester));
    await tester.pumpAndSettle();

    expect(editorOf(tester).state.isOverTrash, isFalse);
    expect(trashFill(tester), trashShade);
    expect(haptics, [mediumImpact]);

    await gesture.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);
    expect(haptics, [mediumImpact, mediumImpact]);

    await gesture.moveTo(besideTrash(tester));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(TextLayerView), findsOneWidget);
    expect(editorOf(tester).state.isOverTrash, isFalse);
  });

  testWidgets('a layer let go over the red trash is deleted', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    final List<Object?> haptics = recordHaptics(tester);
    final TestGesture gesture = await liftLayer(
      tester,
      find.byType(StickerLayerView),
    );
    await gesture.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(StickerLayerView), findsNothing);
    expect(find.byType(TrashTarget), findsNothing);
    expect(editorOf(tester).state.edit.layers, isEmpty);
    expect(editorOf(tester).state.isOverTrash, isFalse);
    expect(haptics, [mediumImpact]);
  });

  testWidgets('in Arabic the trash also turns red with one haptic', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    await useArabic(tester);
    final List<Object?> haptics = recordHaptics(tester);
    final TestGesture gesture = await liftLayer(
      tester,
      find.byType(StickerLayerView),
    );

    await gesture.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);
    expect(haptics, [mediumImpact]);

    await gesture.moveTo(besideTrash(tester));
    await tester.pumpAndSettle();

    expect(trashFill(tester), trashShade);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(StickerLayerView), findsOneWidget);
  });

  testWidgets('a second finger moving away does not make the red trash '
      'flicker or tap again', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    final List<Object?> haptics = recordHaptics(tester);
    final TestGesture anchor = await liftLayer(
      tester,
      find.byType(StickerLayerView),
    );
    final Offset away = tester.getCenter(find.byType(LayerCanvas));
    final TestGesture second = await tester.createGesture(pointer: 2);
    await second.down(away);
    await tester.pump();

    await anchor.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);

    for (int step = 1; step <= 6; step++) {
      await second.moveTo(away + Offset(step * 4, 0));
      await tester.pump();
      expect(editorOf(tester).state.isOverTrash, isTrue);
    }
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);
    expect(haptics, [mediumImpact]);

    await second.up();
    await anchor.up();
    await tester.pumpAndSettle();
  });

  testWidgets('lifting the finger that holds the layer over the trash turns '
      'the red off, and the other finger lets go of the layer', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    final List<Object?> haptics = recordHaptics(tester);
    final TestGesture anchor = await liftLayer(
      tester,
      find.byType(StickerLayerView),
    );
    final Offset away = tester.getCenter(find.byType(LayerCanvas));
    final TestGesture second = await tester.createGesture(pointer: 2);
    await second.down(away);
    await tester.pump();
    await anchor.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);

    await anchor.up();
    await tester.pumpAndSettle();

    expect(editorOf(tester).state.isDragging, isTrue);
    expect(editorOf(tester).state.isOverTrash, isFalse);
    expect(trashFill(tester), trashShade);

    await second.up();
    await tester.pumpAndSettle();

    expect(find.byType(StickerLayerView), findsOneWidget);
    expect(editorOf(tester).state.isDragging, isFalse);
    expect(haptics, [mediumImpact]);
  });

  testWidgets('a cancelled drag over the trash turns the red off and keeps '
      'the layer', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    final List<Object?> haptics = recordHaptics(tester);
    final TestGesture gesture = await liftLayer(
      tester,
      find.byType(StickerLayerView),
    );
    await gesture.moveTo(trashCenter(tester));
    await tester.pumpAndSettle();

    expect(trashFill(tester), danger);

    await gesture.cancel();
    await tester.pumpAndSettle();

    expect(editorOf(tester).state.isDragging, isFalse);
    expect(editorOf(tester).state.isOverTrash, isFalse);
    expect(find.byType(TrashTarget), findsNothing);
    expect(find.byType(StickerLayerView), findsOneWidget);
    expect(haptics, [mediumImpact]);
  });

  testWidgets('a drag whose first move lands on the trash turns it red with '
      'one haptic', (tester) async {
    await open(tester);
    await goToDecorate(tester);
    await addSticker(tester);
    final List<Object?> haptics = recordHaptics(tester);
    final TestGesture first = await liftLayer(
      tester,
      find.byType(StickerLayerView),
    );
    final Offset trash = trashCenter(tester);
    await first.up();
    await tester.pumpAndSettle();

    expect(find.byType(TrashTarget), findsNothing);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(StickerLayerView)),
    );
    await gesture.moveTo(trash);
    await tester.pumpAndSettle();

    expect(trashCenter(tester), trash);
    expect(editorOf(tester).state.isOverTrash, isTrue);
    expect(trashFill(tester), danger);
    expect(haptics, [mediumImpact]);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(StickerLayerView), findsNothing);
  });

  testWidgets('back from decorate returns to trim and crop', (tester) async {
    await open(tester);
    await goToDecorate(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(TrimCropView), findsOneWidget);
    expect(harness.results, isEmpty);
  });

  testWidgets('the close button leaves without publishing', (tester) async {
    await open(tester);

    await tester.tap(find.byType(EditorCloseButton));
    await tester.pumpAndSettle();

    expect(find.text('start'), findsOneWidget);
    expect(harness.results, [false]);
    expect(harness.playback.calls.last, 'close');
  });

  testWidgets('sharing exports with progress, publishes and closes as posted', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);

    await tester.tap(find.text('Share now'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(EditorExportOverlay), findsOneWidget);
    expect(harness.videos.jobs, hasLength(1));
    expect(harness.playback.calls, contains('pause'));

    harness.videos.progress!.add(0.5);
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('50'), findsOneWidget);

    await harness.videos.finish();
    await tester.pumpAndSettle();

    expect(harness.published, hasLength(1));
    expect(harness.published.single.path, harness.videos.jobs.single.output);
    expect(harness.results, [true]);
  });

  testWidgets('a failed export shows the error and keeps the editor', (
    tester,
  ) async {
    await open(tester);
    await goToDecorate(tester);

    await tester.tap(find.text('Share now'));
    await tester.pump();
    await tester.pump();
    await tester.runAsync(() async {
      await harness.videos.fail(PlatformException(code: 'encoder'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(harness.components.errors, [
      "We couldn't prepare your file. Try again.",
    ]);
    expect(find.byType(DecorateView), findsOneWidget);
    expect(harness.published, isEmpty);
    expect(harness.results, isEmpty);
  });

  testWidgets('media that cannot be read shows the error with retry', (
    tester,
  ) async {
    await open(
      tester,
      input: photo,
      sizeError: PlatformException(code: 'gone'),
    );

    expect(find.byType(TestFailureView), findsOneWidget);
    expect(find.byType(TrimCropView), findsNothing);

    harness.photos.sizeError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(TrimCropView), findsOneWidget);
  });
}
