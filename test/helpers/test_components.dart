import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:media_editor/media_editor.dart';

class TestComponents extends MediaEditorComponents {
  TestComponents({required this.manageLabel, required this.retryLabel});

  static const double minTarget = 48;
  static const double pillHeight = 44;
  static const double chipHeight = 36;
  static const double cellAspect = 129.67 / 201;
  static const double cellGap = 2;

  final String manageLabel;
  final String retryLabel;
  final List<String> errors = [];

  @override
  double slopFor(double visual) => math.max(0, (minTarget - visual) / 2);

  @override
  double buttonSlop(MediaEditorButton style) => slopFor(_heightOf(style));

  @override
  double iconButtonSlop(double size) => slopFor(size);

  @override
  double get galleryLoadMoreExtent => 600;

  @override
  SliverGridDelegate galleryGridDelegate() =>
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: cellGap,
        crossAxisSpacing: cellGap,
        childAspectRatio: cellAspect,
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
      onTap: onPressed,
      child: Padding(
        padding: slop,
        child: DecoratedBox(
          decoration: ShapeDecoration(color: color, shape: shape),
          child: label == null ? child : ExcludeSemantics(child: child),
        ),
      ),
    ),
  );

  @override
  Widget actionButton({
    required MediaEditorButton style,
    required String label,
    required VoidCallback? onPressed,
  }) => pressable(
    onPressed: onPressed,
    shape: const StadiumBorder(),
    slop: EdgeInsets.symmetric(vertical: buttonSlop(style)),
    child: SizedBox(
      height: _heightOf(style),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(horizontal: 16),
        child: Center(widthFactor: 1, child: Text(label)),
      ),
    ),
  );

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
      dimension: size,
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
  }) => SizedBox.square(
    dimension: size,
    child: ColoredBox(color: color),
  );

  @override
  Widget textButton({
    required String label,
    required Color color,
    required VoidCallback? onPressed,
  }) => TextButton(
    onPressed: onPressed,
    child: Text(label, style: TextStyle(color: color)),
  );

  @override
  Widget choiceChips<T>({
    required List<T> items,
    required T value,
    required String Function(T item) itemLabel,
    required ValueChanged<T> onChanged,
  }) => Wrap(
    spacing: 8,
    children: [
      for (final T item in items)
        actionButton(
          style: MediaEditorButton.choiceChip,
          label: itemLabel(item),
          onPressed: () => onChanged(item),
        ),
    ],
  );

  @override
  Widget loader({required Color color}) =>
      CircularProgressIndicator(color: color);

  @override
  Widget progressRing({required double progress, required double size}) =>
      SizedBox.square(
        dimension: size,
        child: CircularProgressIndicator(value: progress),
      );

  @override
  Widget skeleton({required double side}) =>
      SizedBox.square(dimension: side, child: const TestSkeleton());

  @override
  Widget failureView({required VoidCallback onRetry}) =>
      TestFailureView(retryLabel: retryLabel, onRetry: onRetry);

  @override
  Widget sheetMessage({
    required String title,
    String? body,
    bool photoAccessArt = false,
    Widget? action,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [Text(title), if (body != null) Text(body), ?action],
  );

  @override
  Widget button({
    required String label,
    required VoidCallback onPressed,
    bool secondary = false,
  }) => TextButton(onPressed: onPressed, child: Text(label));

  @override
  Widget sheetHeading(String title) => Text(title);

  @override
  Widget limitedBar({required VoidCallback onManage}) =>
      TestLimitedBar(label: manageLabel, onManage: onManage);

  @override
  Widget galleryCell({required String id, required VoidCallback onPressed}) =>
      TestGalleryCell(id: id, onPressed: onPressed);

  @override
  Future<T?> showSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) =>
        SingleChildScrollView(child: Builder(builder: builder)),
  );

  @override
  void showError(BuildContext context, String message) => errors.add(message);

  static double _heightOf(MediaEditorButton style) => switch (style) {
    MediaEditorButton.onDarkPill => pillHeight,
    MediaEditorButton.choiceChip => chipHeight,
  };
}

class TestSkeleton extends StatefulWidget {
  const TestSkeleton({super.key});

  static const Duration period = Duration(milliseconds: 1200);

  @override
  State<TestSkeleton> createState() => _TestSkeletonState();
}

class _TestSkeletonState extends State<TestSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: TestSkeleton.period,
  )..repeat();

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shimmer,
    child: const ColoredBox(color: Color(0xFFDDDDDD)),
  );
}

class TestFailureView extends StatelessWidget {
  const TestFailureView({
    required this.retryLabel,
    required this.onRetry,
    super.key,
  });

  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(onPressed: onRetry, child: Text(retryLabel)),
    ),
  );
}

class TestLimitedBar extends StatelessWidget {
  const TestLimitedBar({
    required this.label,
    required this.onManage,
    super.key,
  });

  final String label;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) =>
      TextButton(onPressed: onManage, child: Text(label));
}

class TestGalleryCell extends StatelessWidget {
  const TestGalleryCell({required this.id, required this.onPressed, super.key});

  final String id;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onPressed,
    child: const ColoredBox(color: Color(0xFF888888)),
  );
}
