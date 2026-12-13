import 'package:flutter/widgets.dart';

import 'media_editor_button.dart';
import 'media_editor_icon.dart';

/// The widgets a `MediaEditor` is built from: buttons, icons, loaders,
/// sheets and messages.
///
/// Implement it to make the editor look like the rest of your app, or use
/// `MaterialMediaEditorComponents`. Sizes given to a method are design units
/// unless they say logical pixels; scale them the same way as
/// `MediaEditorConfig.scale`.
abstract class MediaEditorComponents {
  /// Lets subclasses be const.
  const MediaEditorComponents();

  /// The extra touch area on each side of a visual that is [visual] logical
  /// pixels tall, so the touch target reaches your minimum size.
  double slopFor(double visual);

  /// The extra touch area above and below an [actionButton] of [style], in
  /// logical pixels. The button's widget must include it.
  double buttonSlop(MediaEditorButton style);

  /// The extra touch area on each side of an [iconButton] of [size], in
  /// logical pixels. The button's widget must include it.
  double iconButtonSlop(double size);

  /// How close to the end of the sticker grid, in logical pixels, the next
  /// page of photos is loaded.
  double get galleryLoadMoreExtent;

  /// The layout of the sticker grid.
  SliverGridDelegate galleryGridDelegate();

  /// A tappable area with [shape] and an optional fill [color]. [slop] is
  /// extra touch area around it that is not drawn.
  Widget pressable({
    required VoidCallback? onPressed,
    required ShapeBorder shape,
    required Widget child,
    EdgeInsets slop = EdgeInsets.zero,
    Color? color,
    String? label,
    bool? selected,
    bool? enabled,
  });

  /// A small button with a [label], over the media. Its widget includes
  /// [buttonSlop] above and below.
  Widget actionButton({
    required MediaEditorButton style,
    required String label,
    required VoidCallback? onPressed,
  });

  /// A round icon button with a spoken [label]. [size] and [iconSize] are
  /// design units. Its widget includes [iconButtonSlop] on each side.
  Widget iconButton({
    required MediaEditorIcon icon,
    required String label,
    required double size,
    required double iconSize,
    required Color color,
    required VoidCallback onPressed,
  });

  /// The [icon], [size] design units wide.
  Widget icon(
    MediaEditorIcon icon, {
    required double size,
    required Color color,
  });

  /// A text-only button, such as Cancel while exporting.
  Widget textButton({
    required String label,
    required Color color,
    required VoidCallback? onPressed,
  });

  /// A single choice between [items], with [value] selected.
  Widget choiceChips<T>({
    required List<T> items,
    required T value,
    required String Function(T item) itemLabel,
    required ValueChanged<T> onChanged,
  });

  /// A small spinner while something loads.
  Widget loader({required Color color});

  /// The export progress from 0 to 1, [size] design units wide.
  Widget progressRing({required double progress, required double size});

  /// A placeholder [side] logical pixels square, shown while a sticker loads.
  Widget skeleton({required double side});

  /// The full screen shown when the media can't be opened.
  Widget failureView({required VoidCallback onRetry});

  /// A message in the sticker sheet, such as no photos or no access.
  /// [photoAccessArt] asks for an illustration about photo access.
  Widget sheetMessage({
    required String title,
    String? body,
    bool photoAccessArt = false,
    Widget? action,
  });

  /// A full button in the sticker sheet.
  Widget button({
    required String label,
    required VoidCallback onPressed,
    bool secondary = false,
  });

  /// The heading of the sticker sheet.
  Widget sheetHeading(String title);

  /// The bar above the sticker grid when the user allowed only some photos.
  Widget limitedBar({required VoidCallback onManage});

  /// One photo of the sticker grid. Its thumbnail comes from the
  /// `MediaLibrary` the editor provides above the sheet, read with
  /// `RepositoryProvider.of<MediaLibrary>(context)`.
  Widget galleryCell({required String id, required VoidCallback onPressed});

  /// Shows a modal bottom sheet built by [builder].
  Future<T?> showSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  });

  /// Shows a short error [message], such as a toast or a snack bar.
  void showError(BuildContext context, String message);
}
