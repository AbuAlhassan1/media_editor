import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// The default filters icon: three overlapping rings, as light through
/// three colored lenses.
@internal
class FilterGlyph extends StatelessWidget {
  const FilterGlyph({required this.size, required this.color, super.key});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _FilterGlyphPainter(color)),
  );
}

class _FilterGlyphPainter extends CustomPainter {
  const _FilterGlyphPainter(this.color);

  static const double strokeShare = 0.08;
  static const double radiusShare = 0.27;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.shortestSide;
    final double radius = side * radiusShare;
    final Paint ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * strokeShare;
    final Offset center = size.center(Offset.zero);
    final double spread = radius * 0.62;
    for (final Offset at in [
      Offset(0, -spread),
      Offset(-spread * 0.95, spread * 0.6),
      Offset(spread * 0.95, spread * 0.6),
    ]) {
      canvas.drawCircle(center + at, radius, ring);
    }
  }

  @override
  bool shouldRepaint(_FilterGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}
