import 'package:flutter/rendering.dart';

/// Paints a crop frame: a dimmed area outside [cropRect], the frame and,
/// while [gridOpacity] is above zero, a rule-of-thirds grid.
class CropOverlayPainter extends CustomPainter {
  /// Creates the painter.
  const CropOverlayPainter({
    required this.cropRect,
    required this.radius,
    required this.dimColor,
    required this.frameColor,
    required this.frameWidth,
    required this.gridOpacity,
  });

  /// The area kept, in the painter's coordinates.
  final Rect cropRect;

  /// The corner radius of the frame.
  final double radius;

  /// The color laid over the area outside the frame.
  final Color dimColor;

  /// The color of the frame and the grid.
  final Color frameColor;

  /// The width of the frame's line.
  final double frameWidth;

  /// The opacity of the grid, from 0 (hidden) to 1.
  final double gridOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect frame = RRect.fromRectAndRadius(
      cropRect,
      Radius.circular(radius),
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(frame),
      Paint()..color = dimColor,
    );
    if (gridOpacity > 0) {
      final Paint grid = Paint()
        ..color = frameColor.withValues(alpha: 0.5 * gridOpacity)
        ..strokeWidth = 1;
      canvas.save();
      canvas.clipRRect(frame);
      for (int i = 1; i < 3; i++) {
        final double dx = cropRect.left + cropRect.width * i / 3;
        final double dy = cropRect.top + cropRect.height * i / 3;
        canvas
          ..drawLine(
            Offset(dx, cropRect.top),
            Offset(dx, cropRect.bottom),
            grid,
          )
          ..drawLine(
            Offset(cropRect.left, dy),
            Offset(cropRect.right, dy),
            grid,
          );
      }
      canvas.restore();
    }
    canvas.drawRRect(
      frame,
      Paint()
        ..color = frameColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameWidth,
    );
  }

  @override
  bool shouldRepaint(CropOverlayPainter oldDelegate) =>
      oldDelegate.cropRect != cropRect ||
      oldDelegate.radius != radius ||
      oldDelegate.dimColor != dimColor ||
      oldDelegate.frameColor != frameColor ||
      oldDelegate.frameWidth != frameWidth ||
      oldDelegate.gridOpacity != gridOpacity;
}
