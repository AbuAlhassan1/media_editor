import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/media_editor.dart';
import 'package:media_editor/src/presentation/defaults/material_editor_gallery_cell.dart';
import 'package:media_editor/src/presentation/widgets/decorate/decorate_view.dart';
import 'package:media_editor/src/presentation/widgets/decorate/editor_tools.dart';
import 'package:media_editor/src/presentation/widgets/decorate/sticker_layer_view.dart';
import 'package:media_editor/src/presentation/widgets/decorate/text_editor_overlay.dart';
import 'package:media_editor/src/presentation/widgets/editor_close_button.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/trim_bar.dart';
import 'package:media_editor/src/presentation/widgets/trim_crop/trim_crop_view.dart';

import '../../helpers/editor_harness.dart';

void main() {
  const MediaEditorInput video = MediaEditorInput(
    path: '/media/clip.mp4',
    isVideo: true,
  );
  const MediaEditorInput photo = MediaEditorInput(
    path: '/media/photo.jpg',
    isVideo: false,
  );

  late EditorHarness harness;

  Future<void> open(
    WidgetTester tester,
    MediaEditorInput input, {
    bool rightToLeft = false,
  }) async {
    harness = EditorHarness(config: MediaEditorConfig.material());
    await harness.open(tester, input);
    if (rightToLeft) await harness.useArabic(tester);
  }

  Future<void> goToDecorate(WidgetTester tester) async {
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }

  for (final bool rightToLeft in [false, true]) {
    final String direction = rightToLeft ? 'right to left' : 'left to right';

    testWidgets('a video opens on both steps with the Material defaults, '
        '$direction', (tester) async {
      await open(tester, video, rightToLeft: rightToLeft);

      expect(find.byType(TrimCropView), findsOneWidget);
      expect(find.text('Trim and crop'), findsOneWidget);
      expect(find.byType(TrimBar), findsOneWidget);
      expect(
        find.byType(ChoiceChip),
        findsNWidgets(MediaAspect.values.length + MediaFilter.values.length),
      );
      expect(find.widgetWithText(OutlinedButton, 'Rotate'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);
      final double closeX = tester.getCenter(find.byType(EditorCloseButton)).dx;
      expect(closeX < 393 / 2, !rightToLeft);
      expect(tester.takeException(), isNull);

      await goToDecorate(tester);

      expect(find.byType(DecorateView), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Share'), findsOneWidget);
      expect(find.byIcon(Icons.emoji_emotions_outlined), findsOneWidget);
      expect(find.byIcon(Icons.crop_rotate), findsOneWidget);
      final Rect tools = tester.getRect(find.byType(EditorTools));
      expect(rightToLeft ? tools.left < 24 : tools.right > 393 - 24, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a photo opens on both steps with the Material defaults, '
        '$direction', (tester) async {
      await open(tester, photo, rightToLeft: rightToLeft);

      expect(find.byType(TrimCropView), findsOneWidget);
      expect(find.byType(TrimBar), findsNothing);
      expect(tester.takeException(), isNull);

      await goToDecorate(tester);

      expect(find.byType(DecorateView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the aspect chips use the editor colors, filled when selected', (
    tester,
  ) async {
    await open(tester, video);
    const MediaEditorTheme theme = MediaEditorTheme.dark();

    ChoiceChip chipOf(String label) =>
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));

    final ChoiceChip free = chipOf('Free');
    final ChoiceChip square = chipOf('1:1');
    expect(free.selected, isTrue);
    expect(square.selected, isFalse);
    expect(free.labelStyle?.color, theme.onLightFill);
    expect(square.labelStyle?.color, theme.onMedia);
    expect(square.side?.color, theme.onMedia);
    expect(free.color?.resolve({WidgetState.selected}), theme.onMedia);
    expect(square.color?.resolve({}), theme.shade);
  });

  testWidgets('the Material text editor and sticker sheet work', (
    tester,
  ) async {
    await open(tester, video);
    await goToDecorate(tester);

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(find.byType(TextEditorOverlay), findsOneWidget);
    expect(find.text('Plain'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.widgetWithText(FilledButton, 'Done'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);

    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a sticker'), findsOneWidget);
    expect(find.byType(MaterialEditorGalleryCell), findsWidgets);

    await tester.tap(find.byType(MaterialEditorGalleryCell).first);
    await tester.pumpAndSettle();

    expect(find.text('Choose a sticker'), findsNothing);
    expect(find.byType(StickerLayerView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed export shows the English message in a snack bar', (
    tester,
  ) async {
    await open(tester, video);
    await goToDecorate(tester);

    await tester.tap(find.text('Share'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Preparing your file…'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    await tester.runAsync(() async {
      await harness.videos.fail(PlatformException(code: 'encoder'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.text("We couldn't prepare your file. Try again."),
      findsOneWidget,
    );
    expect(harness.published, isEmpty);
  });

  testWidgets('media that cannot be read shows the Material failure view', (
    tester,
  ) async {
    harness = EditorHarness(
      config: MediaEditorConfig.material(),
      sizeError: PlatformException(code: 'gone'),
    );
    await harness.open(tester, photo);

    expect(
      find.text("This photo or video isn't available. Choose another one."),
      findsOneWidget,
    );

    harness.photos.sizeError = null;
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(TrimCropView), findsOneWidget);
  });

  testWidgets('scale multiplies the editor sizes', (tester) async {
    harness = EditorHarness(config: MediaEditorConfig.material(scale: 1.5));
    await harness.open(tester, video);

    expect(tester.getSize(find.byType(TrimBar)).height, TrimBar.height * 1.5);
  });
}
