import 'dart:math' as math;

import 'package:english_connect/core/enums/holiday_effect_mode.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Lightweight 60fps seasonal & holiday ambient particle overlay powered by a
/// single [CustomPainter] inside a [RepaintBoundary] + [IgnorePointer].
///
/// Automatically pauses when [enabled] is false or when the resolved holiday
/// is [HolidayEffectMode.off], keeping GPU/battery overhead near zero.
class HolidayEffectOverlay extends StatefulWidget {
  final HolidayEffectMode mode;
  final bool enabled;
  final bool showTopGarland;
  final DateTime? referenceDate;

  const HolidayEffectOverlay({
    super.key,
    required this.mode,
    this.enabled = true,
    this.showTopGarland = true,
    this.referenceDate,
  });

  @override
  State<HolidayEffectOverlay> createState() => _HolidayEffectOverlayState();
}

class _HolidayEffectOverlayState extends State<HolidayEffectOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_HolidayParticle> _particles;

  HolidayEffectMode get _effective =>
      widget.mode.resolveEffective(widget.referenceDate);

  bool get _shouldAnimate =>
      widget.enabled && _effective != HolidayEffectMode.off;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
    _particles = _generateParticles(kIsWeb ? 22 : 34);
    if (_shouldAnimate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant HolidayEffectOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static List<_HolidayParticle> _generateParticles(int count) {
    final rng = math.Random(20261223);
    return List.generate(count, (i) {
      return _HolidayParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        speed: 0.35 + rng.nextDouble() * 0.75,
        size: 0.55 + rng.nextDouble() * 0.95,
        phase: rng.nextDouble() * math.pi * 2,
        sway: 0.012 + rng.nextDouble() * 0.032,
        spin: (rng.nextBool() ? 1 : -1) * (0.6 + rng.nextDouble() * 1.4),
        variant: i % 4,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = _effective;
    if (!widget.enabled || active == HolidayEffectMode.off) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder:
              (_, __) => CustomPaint(
                size: Size.infinite,
                painter: _HolidayEffectPainter(
                  mode: active,
                  progress: _controller.value,
                  particles: _particles,
                  showTopGarland: widget.showTopGarland,
                ),
              ),
        ),
      ),
    );
  }
}

class _HolidayParticle {
  final double x;
  final double y;
  final double speed;
  final double size;
  final double phase;
  final double sway;
  final double spin;
  final int variant;

  const _HolidayParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.phase,
    required this.sway,
    required this.spin,
    required this.variant,
  });
}

class _HolidayEffectPainter extends CustomPainter {
  final HolidayEffectMode mode;
  final double progress;
  final List<_HolidayParticle> particles;
  final bool showTopGarland;

  const _HolidayEffectPainter({
    required this.mode,
    required this.progress,
    required this.particles,
    required this.showTopGarland,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    switch (mode) {
      case HolidayEffectMode.christmas:
        _paintChristmas(canvas, size);
        break;
      case HolidayEffectMode.lunarNewYear:
        _paintLunarNewYear(canvas, size);
        break;
      case HolidayEffectMode.newYear:
        _paintNewYear(canvas, size);
        break;
      case HolidayEffectMode.valentine:
        _paintValentine(canvas, size);
        break;
      case HolidayEffectMode.midAutumn:
        _paintMidAutumn(canvas, size);
        break;
      case HolidayEffectMode.halloween:
        _paintHalloween(canvas, size);
        break;
      case HolidayEffectMode.auto:
      case HolidayEffectMode.off:
        break;
    }
  }

  void _paintChristmas(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    if (showTopGarland) {
      _paintFairyGarland(canvas, size, t);
    }

    final crystalPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
    final bokehPaint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final yNorm = (p.y + progress * p.speed) % 1.08 - 0.04;
      final xNorm =
          (p.x + math.sin(t * p.speed + p.phase) * p.sway) % 1.0;
      final cx = (xNorm < 0 ? xNorm + 1.0 : xNorm) * size.width;
      final cy = yNorm * size.height;
      final r = 2.6 + p.size * 4.4;
      final alpha = (0.40 + 0.45 * (0.5 + 0.5 * math.sin(t * 2 + p.phase)))
          .clamp(0.2, 0.9);

      if (p.variant == 0) {
        // Crystalline 6-arm snowflake
        crystalPaint
          ..color = Colors.white.withValues(alpha: alpha)
          ..strokeWidth = 1.2;
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(t * p.spin * 0.4 + p.phase);
        for (int a = 0; a < 3; a++) {
          final ang = a * math.pi / 3;
          final dx = math.cos(ang) * r;
          final dy = math.sin(ang) * r;
          canvas.drawLine(Offset(-dx, -dy), Offset(dx, dy), crystalPaint);
        }
        canvas.restore();
      } else {
        // Soft snow dot with faint outer glow
        bokehPaint.color = Colors.white.withValues(alpha: alpha * 0.25);
        canvas.drawCircle(Offset(cx, cy), r * 0.95, bokehPaint);
        bokehPaint.color = Colors.white.withValues(alpha: alpha * 0.85);
        canvas.drawCircle(Offset(cx, cy), r * 0.45, bokehPaint);
      }
    }
  }

  void _paintFairyGarland(Canvas canvas, Size size, double t) {
    final wirePaint =
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
    final path = Path();
    const segments = 3;
    final segW = size.width / segments;
    for (int s = 0; s < segments; s++) {
      final startX = s * segW;
      final midX = startX + segW * 0.5;
      final endX = startX + segW;
      if (s == 0) {
        path.moveTo(startX, 4);
      }
      path.quadraticBezierTo(midX, 26, endX, 4);
    }
    canvas.drawPath(path, wirePaint);

    const bulbColors = [
      Color(0xFFFFD54F),
      Color(0xFFFF5252),
      Color(0xFF4ADE80),
      Color(0xFF38BDF8),
    ];
    final bulbCount = (size.width / 34).round().clamp(8, 20);
    final glowPaint = Paint()..style = PaintingStyle.fill;

    for (int i = 1; i < bulbCount; i++) {
      final u = i / bulbCount;
      final x = u * size.width;
      final segPos = (u * segments) % 1.0;
      final sag = 4 * segPos * (1 - segPos);
      final y = 6 + sag * 16;
      final twinkle = 0.55 + 0.45 * math.sin(t * 3 + i * 1.15);
      final c = bulbColors[i % bulbColors.length];

      glowPaint.color = c.withValues(alpha: 0.26 * twinkle);
      canvas.drawCircle(Offset(x, y), 7.5, glowPaint);
      glowPaint.color = c.withValues(alpha: 0.92 * twinkle);
      canvas.drawCircle(Offset(x, y), 2.8, glowPaint);
    }
  }

  void _paintLunarNewYear(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final fill = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final yNorm = (p.y + progress * p.speed * 0.85) % 1.1 - 0.05;
      final xNorm =
          (p.x + progress * 0.14 + math.sin(t * p.speed + p.phase) * p.sway * 1.4) %
          1.0;
      final cx = xNorm * size.width;
      final cy = yNorm * size.height;
      final r = 4.0 + p.size * 4.2;
      final isApricot = p.variant == 0 || p.variant == 2; // Hoa mai vàng / Hoa đào hồng
      final petalColor =
          isApricot ? const Color(0xFFFACC15) : const Color(0xFFFF85B3);

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(t * p.spin * 0.65 + p.phase);

      if (p.variant == 3) {
        // Golden spring shimmer dot
        fill.color = const Color(0xFFFDE047).withValues(alpha: 0.65);
        canvas.drawCircle(Offset.zero, r * 0.35, fill);
      } else {
        // 5-petal blossom or drifting petal
        fill.color = petalColor.withValues(alpha: 0.82);
        for (int k = 0; k < 5; k++) {
          final a = (math.pi * 2 * k) / 5;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(math.cos(a) * r * 0.45, math.sin(a) * r * 0.45),
              width: r * 0.68,
              height: r * 0.46,
            ),
            fill,
          );
        }
        fill.color =
            isApricot ? const Color(0xFFEA580C) : const Color(0xFFFFD54F);
        canvas.drawCircle(Offset.zero, r * 0.22, fill);
      }
      canvas.restore();
    }
  }

  void _paintNewYear(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final rayPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
    final dotPaint = Paint()..style = PaintingStyle.fill;

    // 3 repeating golden/cyan/coral firework bursts in upper sky
    const burstDefs = [
      (0.22, 0.20, Color(0xFFF6C453), 0.0),
      (0.76, 0.17, Color(0xFF38BDF8), 0.33),
      (0.50, 0.28, Color(0xFFFF7B72), 0.66),
    ];
    for (final b in burstDefs) {
      final cycle = (progress * 3.0 + b.$4) % 1.0;
      final fade = (1.0 - cycle).clamp(0.0, 1.0);
      final radius = 14.0 + Curves.easeOut.transform(cycle) * 52.0;
      final center = Offset(size.width * b.$1, size.height * b.$2);
      rayPaint
        ..color = b.$3.withValues(alpha: fade * 0.72)
        ..strokeWidth = 1.6;
      for (int i = 0; i < 10; i++) {
        final ang = (math.pi * 2 * i) / 10;
        final inner = Offset(
          center.dx + math.cos(ang) * radius * 0.42,
          center.dy + math.sin(ang) * radius * 0.42,
        );
        final outer = Offset(
          center.dx + math.cos(ang) * radius,
          center.dy + math.sin(ang) * radius,
        );
        canvas.drawLine(inner, outer, rayPaint);
      }
    }

    // Falling shimmering gold & white star confetti
    const starColors = [
      Color(0xFFFDE047),
      Color(0xFFFFFFFF),
      Color(0xFF38BDF8),
      Color(0xFFF472B6),
    ];
    for (final p in particles) {
      final yNorm = (p.y + progress * p.speed * 0.9) % 1.08 - 0.04;
      final xNorm = (p.x + math.sin(t + p.phase) * p.sway) % 1.0;
      final cx = (xNorm < 0 ? xNorm + 1.0 : xNorm) * size.width;
      final cy = yNorm * size.height;
      final twinkle = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(t * 4 + p.phase));
      final r = 2.0 + p.size * 2.8;
      dotPaint.color = starColors[p.variant].withValues(alpha: 0.85 * twinkle);
      canvas.drawCircle(Offset(cx, cy), r, dotPaint);
    }
  }

  void _paintValentine(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final fill = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      // Float gently upward
      final yNorm = 1.06 - ((p.y + progress * p.speed * 0.75) % 1.12);
      final xNorm = (p.x + math.sin(t * p.speed + p.phase) * p.sway) % 1.0;
      final cx = (xNorm < 0 ? xNorm + 1.0 : xNorm) * size.width;
      final cy = yNorm * size.height;
      final r = 4.2 + p.size * 4.5;
      final colors = const [
        Color(0xFFFF6B9D),
        Color(0xFFFF8FAB),
        Color(0xFFFB7185),
        Color(0xFFFDE047),
      ];
      fill.color = colors[p.variant].withValues(alpha: 0.65);

      if (p.variant == 3) {
        canvas.drawCircle(Offset(cx, cy), r * 0.35, fill);
      } else {
        final path = Path()
          ..moveTo(cx, cy + r * 0.45)
          ..cubicTo(
            cx - r * 1.15,
            cy - r * 0.25,
            cx - r * 0.55,
            cy - r * 1.15,
            cx,
            cy - r * 0.42,
          )
          ..cubicTo(
            cx + r * 0.55,
            cy - r * 1.15,
            cx + r * 1.15,
            cy - r * 0.25,
            cx,
            cy + r * 0.45,
          );
        canvas.drawPath(path, fill);
      }
    }
  }

  void _paintMidAutumn(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final fill = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      // Warm sky lanterns drift upward
      final yNorm = 1.08 - ((p.y + progress * p.speed * 0.55) % 1.16);
      final xNorm = (p.x + math.sin(t * 0.8 + p.phase) * p.sway) % 1.0;
      final cx = (xNorm < 0 ? xNorm + 1.0 : xNorm) * size.width;
      final cy = yNorm * size.height;
      final flicker = 0.78 + 0.22 * math.sin(t * 4 + p.phase);

      if (p.variant == 0 || p.variant == 1) {
        final w = 7.0 + p.size * 5.5;
        final h = w * 1.28;
        // Outer amber halo
        fill.color = const Color(0xFFF59E0B).withValues(alpha: 0.22 * flicker);
        canvas.drawCircle(Offset(cx, cy), h * 0.95, fill);
        // Lantern body
        fill.color = const Color(0xFFFFB74D).withValues(alpha: 0.82 * flicker);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
            Radius.circular(w * 0.35),
          ),
          fill,
        );
        // Inner flame core
        fill.color = const Color(0xFFFFF7D6).withValues(alpha: 0.92 * flicker);
        canvas.drawCircle(Offset(cx, cy + h * 0.18), w * 0.22, fill);
      } else {
        // Twinkling moonlit star
        fill.color = const Color(0xFFFEF08A).withValues(alpha: 0.65 * flicker);
        canvas.drawCircle(Offset(cx, cy), 1.6 + p.size * 1.4, fill);
      }
    }
  }

  void _paintHalloween(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final fill = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final yNorm = 1.06 - ((p.y + progress * p.speed * 0.65) % 1.12);
      final xNorm = (p.x + math.sin(t * 1.2 + p.phase) * p.sway * 1.5) % 1.0;
      final cx = (xNorm < 0 ? xNorm + 1.0 : xNorm) * size.width;
      final cy = yNorm * size.height;
      final r = 4.0 + p.size * 4.5;

      if (p.variant == 0) {
        // Playful fluttering bat silhouette
        final flap = math.sin(t * 7 + p.phase) * r * 0.35;
        fill.color = const Color(0xFF1E1B4B).withValues(alpha: 0.65);
        final path = Path()
          ..moveTo(cx, cy)
          ..quadraticBezierTo(cx - r * 0.6, cy - r * 0.6 + flap, cx - r * 1.2, cy + flap)
          ..quadraticBezierTo(cx - r * 0.5, cy + r * 0.2, cx, cy + r * 0.3)
          ..quadraticBezierTo(cx + r * 0.5, cy + r * 0.2, cx + r * 1.2, cy + flap)
          ..quadraticBezierTo(cx + r * 0.6, cy - r * 0.6 + flap, cx, cy);
        canvas.drawPath(path, fill);
      } else {
        // Mystic pumpkin-amber & violet glowing embers
        final isAmber = p.variant == 1 || p.variant == 2;
        final color =
            isAmber ? const Color(0xFFF97316) : const Color(0xFFA855F7);
        fill.color = color.withValues(alpha: 0.25);
        canvas.drawCircle(Offset(cx, cy), r * 0.9, fill);
        fill.color = color.withValues(alpha: 0.78);
        canvas.drawCircle(Offset(cx, cy), r * 0.38, fill);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HolidayEffectPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.mode != mode ||
      oldDelegate.showTopGarland != showTopGarland;
}
