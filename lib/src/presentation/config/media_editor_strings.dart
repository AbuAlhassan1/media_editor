import '../../domain/entities/editor_text_color.dart';
import '../../domain/entities/media_aspect.dart';
import '../../domain/entities/media_editor_failure_kind.dart';
import '../../domain/entities/media_filter.dart';
import '../defaults/english_media_editor_texts.dart';

/// Every text a `MediaEditor` shows or reads out to screen readers.
///
/// Build one per locale from your own translations, or start from
/// [MediaEditorStrings.english].
class MediaEditorStrings {
  /// Creates the strings from your own texts.
  const MediaEditorStrings({
    required this.trimTitle,
    required this.next,
    required this.share,
    required this.rotate,
    required this.aspect,
    required this.filter,
    required this.length,
    required this.trimStart,
    required this.trimEnd,
    required this.text,
    required this.textGlyph,
    required this.stickers,
    required this.stickersTitle,
    required this.stickersEmpty,
    required this.sticker,
    required this.stickerShapeHint,
    required this.textLayer,
    required this.done,
    required this.textHint,
    required this.textBackground,
    required this.textPlain,
    required this.textFilled,
    required this.textSize,
    required this.color,
    required this.delete,
    required this.exporting,
    required this.close,
    required this.cancel,
    required this.retry,
    required this.manage,
    required this.deniedTitle,
    required this.deniedBody,
    required this.openSettings,
    required this.loadFailed,
    required this.duration,
    required this.percent,
    required this.failure,
    this.filters = 'Filters',
  });

  /// Ready-made English texts.
  const MediaEditorStrings.english()
    : this(
        trimTitle: 'Trim and crop',
        next: 'Next',
        share: 'Share',
        rotate: 'Rotate',
        aspect: EnglishMediaEditorTexts.aspect,
        filter: EnglishMediaEditorTexts.filter,
        length: EnglishMediaEditorTexts.length,
        trimStart: 'Start of the clip',
        trimEnd: 'End of the clip',
        text: 'Text',
        textGlyph: 'Aa',
        stickers: 'Stickers',
        stickersTitle: 'Choose a sticker',
        stickersEmpty: 'No photos to use as stickers',
        sticker: 'Sticker',
        stickerShapeHint: 'Tap to change the shape',
        textLayer: EnglishMediaEditorTexts.textLayer,
        done: 'Done',
        textHint: 'Type something',
        textBackground: 'Text background',
        textPlain: 'Plain',
        textFilled: 'Background',
        textSize: 'Text size',
        color: EnglishMediaEditorTexts.color,
        delete: 'Drag here to delete',
        exporting: 'Preparing your file…',
        close: 'Close',
        cancel: 'Cancel',
        retry: 'Retry',
        manage: 'Manage',
        deniedTitle: 'Allow access to your photos',
        deniedBody:
            'To use your photos as stickers, allow access to them in '
            'Settings.',
        openSettings: 'Open Settings',
        loadFailed: "We couldn't load your photos",
        duration: EnglishMediaEditorTexts.duration,
        percent: EnglishMediaEditorTexts.percent,
        failure: EnglishMediaEditorTexts.failure,
        filters: 'Filters',
      );

  /// The title of the trim and crop step, also the label of its tool.
  final String trimTitle;

  /// The button that goes from trim and crop to decorate.
  final String next;

  /// The button that exports the edit.
  final String share;

  /// The button that turns the media a quarter turn.
  final String rotate;

  /// The label of each crop aspect.
  final String Function(MediaAspect aspect) aspect;

  /// The label of each color filter.
  final String Function(MediaFilter filter) filter;

  /// The spoken trim length, given the formatted [duration].
  final String Function(String duration) length;

  /// The spoken name of the trim start handle.
  final String trimStart;

  /// The spoken name of the trim end handle.
  final String trimEnd;

  /// The label of the text tool.
  final String text;

  /// The glyph inside the text tool and the text background pill.
  final String textGlyph;

  /// The label of the sticker tool.
  final String stickers;

  /// The heading of the sticker sheet.
  final String stickersTitle;

  /// The sticker sheet's message when there are no photos.
  final String stickersEmpty;

  /// The spoken name of a sticker layer.
  final String sticker;

  /// The spoken hint that a tap changes a sticker's shape.
  final String stickerShapeHint;

  /// The spoken name of a text layer, given its text.
  final String Function(String text) textLayer;

  /// The button that ends typing a text layer.
  final String done;

  /// The hint in an empty text field.
  final String textHint;

  /// The spoken name of the text background pill.
  final String textBackground;

  /// The pill's label when the text has no background.
  final String textPlain;

  /// The pill's label when the text has a background.
  final String textFilled;

  /// The spoken name of the text size slider.
  final String textSize;

  /// The spoken name of each text color.
  final String Function(EditorTextColor color) color;

  /// The label under the trash while a layer is dragged.
  final String delete;

  /// The status line while exporting.
  final String exporting;

  /// The spoken name of the close button.
  final String close;

  /// The button that cancels an export.
  final String cancel;

  /// The button that tries again after a failure.
  final String retry;

  /// The button that changes which photos the app may see.
  final String manage;

  /// The title when photo access is denied.
  final String deniedTitle;

  /// The explanation when photo access is denied.
  final String deniedBody;

  /// The button that opens the system settings.
  final String openSettings;

  /// The message when the photos could not be loaded.
  final String loadFailed;

  /// A length of time, such as `0:14`.
  final String Function(Duration length) duration;

  /// A progress from 0 to 1 as a percentage, such as `50%`.
  final String Function(double progress) percent;

  /// The message shown for each kind of failure.
  final String Function(MediaEditorFailureKind kind) failure;

  /// The label of the filters tool, shown with
  /// `MediaEditorConfig.filtersAsTool`. Defaults to `Filters`.
  final String filters;
}
