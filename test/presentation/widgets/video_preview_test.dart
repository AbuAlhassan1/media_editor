import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/presentation/widgets/media/video_preview.dart';

import '../../helpers/editor_harness.dart';
import '../../helpers/fakes.dart';

void main() {
  Finder video() => find.byWidgetPredicate(
    (widget) => widget is ColoredBox && widget.color == const Color(0xFF444444),
  );

  Widget preview(
    FakeVideoPlayback playback, {
    String path = '/media/clip.mp4',
    Duration start = Duration.zero,
    Duration end = const Duration(seconds: 10),
    double aspectRatio = 9 / 16,
    bool allowPlayback = true,
  }) => SizedBox.expand(
    child: VideoPreview(
      playback: playback,
      path: path,
      start: start,
      end: end,
      aspectRatio: aspectRatio,
      color: const Color(0xFF000000),
      allowPlayback: allowPlayback,
    ),
  );

  Future<void> pumpHost(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(hostOf(child));
    await tester.pumpAndSettle();
  }

  Future<FakeVideoPlayback> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final FakeVideoPlayback playback = FakeVideoPlayback();
    await pumpHost(tester, preview(playback));
    await tester.pump();
    return playback;
  }

  testWidgets('it sets the loop, opens the clip and fills the space', (
    tester,
  ) async {
    final FakeVideoPlayback playback = await open(tester);

    expect(playback.calls, ['loop 0-10', 'open /media/clip.mp4']);
    expect(video(), findsOneWidget);
    expect(tester.getSize(find.byType(FittedBox)), const Size(393, 852));
  });

  testWidgets('a new trim only moves the loop', (tester) async {
    final FakeVideoPlayback playback = await open(tester);

    await pumpHost(
      tester,
      preview(
        playback,
        start: const Duration(seconds: 2),
        end: const Duration(seconds: 6),
      ),
    );
    await tester.pump();

    expect(playback.calls, ['loop 0-10', 'open /media/clip.mp4', 'loop 2-6']);
  });

  Future<void> hide(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    for (final AppLifecycleState state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
  }

  Future<void> show(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
  }

  testWidgets('the box takes the given display aspect', (tester) async {
    final FakeVideoPlayback playback = await open(tester);
    await pumpHost(tester, preview(playback, aspectRatio: 16 / 9));
    await tester.pump();

    final Size box = tester.getSize(
      find
          .descendant(
            of: find.byType(FittedBox),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(box.width / box.height, moreOrLessEquals(16 / 9));
  });

  testWidgets('a playing clip pauses when hidden and plays again when shown', (
    tester,
  ) async {
    final FakeVideoPlayback playback = await open(tester);

    await hide(tester);
    expect(playback.calls.last, 'pause');

    await show(tester);
    expect(playback.calls.last, 'play');
  });

  testWidgets('a paused clip stays paused when the app comes back', (
    tester,
  ) async {
    final FakeVideoPlayback playback = await open(tester);
    await playback.pause();

    await hide(tester);
    await show(tester);

    expect(playback.calls.last, 'pause');
  });

  testWidgets('without playback allowed it pauses and never resumes', (
    tester,
  ) async {
    final FakeVideoPlayback playback = await open(tester);

    await pumpHost(tester, preview(playback, allowPlayback: false));
    await tester.pump();
    expect(playback.calls.last, 'pause');

    await hide(tester);
    await show(tester);

    expect(playback.calls.last, 'pause');
  });
}
