import 'dart:math' as math;

// The SDK's Material rather than material_ui: these widgets look up the
// Theme, MaterialLocalizations and ScaffoldMessenger of the host app's
// MaterialApp, and most apps still build it from flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../config/media_editor_button.dart';
import '../config/media_editor_components.dart';
import '../config/media_editor_icon.dart';
import '../config/media_editor_scope.dart';
import '../config/media_editor_theme.dart';
import 'material_editor_failure_view.dart';
import 'material_editor_gallery_cell.dart';
import 'material_editor_limited_bar.dart';
import 'filter_glyph.dart';

/// Ready-made [MediaEditorComponents] built from plain Material widgets.
///
/// Needs a `MaterialApp` (or a `Theme`, `Navigator` and
/// `ScaffoldMessenger`) above the editor.
class MaterialMediaEditorComponents extends MediaEditorComponents {
  /// Creates the Material components, with every fixed size multiplied by
  /// [scale]. Use the same value as `MediaEditorConfig.scale`.
  const MaterialMediaEditorComponents({this.scale = 1});

  /// The factor every fixed size is multiplied by.
  final double scale;

  static const double _pillHeight = 40;
  static const double _chipHeight = 32;
  static const double _pillPadding = 16;
  static const double _chipGap = 8;
  static const double _loaderSize = 24;
  static const double _strokeWidth = 3;
  static const double _sheetPadding = 24;
  static const double _sheetGap = 12;
  static const double _artSize = 48;
  static const int _galleryColumns = 3;
  static const double _galleryGap = 2;
  static const double _loadMoreExtent = 600;

  @override
  double slopFor(double visual) =>
      math.max(0, (kMinInteractiveDimension - visual) / 2);

  @override
  double buttonSlop(MediaEditorButton style) =>
      slopFor(_heightOf(style) * scale);

  @override
  double iconButtonSlop(double size) => slopFor(size * scale);

  @override
  double get galleryLoadMoreExtent => _loadMoreExtent * scale;

  @override
  SliverGridDelegate galleryGridDelegate() =>
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _galleryColumns,
        mainAxisSpacing: _galleryGap * scale,
        crossAxisSpacing: _galleryGap * scale,
      );

  @override
  Widget pressable({
    required VoidCallback? onPressed,
    required ShapeBorder shape,
    required Widget child,
    EdgeInsets slop = EdgeInsets.zero,
    Color? color,
    String? label,
    bool? selected,
    bool? enabled,
  }) => Semantics(
    container: true,
    button: true,
    label: label,
    selected: selected,
    enabled: enabled,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onPressed,
      child: Padding(
        padding: slop,
        child: Material(
          type: color == null ? MaterialType.transparency : MaterialType.canvas,
          color: color,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            excludeFromSemantics: true,
            onTap: onPressed,
            child: label == null ? child : ExcludeSemantics(child: child),
          ),
        ),
      ),
    ),
  );

  @override
  Widget actionButton({
    required MediaEditorButton style,
    required String label,
    required VoidCallback? onPressed,
  }) {
    final ButtonStyle buttonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(0, _heightOf(style) * scale),
      ),
      padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsetsDirectional.symmetric(horizontal: _pillPadding * scale),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    return switch (style) {
      MediaEditorButton.onDarkPill => FilledButton(
        style: buttonStyle,
        onPressed: onPressed,
        child: Text(label),
      ),
      MediaEditorButton.choiceChip => Builder(
        builder: (context) {
          final Color onMedia = MediaEditorScope.of(context)
              .config
              .theme
              .onMedia;
          return OutlinedButton(
            style: buttonStyle.copyWith(
              foregroundColor: WidgetStatePropertyAll<Color>(onMedia),
              side: WidgetStatePropertyAll<BorderSide>(
                BorderSide(color: onMedia),
              ),
            ),
            onPressed: onPressed,
            child: Text(label),
          );
        },
      ),
    };
  }

  @override
  Widget iconButton({
    required MediaEditorIcon icon,
    required String label,
    required double size,
    required double iconSize,
    required Color color,
    required VoidCallback onPressed,
  }) => pressable(
    onPressed: onPressed,
    shape: const CircleBorder(),
    label: label,
    slop: EdgeInsets.all(iconButtonSlop(size)),
    child: SizedBox.square(
      dimension: size * scale,
      child: Center(
        child: this.icon(icon, size: iconSize, color: color),
      ),
    ),
  );

  @override
  Widget icon(
    MediaEditorIcon icon, {
    required double size,
    required Color color,
  }) => icon == MediaEditorIcon.filter
      ? FilterGlyph(size: size * scale, color: color)
      : Icon(_iconOf(icon), size: size * scale, color: color);

  @override
  Widget textButton({
    required String label,
    required Color color,
    required VoidCallback? onPressed,
  }) => TextButton(
    style: TextButton.styleFrom(foregroundColor: color),
    onPressed: onPressed,
    child: Text(label),
  );

  @override
  Widget choiceChips<T>({
    required List<T> items,
    required T value,
    required String Function(T item) itemLabel,
    required ValueChanged<T> onChanged,
  }) => Builder(
    builder: (context) {
      final MediaEditorTheme theme = MediaEditorScope.of(context).config.theme;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: _chipGap * scale,
          children: [
            for (final T item in items)
              ChoiceChip(
                label: Text(itemLabel(item)),
                selected: item == value,
                checkmarkColor: theme.onLightFill,
                color: WidgetStateProperty.resolveWith<Color?>(
                  (states) => states.contains(WidgetState.selected)
                      ? theme.onMedia
                      : theme.shade,
                ),
                labelStyle: TextStyle(
                  color: item == value ? theme.onLightFill : theme.onMedia,
                ),
                side: BorderSide(color: theme.onMedia),
                onSelected: (_) => onChanged(item),
              ),
          ],
        ),
      );
    },
  );

  @override
  Widget loader({required Color color}) => SizedBox.square(
    dimension: _loaderSize * scale,
    child: CircularProgressIndicator(
      color: color,
      strokeWidth: _strokeWidth * scale,
    ),
  );

  @override
  Widget progressRing({required double progress, required double size}) =>
      Builder(
        builder: (context) {
          final MediaEditorTheme theme = MediaEditorScope.of(context)
              .config
              .theme;
          return SizedBox.square(
            dimension: size * scale,
            child: CircularProgressIndicator(
              value: progress.clamp(0, 1),
              color: theme.onMedia,
              backgroundColor: theme.onMedia.withValues(
                alpha: theme.trackOpacity,
              ),
              strokeWidth: _strokeWidth * scale,
            ),
          );
        },
      );

  @override
  Widget skeleton({required double side}) => Builder(
    builder: (context) {
      final MediaEditorTheme theme = MediaEditorScope.of(context).config.theme;
      return SizedBox.square(
        dimension: side,
        child: ColoredBox(
          color: theme.frame.withValues(alpha: theme.placeholderOpacity),
        ),
      );
    },
  );

  @override
  Widget failureView({required VoidCallback onRetry}) =>
      MaterialEditorFailureView(onRetry: onRetry);

  @override
  Widget sheetMessage({
    required String title,
    String? body,
    bool photoAccessArt = false,
    Widget? action,
  }) => Builder(
    builder: (context) {
      final TextTheme text = Theme.of(context).textTheme;
      return Padding(
        padding: EdgeInsetsDirectional.all(_sheetPadding * scale),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: _sheetGap * scale,
          children: [
            if (photoAccessArt)
              ExcludeSemantics(
                child: Icon(
                  Icons.photo_library_outlined,
                  size: _artSize * scale,
                ),
              ),
            Text(title, textAlign: TextAlign.center, style: text.titleMedium),
            if (body != null)
              Text(body, textAlign: TextAlign.center, style: text.bodyMedium),
            ?action,
          ],
        ),
      );
    },
  );

  @override
  Widget button({
    required String label,
    required VoidCallback onPressed,
    bool secondary = false,
  }) => secondary
      ? OutlinedButton(onPressed: onPressed, child: Text(label))
      : FilledButton(onPressed: onPressed, child: Text(label));

  @override
  Widget sheetHeading(String title) => Builder(
    builder: (context) => Semantics(
      header: true,
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    ),
  );

  @override
  Widget limitedBar({required VoidCallback onManage}) =>
      MaterialEditorLimitedBar(onManage: onManage);

  @override
  Widget galleryCell({required String id, required VoidCallback onPressed}) =>
      MaterialEditorGalleryCell(id: id, onPressed: onPressed);

  @override
  Future<T?> showSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: builder,
  );

  @override
  void showError(BuildContext context, String message) =>
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(message)));

  static double _heightOf(MediaEditorButton style) => switch (style) {
    MediaEditorButton.onDarkPill => _pillHeight,
    MediaEditorButton.choiceChip => _chipHeight,
  };

  static IconData _iconOf(MediaEditorIcon icon) => switch (icon) {
    MediaEditorIcon.close => Icons.close,
    MediaEditorIcon.sticker => Icons.emoji_emotions_outlined,
    MediaEditorIcon.crop => Icons.crop_rotate,
    MediaEditorIcon.trash => Icons.delete_outline,
    MediaEditorIcon.filter => Icons.filter_vintage_outlined,
  };
}
