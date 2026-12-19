import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/media_editor.dart';

import 'editor_texts.dart';
import 'fakes.dart';
import 'test_components.dart';

const Locale english = Locale('en');
const Locale arabic = Locale('ar');

MediaEditorTheme testTheme() => MediaEditorTheme(
  shade: const Color(0xFF000000),
  onMedia: const Color(0xFFFFFFFF),
  onMediaIcon: const Color(0xFFFFFFFF),
  frame: const Color(0xFFFFFFFF),
  caret: const Color(0xFF0B1F4B),
  sheetLoader: const Color(0xFF0B1F4B),
  onLightFill: const Color(0xFF111111),
  textColor: (color) => switch (color) {
    EditorTextColor.white => const Color(0xFFFFFFFF),
    EditorTextColor.ink => const Color(0xFF111111),
    EditorTextColor.brand => const Color(0xFF0B1F4B),
    EditorTextColor.sky => const Color(0xFF4FC3F7),
    EditorTextColor.green => const Color(0xFF2E7D32),
    EditorTextColor.amber => const Color(0xFFFF8F00),
    EditorTextColor.red => const Color(0xFFC62828),
  },
  title: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
  toolLabel: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
  pillLabel: const TextStyle(fontSize: 12),
  toolGlyph: const TextStyle(fontSize: 16),
  status: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  caption: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
  layerText: const TextStyle(fontSize: 24),
  handleRadius: 4,
  stripRadius: 12,
  layerRadius: 16,
  frameWidth: 2,
  tapTarget: 48,
  placeholderOpacity: 0.2,
  trackOpacity: 0.4,
  hintOpacity: 0.64,
  resize: const Duration(milliseconds: 250),
);

MediaEditorStrings testStrings(Map<String, String> texts) {
  String text(String key) => texts[key]!;
  return MediaEditorStrings(
    trimTitle: text('trimTitle'),
    next: text('next'),
    share: text('share'),
    rotate: text('rotate'),
    filter: (filter) => text(switch (filter) {
      MediaFilter.none => 'filter_none',
      MediaFilter.mono => 'filter_mono',
      MediaFilter.warm => 'filter_warm',
      MediaFilter.cool => 'filter_cool',
      MediaFilter.vivid => 'filter_vivid',
      MediaFilter.fade => 'filter_fade',
      MediaFilter.sepia => 'filter_sepia',
      MediaFilter.noir => 'filter_noir',
      MediaFilter.golden => 'filter_golden',
      MediaFilter.dramatic => 'filter_dramatic',
      MediaFilter.rose => 'filter_rose',
    }),
    aspect: (aspect) => text(switch (aspect) {
      MediaAspect.free => 'aspect_free',
      MediaAspect.portrait => 'aspect_portrait',
      MediaAspect.square => 'aspect_square',
      MediaAspect.fourFive => 'aspect_four_five',
    }),
    length: (duration) => text('length').replaceFirst('{}', duration),
    trimStart: text('trimStart'),
    trimEnd: text('trimEnd'),
    text: text('text'),
    textGlyph: text('textGlyph'),
    stickers: text('stickers'),
    stickersTitle: text('stickersTitle'),
    stickersEmpty: text('stickersEmpty'),
    sticker: text('sticker'),
    stickerShapeHint: text('stickerShapeHint'),
    textLayer: (layer) => text('textLayer').replaceFirst('{}', layer),
    done: text('done'),
    textHint: text('textHint'),
    textBackground: text('textBackground'),
    textPlain: text('textPlain'),
    textFilled: text('textFilled'),
    textSize: text('textSize'),
    color: (color) => text('color_${color.name}'),
    delete: text('delete'),
    exporting: text('exporting'),
    close: text('close'),
    cancel: text('cancel'),
    retry: text('retry'),
    manage: text('manage'),
    deniedTitle: text('deniedTitle'),
    deniedBody: text('deniedBody'),
    openSettings: text('openSettings'),
    loadFailed: text('loadFailed'),
    duration: (length) =>
        '${length.inMinutes}:${(length.inSeconds % 60).toString().padLeft(2, '0')}',
    percent: (progress) => '${(progress.clamp(0, 1) * 100).round()}%',
    failure: (kind) => text(switch (kind) {
      MediaEditorFailureKind.media => 'failure_media',
      MediaEditorFailureKind.gallery => 'failure_gallery',
      MediaEditorFailureKind.export ||
      MediaEditorFailureKind.cancelled => 'failure_export',
    }),
  );
}

class EditorHarness {
  EditorHarness({FakeMediaLibrary? library, Object? sizeError, this._config})
    : library = library ?? FakeMediaLibrary(),
      photos = FakePhotoRenderer()..sizeError = sizeError;

  final MediaEditorConfig? _config;

  final FakeMediaLibrary library;
  final FakePhotoRenderer photos;
  final FakeVideoRenderer videos = FakeVideoRenderer();
  final FakeVideoPlayback playback = FakeVideoPlayback();
  final TestComponents components = TestComponents(
    manageLabel: EditorTexts.english['manage']!,
    retryLabel: EditorTexts.english['retry']!,
  );
  final ValueNotifier<Locale> locale = ValueNotifier<Locale>(english);
  final List<MediaEditorResult> published = [];
  final List<bool?> results = [];
  bool publishAnswer = true;

  late final MediaEditorServices services = MediaEditorServices(
    library: library,
    videos: videos,
    photos: photos,
    playback: () => playback,
  );

  MediaEditorConfig configFor(Locale current) =>
      _config ??
      MediaEditorConfig(
        theme: testTheme(),
        strings: testStrings(
          current == arabic ? EditorTexts.arabic : EditorTexts.english,
        ),
        components: components,
      );

  Future<bool> publish(MediaEditorResult result) async {
    published.add(result);
    return publishAnswer;
  }

  Future<void> open(WidgetTester tester, MediaEditorInput input) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: locale,
        builder: (_, current, _) => MaterialApp(
          locale: current,
          supportedLocales: const [english, arabic],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () async => results.add(
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (routeContext) => MediaEditor(
                          input: input,
                          config: configFor(
                            Localizations.localeOf(routeContext),
                          ),
                          services: services,
                          onExported: publish,
                          onClosed: (posted) =>
                              Navigator.of(routeContext).pop(posted),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('start'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();
  }

  Future<void> useArabic(WidgetTester tester) async {
    locale.value = arabic;
    await tester.pumpAndSettle();
  }
}

Widget hostOf(Widget child) => MaterialApp(home: child);
