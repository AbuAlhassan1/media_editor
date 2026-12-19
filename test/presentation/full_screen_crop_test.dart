import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/domain/entities/media_aspect.dart';
import 'package:media_editor/src/domain/entities/media_editor_input.dart';
import 'package:media_editor/src/presentation/bloc/media_editor/media_editor_bloc.dart';
import 'package:media_editor/src/presentation/config/media_editor_config.dart';
import 'package:media_editor/src/presentation/widgets/decorate/decorate_view.dart';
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
  }) async {
    final EditorHarness probe = EditorHarness();
    harness = EditorHarness(
      config: MediaEditorConfig(
        theme: testTheme(),
        strings: testStrings(EditorTexts.english),
        components: probe.components,
        aspects: aspects,
        fullScreenCrop: fullScreenCrop,
      ),
    );
    await harness.open(tester, video);
  }

  MediaEditorBloc editorOf(WidgetTester tester) =>
      BlocProvider.of<MediaEditorBloc>(
        tester.element(find.byType(EditorAspectChips)),
      );

  testWidgets('the media fills the screen with the crop frame, the title, '
      'Rotate and Next over it, and no aspect choice', (tester) async {
    await open(tester);

    expect(tester.getRect(find.byType(CropArea)), Offset.zero & screen);
    final Rect media = tester.getRect(find.byType(EditorMedia));
    expect(media.width, closeTo(screen.width, 0.5));
    expect(media.center.dy, closeTo(screen.height / 2, 0.5));
    expect(find.byType(EditorMediaShade), findsOneWidget);
    expect(find.text('Trim and crop'), findsOneWidget);
    for (final String label in ['Free', '9:16', '1:1', '4:5']) {
      expect(find.text(label), findsNothing);
    }
    expect(find.text('Rotate'), findsOneWidget);
    expect(find.byType(TrimBar), findsOneWidget);
    final Rect next = tester.getRect(find.text('Next'));
    expect(next.center.dx, greaterThan(screen.width / 2));
    expect(
      tester.getCenter(find.text('Rotate')).dy,
      closeTo(next.center.dy, 1),
    );
    expect(tester.takeException(), isNull);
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
