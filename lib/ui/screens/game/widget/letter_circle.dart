import 'dart:math';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';

extension LetterCircleWidget on GameScreenState {
  Widget letterCircleWidget(
    String letter,
    int index,
    int totalLetters,
    Offset center,
    double radius,
    double baseSize,
    double baseLetterSize, {
    required bool selected,
    required Animation<double> celebrationAnimation,
    required Animation<double> shakeAnimation,
    required GlobalKey keyWidget,
    required Color backgroundColor,
    required Color textColor,
  }) {
    final startAngle = -pi / 2;
    final angleStep = 2 * pi / totalLetters;
    final angle = startAngle + angleStep * index;

    final dx = center.dx + radius * cos(angle);
    final dy = center.dy + radius * sin(angle);

    // Size is already scaled by letter count in GameScreen._computeCircleMetrics;
    // clamp to ergonomic minimums so 9+ letter words stay easily tappable (>= 42dp).
    final double circleSize = max(42.0, baseSize);
    final double letterSize = max(18.0, baseLetterSize);

    // Elastic pop + glowing ring on selection, smoothly easing back on backtrack/cancel.
    final letterTile = AnimatedScale(
      scale: selected ? 1.12 : 1.0,
      duration: Duration(milliseconds: selected ? 170 : 210),
      curve: selected ? Curves.easeOutBack : Curves.easeOutCubic,
      child: AnimatedContainer(
        key: keyWidget,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: circleSize,
        height: circleSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color:
              selected
                  ? backgroundColor
                  : backgroundColor.withValues(alpha: 0.72),
          shape: BoxShape.circle,
          border: Border.all(
            color:
                selected
                    ? Colors.white.withValues(alpha: 0.92)
                    : Colors.white.withValues(alpha: 0.35),
            width: selected ? 2.6 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  selected
                      ? backgroundColor.withValues(alpha: 0.48)
                      : Colors.black.withValues(alpha: 0.18),
              spreadRadius: selected ? 4 : 1,
              blurRadius: selected ? 12 : 4,
              offset: Offset(0, selected ? 3 : 2),
            ),
          ],
        ),
        child: Text(
          letter.toUpperCase(),
          style: TextStyle(
            fontSize: letterSize,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: Listenable.merge([celebrationAnimation, shakeAnimation]),
      child: letterTile,
      builder: (context, child) {
        final scale = selected ? 1.0 + celebrationAnimation.value * 0.3 : 1.0;
        final shakeOffset =
            selected
                ? Offset(
                  shakeAnimation.value * sin(shakeAnimation.value * 2 * pi),
                  0,
                )
                : Offset.zero;

        return Positioned(
          left: dx - circleSize / 2 + shakeOffset.dx,
          top: dy - circleSize / 2 + shakeOffset.dy,
          child: Transform.scale(scale: scale, child: child),
        );
      },
    );
  }
}
