import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/services/video_playback.dart';
import 'package:video_player/video_player.dart';

class _FakeController extends VideoPlayerController {
  _FakeController(String path) : super.file(File(path));

  Completer<void>? initGate;
  Object? initError;
  final List<String> calls = [];
  int disposals = 0;

  @override
  Future<void> initialize() async {
    calls.add('initialize');
    await initGate?.future;
    final Object? error = initError;
    if (error != null) throw error;
    value = value.copyWith(
      isInitialized: true,
      duration: const Duration(seconds: 10),
      size: const Size(1080, 1920),
    );
  }

  @override
  Future<void> play() async {
    calls.add('play');
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async {
    calls.add('seek ${position.inSeconds}');
    value = value.copyWith(position: position);
  }

  @override
  Future<void> dispose() async {
    disposals++;
    if (disposals == 1) await super.dispose();
  }

  void reach(Duration position) => value = value.copyWith(position: position);
}

void main() {
  late List<_FakeController> controllers;
  late void Function(_FakeController controller) prepare;
  late VideoPlayerPlayback playback;
  late int changes;

  setUp(() {
    controllers = [];
    prepare = (_) {};
    changes = 0;
    playback = videoPlayerPlaybackWith((path) {
      final _FakeController controller = _FakeController(path);
      prepare(controller);
      controllers.add(controller);
      return controller;
    });
    playback.changes.addListener(() => changes++);
  });

  test('opening starts the clip at the loop start and is ready', () async {
    await playback.loop(const Duration(seconds: 2), const Duration(seconds: 6));

    await playback.open('/media/clip.mp4');

    expect(controllers.single.calls, ['initialize', 'seek 2', 'play']);
    expect(playback.isReady, isTrue);
    expect(playback.isPlaying, isTrue);
    expect(changes, greaterThan(0));
  });

  test('opening the same clip twice opens it once', () async {
    await playback.open('/media/clip.mp4');
    await playback.open('/media/clip.mp4');

    expect(controllers, hasLength(1));
  });

  test('reaching the loop end goes back to the loop start', () async {
    await playback.loop(const Duration(seconds: 2), const Duration(seconds: 6));
    await playback.open('/media/clip.mp4');

    controllers.single.reach(const Duration(seconds: 6));
    await pumpEventQueue();

    expect(controllers.single.calls.last, 'seek 2');
  });

  test('a failed open can be tried again', () async {
    prepare = (controller) => controller.initError = StateError('codec');

    await playback.open('/media/clip.mp4');

    expect(playback.isReady, isFalse);
    expect(controllers.single.disposals, 1);

    prepare = (_) {};
    await playback.open('/media/clip.mp4');

    expect(controllers, hasLength(2));
    expect(playback.isReady, isTrue);
  });

  test(
    'closing while the clip opens disposes it once and changes nothing',
    () async {
      final Completer<void> gate = Completer<void>();
      prepare = (controller) => controller.initGate = gate;
      final Future<void> opening = playback.open('/media/clip.mp4');
      await pumpEventQueue();

      await playback.close();
      final int seen = changes;
      gate.complete();
      await opening;

      expect(controllers.single.disposals, 1);
      expect(controllers.single.calls, ['initialize']);
      expect(changes, seen);
      expect(playback.isReady, isFalse);
    },
  );

  test('a newer clip wins over one still opening', () async {
    final Completer<void> gate = Completer<void>();
    prepare = (controller) => controller.initGate ??= gate;
    final Future<void> first = playback.open('/media/a.mp4');
    await pumpEventQueue();

    prepare = (_) {};
    await playback.open('/media/b.mp4');
    gate.complete();
    await first;

    expect(controllers.first.disposals, 1);
    expect(controllers.first.calls, ['initialize']);
    expect(controllers.last.calls, ['initialize', 'seek 0', 'play']);
    expect(playback.isReady, isTrue);
  });

  test('closing releases the clip once and later calls do nothing', () async {
    await playback.open('/media/clip.mp4');
    final _FakeController controller = controllers.single;

    await playback.close();
    await playback.close();
    controller.calls.clear();
    await playback.play();
    await playback.open('/media/other.mp4');

    expect(controller.disposals, 1);
    expect(controller.calls, isEmpty);
    expect(controllers, hasLength(1));
    expect(playback.isReady, isFalse);
  });
}
