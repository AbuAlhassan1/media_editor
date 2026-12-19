import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/domain/entities/media_aspect.dart';
import 'package:media_editor/src/domain/entities/media_filter.dart';
import 'package:media_editor/src/domain/entities/media_editor_input.dart';
import 'package:media_editor/src/presentation/bloc/media_editor/media_editor_bloc.dart';
import 'package:media_editor/src/presentation/config/media_editor_config.dart';
import 'package:media_editor/src/presentation/widgets/crop/crop_overlay_painter.dart';
import 'package:media_editor/src/presentation/widgets/decorate/decorate_view.dart';
import 'package:media_editor/src/presentation/widgets/decorate/editor_filter_tiles.dart';
import 'package:media_editor/src/presentation/widgets/editor_media.dart';
import 'package:media_editor/src/presentation/widgets/editor_media_shade.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/crop_area.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/editor_aspect_chips.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/trim_bar.dart';

import '../helpers/editor_harness.dart';
import '../helpers/editor_texts.dart';

void main() {
  const MediaEditorInput video = MediaEditorInput(
    path: '/media/clip.mp4',
    isVideo: true,
  );
  const Size screen = Size(393, 852);

  late EditorHarness harness;

  Future<void> open(
    WidgetTester tester, {
    List<MediaAspect> aspects = const [MediaAspect.free],
    bool fullScreenCrop = true,
    bool rotate = false,
    bool filtersOnDecorate = true,
    bool filterPreviews = false,
    bool shareOnTop = false,
    bool filtersAsTool = false,
    bool dottedCropFrame = false,
    bool toolLabels = true,
  }) async {
    final EditorHarness probe = EditorHarness();
    harness = EditorHarness(
      config: MediaEditorConfig(
        theme: testTheme(),
        strings: testStrings(EditorTexts.english),
        components: probe.components,
        aspects: aspects,
        fullScreenCrop: fullScreenCrop,
        rotate: rotate,
        filtersOnDecorate: filtersOnDecorate,
        filterPreviews: filterPreviews,
        shareOnTop: shareOnTop,
        filtersAsTool: filtersAsTool,
        dottedCropFrame: dottedCropFrame,
        toolLabels: toolLabels,
      ),
    );
    await harness.open(tester, video);
  }

  MediaEditorBloc editorOf(WidgetTester tester) =>
      BlocProvider.of<MediaEditorBloc>(
        tester.element(find.byType(EditorAspectChips)),
      );

  testWidgets('the whole media fills the screen with the crop frame, the '
      'title, the trim bar and Next over it, and no other control', (
    tester,
  ) async {
    await open(tester);

    expect(tester.getRect(find.byType(CropArea)), Offset.zero & screen);
    final Rect media = tester.getRect(find.byType(EditorMedia));
    expect(media.width, closeTo(screen.width, 0.5));
    expect(media.height, closeTo(screen.width * 1920 / 1080, 0.5));
    expect(media.center.dy, closeTo(screen.height / 2, 0.5));
    expect(find.byType(EditorMediaShade), findsOneWidget);
    expect(find.text('Trim and crop'), findsOneWidget);
    for (final String label in [
      'Free',
      '9:16',
      '1:1',
      '4:5',
      'Rotate',
      'Original',
      'B&W',
    ]) {
      expect(find.text(label), findsNothing);
    }
    expect(find.byType(EditorAspectChips), findsNothing);
    expect(find.byType(TrimBar), findsOneWidget);
    expect(
      tester.getCenter(find.text('Next')).dx,
      greaterThan(screen.width / 2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the filters are on the decorate step, above Share, and color '
      'the media there', (tester) async {
    await open(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.byType(DecorateView), findsOneWidget);
    for (final String label in ['Original', 'B&W', 'Warm', 'Cool', 'Vivid']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(
      tester.getRect(find.text('Warm')).bottom,
      lessThan(tester.getRect(find.text('Share now')).top),
    );

    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();

    expect(find.byType(ColorFiltered), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with previews, the filters are portrait tiles above Share, '
      'each showing the media with its filter, and a tap picks one', (
    tester,
  ) async {
    await open(tester, filterPreviews: true);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.byType(EditorFilterTiles), findsOneWidget);
    for (final String label in ['Original', 'B&W', 'Warm', 'Cool', 'Vivid']) {
      expect(find.text(label), findsOneWidget);
    }
    final Finder tiles = find.descendant(
      of: find.byType(EditorFilterTiles),
      matching: find.byType(ColorFiltered),
    );
    expect(tiles, findsNWidgets(MediaFilter.values.length - 1));
    final Rect tile = tester.getRect(tiles.first);
    expect(tile.height, greaterThan(tile.width));
    expect(
      tester.getRect(find.text('Warm')).bottom,
      lessThan(tester.getRect(find.text('Share now')).top),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Original')),
      matchesSemantics(
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        label: 'Original',
      ),
    );

    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();

    expect(
      find.byType(ColorFiltered),
      findsNWidgets(MediaFilter.values.length),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('with Share on top, it sits across from close, above the '
      'tools, and still shares', (tester) async {
    await open(tester, filterPreviews: true, shareOnTop: true);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    final Rect share = tester.getRect(find.text('Share now'));
    final Rect close = tester.getRect(find.bySemanticsLabel('Close'));
    expect(share.center.dy, closeTo(close.center.dy, 1));
    expect(share.center.dx, greaterThan(screen.width / 2));
    expect(share.bottom, lessThan(tester.getRect(find.text('Text')).top));
    expect(
      tester.getRect(find.text('Warm')).top,
      greaterThan(screen.height / 2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('with the filters as a tool, they show under a Filters tool '
      'below Text, only once it is tapped, and hide on a second tap', (
    tester,
  ) async {
    await open(
      tester,
      filterPreviews: true,
      shareOnTop: true,
      filtersAsTool: true,
    );

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.byType(EditorFilterTiles), findsNothing);
    final Rect text = tester.getRect(find.text('Text'));
    final Rect filters = tester.getRect(find.text('Filters'));
    expect(filters.top, greaterThan(text.bottom));
    expect(filters.top, lessThan(tester.getRect(find.text('Stickers')).top));

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorFilterTiles), findsOneWidget);

    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorFilterTiles), findsOneWidget);

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorFilterTiles), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without tool labels, the tools are icon buttons named only '
      'for screen readers, and Filters still opens the filters', (
    tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await open(
      tester,
      filterPreviews: true,
      shareOnTop: true,
      filtersAsTool: true,
      toolLabels: false,
    );

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    for (final String label in ['Text', 'Filters', 'Stickers']) {
      expect(find.text(label), findsNothing);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }

    await tester.tap(find.bySemanticsLabel('Filters'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorFilterTiles), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('the crop frame is dotted when asked', (tester) async {
    await open(tester, dottedCropFrame: true);

    final CustomPaint paint = tester.widget<CustomPaint>(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is CropOverlayPainter,
      ),
    );
    expect((paint.painter! as CropOverlayPainter).dotted, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with Rotate and one aspect, only Rotate sits beside Next', (
    tester,
  ) async {
    await open(tester, rotate: true);

    expect(find.text('Rotate'), findsOneWidget);
    expect(find.text('Free'), findsNothing);
    expect(
      tester.getCenter(find.text('Rotate')).dy,
      closeTo(tester.getCenter(find.text('Next')).dy, 1),
    );
  });

  testWidgets('Next still goes on to decorate', (tester) async {
    await open(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.byType(DecorateView), findsOneWidget);
  });

  testWidgets('the editor opens with the first aspect it is given, and only '
      'those aspects are offered', (tester) async {
    await open(
      tester,
      aspects: const [MediaAspect.square, MediaAspect.free],
      fullScreenCrop: false,
      rotate: true,
      filtersOnDecorate: false,
    );

    expect(editorOf(tester).state.edit.aspect, MediaAspect.square);
    expect(find.text('1:1'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('9:16'), findsNothing);
    expect(find.text('4:5'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('by default the media sits between the title and the controls', (
    tester,
  ) async {
    harness = EditorHarness();
    await harness.open(tester, video);

    final Rect media = tester.getRect(find.byType(EditorMedia));
    expect(
      media.top,
      greaterThan(tester.getRect(find.text('Trim and crop')).bottom),
    );
    expect(media.bottom, lessThan(tester.getRect(find.text('Free')).top));
    expect(find.byType(EditorMediaShade), findsNothing);
  });
}
