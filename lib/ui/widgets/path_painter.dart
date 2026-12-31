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

  /// `0.0` = full active path; `0.0 -> 1.0` smoothly zips the ribbon back toward
  /// the starting tile while tapering width and fading opacity on early cancel.
  final double retractProgress;

  PathPainter(
    this.points,
    this.currentDrag, {
    required this.lineColor,
    required this.shadowColor,
    required this.dotColor,
    required this.dotBorderColor,
    this.retractProgress = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty && currentDrag == null) return;
    final retract = retractProgress.clamp(0.0, 1.0);
    if (retract >= 0.999) return;

    final opacity = (1.0 - retract * 0.92).clamp(0.0, 1.0);
    final widthScale = (1.0 - retract * 0.45).clamp(0.45, 1.0);

    // Build full polyline points (connected tiles + active finger tip)
    final allPts = <Offset>[...points];
    if (points.isNotEmpty && currentDrag != null) {
      allPts.add(currentDrag!);
    }

    if (allPts.length >= 2) {
      final rawPath = Path()..moveTo(allPts.first.dx, allPts.first.dy);
      for (int i = 1; i < allPts.length; i++) {
        rawPath.lineTo(allPts[i].dx, allPts[i].dy);
      }

      // When cancelling, smoothly retract from the tip back toward the start tile.
      final Path drawPath;
      if (retract > 0.0) {
        final extracted = Path();
        final keepFraction = (1.0 - retract).clamp(0.0, 1.0);
        for (final metric in rawPath.computeMetrics()) {
          final len = metric.length * keepFraction;
          if (len > 0.5) {
            extracted.addPath(metric.extractPath(0, len), Offset.zero);
          }
        }
        drawPath = extracted;
      } else {
        drawPath = rawPath;
      }

      final startPoint = allPts.first;
      final endPoint = allPts.last;
      final gradientRect =
          (endPoint - startPoint).distance < 1.0
              ? Rect.fromCircle(center: startPoint, radius: 40)
              : Rect.fromPoints(startPoint, endPoint);

      // 1. Soft luminous outer aura
      final glowPaint =
          Paint()
            ..color = shadowColor.withValues(alpha: 0.34 * opacity)
            ..strokeWidth = 14.0 * widthScale
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke;

      // 2. Vibrant gradient core ribbon
      final corePaint =
          Paint()
            ..shader = LinearGradient(
              colors: [
                lineColor.withValues(alpha: 0.96 * opacity),
                lineColor.withValues(alpha: 0.78 * opacity),
              ],
            ).createShader(gradientRect)
            ..strokeWidth = 7.0 * widthScale
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke;

      // 3. Crisp specular glass highlight down the center
      final highlightPaint =
          Paint()
            ..color = Colors.white.withValues(alpha: 0.45 * opacity)
            ..strokeWidth = 2.2 * widthScale
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke;

      canvas.drawPath(drawPath, glowPaint);
      canvas.drawPath(drawPath, corePaint);
      canvas.drawPath(drawPath, highlightPaint);
    }

    // Node anchor dots (fade away smoothly during cancel retraction)
    final dotOpacity = (1.0 - retract * 1.35).clamp(0.0, 1.0);
    if (dotOpacity > 0.01) {
      final dotPaint =
          Paint()
            ..color = dotColor.withValues(alpha: dotColor.a * dotOpacity)
            ..style = PaintingStyle.fill;
      final dotBorderPaint =
          Paint()
            ..color = dotBorderColor.withValues(
              alpha: dotBorderColor.a * dotOpacity,
            )
            ..style = PaintingStyle.fill;

      final double dotRadius = 7.0 * widthScale;
      final visibleCount =
          retract > 0.0
              ? (points.length * (1.0 - retract)).ceil().clamp(0, points.length)
              : points.length;
      for (int i = 0; i < visibleCount; i++) {
        canvas.drawCircle(points[i], dotRadius, dotBorderPaint);
        canvas.drawCircle(points[i], (dotRadius - 2.2).clamp(1.0, 8.0), dotPaint);
      }
    }

    // Soft glowing orb under the finger tip while actively dragging
    if (retract == 0.0 && points.isNotEmpty && currentDrag != null) {
      final tipHalo =
          Paint()
            ..color = lineColor.withValues(alpha: 0.24)
            ..style = PaintingStyle.fill;
      final tipCore =
          Paint()
            ..color = Colors.white.withValues(alpha: 0.92)
            ..style = PaintingStyle.fill;
      canvas.drawCircle(currentDrag!, 12.0, tipHalo);
      canvas.drawCircle(currentDrag!, 4.5, tipCore);
    }
  }

  @override
  bool shouldRepaint(covariant PathPainter oldDelegate) =>
      !listEquals(oldDelegate.points, points) ||
      oldDelegate.currentDrag != currentDrag ||
      oldDelegate.retractProgress != retractProgress ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.dotBorderColor != dotBorderColor;
}
