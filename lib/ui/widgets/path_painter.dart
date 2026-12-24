// path_painter.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PathPainter extends CustomPainter {
  final List<Offset> points;
  final Offset? currentDrag;
  final Color lineColor;
  final Color shadowColor;
  final Color dotColor;
  final Color dotBorderColor;

  PathPainter(
    this.points,
    this.currentDrag, {
    required this.lineColor,
    required this.shadowColor,
    required this.dotColor,
    required this.dotBorderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty && currentDrag == null) return;

    final startPoint =
        points.isNotEmpty ? points.first : (currentDrag ?? Offset.zero);
    final endPoint =
        currentDrag ?? (points.isNotEmpty ? points.last : Offset.zero);

    final paint =
        Paint()
          ..shader = LinearGradient(
            colors: [lineColor, lineColor.withValues(alpha: 0.8)],
          ).createShader(Rect.fromPoints(startPoint, endPoint))
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

    final shadowPaint =
        Paint()
          ..color = shadowColor
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], shadowPaint);
      canvas.drawLine(points[i], points[i + 1], paint);
    }

    if (points.isNotEmpty && currentDrag != null) {
      canvas.drawLine(points.last, currentDrag!, shadowPaint);
      canvas.drawLine(points.last, currentDrag!, paint);
    }

    final dotPaint =
        Paint()
          ..color = dotColor
          ..style = PaintingStyle.fill;

    final dotBorderPaint =
        Paint()
          ..color = dotBorderColor
          ..style = PaintingStyle.fill;

    const double dotRadius = 7.0;
    for (int i = 0; i < points.length; i++) {
      canvas.drawCircle(points[i], dotRadius, dotBorderPaint);
      canvas.drawCircle(points[i], dotRadius - 2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PathPainter oldDelegate) =>
      !listEquals(oldDelegate.points, points) ||
      oldDelegate.currentDrag != currentDrag ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.dotBorderColor != dotBorderColor;
}
