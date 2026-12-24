import 'dart:math' as math;
import 'dart:ui';

import 'package:english_connect/core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Builds a 4×5 color filter matrix that boosts backdrop saturation & subtle
/// optical luminance so refracted colors behind Liquid Glass stay jewel-like
/// and vivid instead of turning flat or muddy gray when blurred.
List<double> _vibranceMatrix({required double saturation, required double lift}) {
  const rw = 0.2126;
  const gw = 0.7152;
  const bw = 0.0722;
  final inv = 1.0 - saturation;
  final r = inv * rw;
  final g = inv * gw;
  final b = inv * bw;
  return <double>[
    r + saturation, g, b, 0, lift,
    r, g + saturation, b, 0, lift,
    r, g, b + saturation, 0, lift,
    0, 0, 0, 1, 0,
  ];
}

/// Reusable optical Liquid Glass surface featuring 7 physical depth layers:
/// 1. Multi-depth contact + ambient elevation shadows & caustic under-glow
/// 2. Vibrance-boosted backdrop refraction (`ImageFilter.compose`)
/// 3. Crystal-clear optical body with Fresnel perimeter absorption
/// 4. Curved meniscus specular dome & lower internal caustic bounce
/// 5. Recessed inner depth shadow (3D glass thickness bevel)
/// 6. Razor-crisp inner top-left specular catchlight lip
/// 7. Anisotropic directional rim with subtle prismatic chromatic dispersion
///
/// Gracefully switches to a clean solid card when the user turns off
/// `GameSettingsService.liquidGlassEnabled` in Settings.
class LiquidGlassSurface extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BoxConstraints? constraints;
  final double? width;
  final double? height;
  final bool isCircle;
  final bool enableBackdropBlur;
  final Color? tintColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  /// Controls optical curvature, shadow depth & specular intensity (default `1.0`).
  /// Hero orbs & floating docks can pass `1.15`–`1.30` for extra sculptural volume.
  final double depth;

  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 18,
    this.padding,
    this.margin,
    this.constraints,
    this.width,
    this.height,
    this.isCircle = false,
    this.enableBackdropBlur = true,
    this.tintColor,
    this.borderColor,
    this.onTap,
    this.depth = 1.0,
  });

  /// Reads `liquidGlassEnabled` reactively when Provider is present, falling back
  /// safely to [GameSettingsService.instance] in standalone widget tests.
  static bool isEnabled(BuildContext context) {
    try {
      return context.select<GameSettingsService, bool>(
        (s) => s.liquidGlassEnabled,
      );
    } catch (_) {
      return GameSettingsService.instance.liquidGlassEnabled;
    }
  }

  /// Lightweight optical Liquid Glass [Decoration] for scrolling lists, game
  /// option cards, and HUD pills without stacking excessive [BackdropFilter] passes.
  /// Paints multi-depth elevation shadows, curved top meniscus sheen, recessed
  /// 3D inner bevel thickness, and an anisotropic prismatic rim in one GPU pass.
  static Decoration decoration(
    BuildContext context,
    ThemeColors theme, {
    double borderRadius = 20,
    Color? tintColor,
    Color? borderColor,
    double borderWidth = 1.4,
    bool strong = false,
  }) {
    final glassOn = isEnabled(context);
    final baseTint = tintColor ?? theme.cardColor;
    final radius = BorderRadius.circular(borderRadius);

    if (!glassOn) {
      return BoxDecoration(
        color: baseTint.withValues(alpha: 0.94),
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? theme.borderColor.withValues(alpha: 0.50),
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.22),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      );
    }

    return _OpticalLiquidGlassDecoration(
      borderRadius: borderRadius,
      baseTint: baseTint,
      accentColor: theme.iconColor,
      borderColor: borderColor,
      borderWidth: borderWidth,
      strong: strong,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final glassOn = isEnabled(context);
    final baseTint = tintColor ?? theme.cardColor;
    final isDarkGlass = baseTint.computeLuminance() < 0.35;
    final effectiveDepth = depth.clamp(0.7, 1.5);
    final radius = BorderRadius.circular(isCircle ? 999 : borderRadius);

    Widget inner = Container(
      width: width,
      height: height,
      constraints: constraints,
      padding: padding,
      decoration:
          glassOn
              ? null
              : BoxDecoration(
                shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: isCircle ? null : radius,
                color: baseTint.withValues(alpha: 0.94),
                border: Border.all(
                  color:
                      borderColor ?? theme.borderColor.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
      child: child,
    );

    if (onTap != null) {
      inner = Material(
        type: MaterialType.transparency,
        child: InkWell(
          splashColor: Colors.white.withValues(alpha: 0.24),
          highlightColor: Colors.white.withValues(alpha: 0.12),
          customBorder:
              isCircle
                  ? const CircleBorder()
                  : RoundedRectangleBorder(borderRadius: radius),
          onTap: onTap,
          child: inner,
        ),
      );
    }

    Widget content = inner;

    if (glassOn) {
      // Paint optical glass depth (crystal body, Fresnel absorption, meniscus
      // specular dome, caustic bounce) behind the child, and razor-sharp 3D
      // inner bevel + anisotropic prismatic rim in foregroundPainter.
      content = CustomPaint(
        painter: _LiquidGlassBodyPainter(
          isCircle: isCircle,
          borderRadius: borderRadius,
          baseTint: baseTint,
          accentColor: theme.iconColor,
          isDarkGlass: isDarkGlass,
          hasBackdropBlur: enableBackdropBlur,
          depth: effectiveDepth,
        ),
        foregroundPainter: _LiquidGlassRimPainter(
          isCircle: isCircle,
          borderRadius: borderRadius,
          baseTint: baseTint,
          borderColor: borderColor,
          isDarkGlass: isDarkGlass,
          depth: effectiveDepth,
        ),
        child: inner,
      );
    }

    if (glassOn && enableBackdropBlur) {
      // Combine clamped Gaussian blur with subtle saturation & luminance boost
      // (similar to iOS / visionOS Liquid Glass) so refracted backdrop colors
      // stay luminous and crisp right up to the curved glass boundary.
      final effectiveSigma = kIsWeb ? blurSigma.clamp(0.0, 10.5) : blurSigma;
      final blurFilter = ImageFilter.blur(
        sigmaX: effectiveSigma,
        sigmaY: effectiveSigma,
        tileMode: TileMode.clamp,
      );
      final vibranceFilter = ColorFilter.matrix(
        _vibranceMatrix(
          saturation: isDarkGlass ? 1.24 : 1.32,
          lift: isDarkGlass ? -8.0 : 10.0,
        ),
      );
      content = BackdropFilter(
        filter: ImageFilter.compose(outer: blurFilter, inner: vibranceFilter),
        child: content,
      );
    }

    final clipped =
        isCircle
            ? ClipOval(child: content)
            : ClipRRect(borderRadius: radius, child: content);

    final causticGlowColor = borderColor ?? baseTint;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : radius,
        boxShadow:
            glassOn
                ? [
                  // 1. Tight contact shadow directly beneath the floating lens
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDarkGlass ? 0.34 : 0.18,
                    ),
                    blurRadius: 6 * effectiveDepth,
                    offset: Offset(0, 3 * effectiveDepth),
                    spreadRadius: -1,
                  ),
                  // 2. Deep atmospheric elevation shadow for true 3D height
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDarkGlass ? 0.42 : 0.24,
                    ),
                    blurRadius: 28 * effectiveDepth,
                    offset: Offset(0, 14 * effectiveDepth),
                    spreadRadius: -4,
                  ),
                  // 3. Refracted caustic light spill passing through the glass
                  BoxShadow(
                    color: causticGlowColor.withValues(
                      alpha: isDarkGlass ? 0.22 : 0.20,
                    ),
                    blurRadius: 18 * effectiveDepth,
                    offset: Offset(0, 7 * effectiveDepth),
                    spreadRadius: -2,
                  ),
                ]
                : [
                  BoxShadow(
                    color: theme.shadowColor.withValues(alpha: 0.26),
                    blurRadius: 10,
                    offset: const Offset(0, 6),
                  ),
                ],
      ),
      child: RepaintBoundary(child: clipped),
    );
  }
}

/// Paints the interior optical volume of the Liquid Glass lens behind the child:
/// crystal translucent core, Fresnel perimeter thickness shading, curved upper
/// meniscus specular dome, circular dewdrop catchlight, and lower caustic bounce.
class _LiquidGlassBodyPainter extends CustomPainter {
  final bool isCircle;
  final double borderRadius;
  final Color baseTint;
  final Color accentColor;
  final bool isDarkGlass;
  final bool hasBackdropBlur;
  final double depth;

  const _LiquidGlassBodyPainter({
    required this.isCircle,
    required this.borderRadius,
    required this.baseTint,
    required this.accentColor,
    required this.isDarkGlass,
    required this.hasBackdropBlur,
    required this.depth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final minDim = math.min(size.width, size.height);
    final effectiveRadius =
        isCircle ? minDim / 2 : borderRadius.clamp(0.0, minDim / 2);

    // 1. Optical crystal body (clearer center when backdrop blur is active,
    //    slightly denser frost for lightweight non-blurred cards so text stays crisp)
    final unblurredLift = hasBackdropBlur ? 0.0 : 0.16;
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors:
            isDarkGlass
                ? [
                  Colors.white.withValues(alpha: 0.14 + unblurredLift * 0.4),
                  baseTint.withValues(alpha: 0.40 + unblurredLift),
                  Color.lerp(baseTint, Colors.black, 0.34)!
                      .withValues(alpha: 0.56 + unblurredLift * 0.8),
                ]
                : [
                  Colors.white.withValues(alpha: 0.34 + unblurredLift),
                  baseTint.withValues(alpha: 0.20 + unblurredLift),
                  Color.lerp(baseTint, Colors.black, 0.14)!
                      .withValues(alpha: 0.28 + unblurredLift * 0.85),
                ],
        stops: const [0.0, 0.46, 1.0],
      ).createShader(rect);

    if (isCircle) {
      canvas.drawOval(rect, bodyPaint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(effectiveRadius)),
        bodyPaint,
      );
    }

    // 2. Fresnel edge absorption (thick glass darkens subtly around its outer rim)
    final fresnelPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.08, -0.18),
        radius: 0.92,
        colors: [
          Colors.transparent,
          Colors.transparent,
          Colors.black.withValues(alpha: isDarkGlass ? 0.24 : 0.11 * depth),
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(rect);

    if (isCircle) {
      canvas.drawOval(rect, fresnelPaint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(effectiveRadius)),
        fresnelPaint,
      );
    }

    // 3. Curved Liquid Meniscus / Top Specular Dome
    if (isCircle) {
      // Sculpted spherical upper dome
      final domeRect = Rect.fromLTWH(
        size.width * 0.11,
        size.height * 0.045,
        size.width * 0.78,
        size.height * 0.46,
      );
      final domePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(
              alpha: (isDarkGlass ? 0.42 : 0.68) * depth.clamp(0.85, 1.15),
            ),
            Colors.white.withValues(alpha: isDarkGlass ? 0.12 : 0.22),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(domeRect);
      canvas.drawOval(domeRect, domePaint);

      // Crisp upper-left crescent catchlight + tiny specular droplet dot
      final arcRect = rect.deflate(minDim * 0.085);
      final crescentPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (minDim * 0.042).clamp(1.6, 4.2)
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.topRight,
          colors: [
            Colors.white.withValues(alpha: isDarkGlass ? 0.78 : 0.94),
            Colors.white.withValues(alpha: 0.20),
          ],
        ).createShader(arcRect);
      canvas.drawArc(arcRect, -math.pi * 0.76, math.pi * 0.34, false, crescentPaint);

      // Tiny crisp catchlight dot at 9:45 o'clock
      final dotRadius = (minDim * 0.022).clamp(1.2, 2.6);
      final dotAngle = -math.pi * 0.86;
      final dotCenter = Offset(
        size.width / 2 + math.cos(dotAngle) * (arcRect.width / 2),
        size.height / 2 + math.sin(dotAngle) * (arcRect.height / 2),
      );
      canvas.drawCircle(
        dotCenter,
        dotRadius,
        Paint()..color = Colors.white.withValues(alpha: isDarkGlass ? 0.72 : 0.90),
      );

      // Lower internal caustic exit glow (light refracted through convex sphere)
      final causticRect = Rect.fromLTWH(
        size.width * 0.16,
        size.height * 0.62,
        size.width * 0.68,
        size.height * 0.33,
      );
      final causticColor = Color.lerp(Colors.white, accentColor, 0.22)!;
      final causticPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.12, 0.65),
          radius: 0.78,
          colors: [
            causticColor.withValues(alpha: isDarkGlass ? 0.28 : 0.42),
            causticColor.withValues(alpha: 0.0),
          ],
        ).createShader(causticRect);
      canvas.drawOval(causticRect, causticPaint);
    } else {
      // Sculpted curved meniscus sheen across the upper half of pills/cards/docks
      final domeHeight = (size.height * 0.48).clamp(16.0, 88.0);
      final domePath = Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, domeHeight * 0.78)
        ..quadraticBezierTo(
          size.width * 0.5,
          domeHeight * 1.18,
          0,
          domeHeight * 0.84,
        )
        ..close();

      final domeRect = Rect.fromLTWH(0, 0, size.width, domeHeight * 1.18);
      final domePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(
              alpha: (isDarkGlass ? 0.28 : 0.52) * depth.clamp(0.85, 1.15),
            ),
            Colors.white.withValues(alpha: isDarkGlass ? 0.07 : 0.14),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(domeRect);
      canvas.drawPath(domePath, domePaint);

      // Lower internal caustic reflection along the bottom inner wall
      final lowerHeight = (size.height * 0.28).clamp(10.0, 44.0);
      final lowerRect = Rect.fromLTWH(
        0,
        size.height - lowerHeight,
        size.width,
        lowerHeight,
      );
      final lowerColor = Color.lerp(Colors.white, accentColor, 0.18)!;
      final lowerPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            lowerColor.withValues(alpha: isDarkGlass ? 0.18 : 0.28),
            lowerColor.withValues(alpha: 0.0),
          ],
        ).createShader(lowerRect);
      canvas.drawRect(lowerRect, lowerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassBodyPainter oldDelegate) {
    return oldDelegate.isCircle != isCircle ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.baseTint != baseTint ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isDarkGlass != isDarkGlass ||
        oldDelegate.hasBackdropBlur != hasBackdropBlur ||
        oldDelegate.depth != depth;
  }
}

/// Paints the 3D beveled perimeter & refractive optical rim on top of the
/// clipped surface: recessed dark inner thickness shadow, crisp inner top-left
/// specular lip, and directional anisotropic rim with subtle prismatic sheen.
class _LiquidGlassRimPainter extends CustomPainter {
  final bool isCircle;
  final double borderRadius;
  final Color baseTint;
  final Color? borderColor;
  final bool isDarkGlass;
  final double depth;

  const _LiquidGlassRimPainter({
    required this.isCircle,
    required this.borderRadius,
    required this.baseTint,
    required this.borderColor,
    required this.isDarkGlass,
    required this.depth,
  });

  void _strokeShape(Canvas canvas, Rect rect, double radius, Paint paint) {
    if (isCircle) {
      canvas.drawOval(rect, paint);
    } else {
      final minDim = math.min(rect.width, rect.height);
      final r = radius.clamp(0.0, minDim / 2);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final minDim = math.min(size.width, size.height);
    final effectiveRadius =
        isCircle ? minDim / 2 : borderRadius.clamp(0.0, minDim / 2);

    // 1. Recessed inner dark depth groove (creates physical ~3mm glass wall)
    final innerGrooveRect = rect.deflate(2.2);
    if (innerGrooveRect.width > 4 && innerGrooveRect.height > 4) {
      final grooveTone = Color.lerp(Colors.black, baseTint, 0.32)!;
      final groovePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * depth.clamp(0.85, 1.2)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.transparent,
            grooveTone.withValues(alpha: isDarkGlass ? 0.14 : 0.04),
            grooveTone.withValues(alpha: isDarkGlass ? 0.42 : 0.16),
          ],
          stops: const [0.0, 0.54, 1.0],
        ).createShader(innerGrooveRect);
      _strokeShape(
        canvas,
        innerGrooveRect,
        math.max(0.0, effectiveRadius - 2.2),
        groovePaint,
      );
    }

    // 2. Crisp inner specular catchlight lip (inset top-left glass bevel)
    final innerLipRect = rect.deflate(1.5);
    if (innerLipRect.width > 4 && innerLipRect.height > 4) {
      final lipPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: isDarkGlass ? 0.58 : 0.88),
            Colors.white.withValues(alpha: 0.16),
            Colors.transparent,
            Colors.white.withValues(alpha: isDarkGlass ? 0.20 : 0.32),
          ],
          stops: const [0.0, 0.34, 0.68, 1.0],
        ).createShader(innerLipRect);
      _strokeShape(
        canvas,
        innerLipRect,
        math.max(0.0, effectiveRadius - 1.5),
        lipPaint,
      );
    }

    // 3. Outer Anisotropic Specular + Subtle Prismatic Dispersion Rim
    final outerRimRect = rect.deflate(0.85);
    final customTint = borderColor;
    final brightPeak =
        customTint != null
            ? Color.lerp(customTint, Colors.white, 0.72)!
            : Colors.white.withValues(alpha: isDarkGlass ? 0.82 : 0.98);
    final cyanRefraction =
        customTint != null
            ? customTint.withValues(alpha: 0.68)
            : const Color(0xFFB0F2FF).withValues(alpha: isDarkGlass ? 0.44 : 0.60);
    final shadowSide =
        customTint != null
            ? Color.lerp(customTint, Colors.black, 0.35)!.withValues(alpha: 0.38)
            : Colors.black.withValues(alpha: isDarkGlass ? 0.36 : 0.16);
    final warmBounce =
        customTint != null
            ? Color.lerp(customTint, Colors.white, 0.48)!.withValues(alpha: 0.74)
            : const Color(0xFFFFF3D4).withValues(alpha: isDarkGlass ? 0.48 : 0.70);
    final violetRefraction =
        customTint != null
            ? customTint.withValues(alpha: 0.55)
            : const Color(0xFFDCC4FF).withValues(alpha: isDarkGlass ? 0.38 : 0.50);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: const GradientRotation(-math.pi * 0.75),
        colors: [
          brightPeak,        // Top-left direct specular catch
          cyanRefraction,    // Top-right cool prismatic dispersion
          shadowSide,        // Right shadow contrast edge
          warmBounce,        // Bottom-right caustic light exit
          violetRefraction,  // Bottom-left lavender dispersion
          brightPeak,        // Seamless wrap back to top-left
        ],
        stops: const [0.0, 0.24, 0.44, 0.64, 0.82, 1.0],
      ).createShader(outerRimRect);

    _strokeShape(
      canvas,
      outerRimRect,
      math.max(0.0, effectiveRadius - 0.85),
      rimPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) {
    return oldDelegate.isCircle != isCircle ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.baseTint != baseTint ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.isDarkGlass != isDarkGlass ||
        oldDelegate.depth != depth;
  }
}

/// Custom lightweight [Decoration] powering [LiquidGlassSurface.decoration].
/// Renders layered floating shadows, crystal depth body, curved top meniscus,
/// recessed inner glass wall thickness, and anisotropic prismatic rim lighting
/// on any [Container] or [DecoratedBox] without extra [BackdropFilter] passes.
class _OpticalLiquidGlassDecoration extends Decoration {
  final double borderRadius;
  final Color baseTint;
  final Color accentColor;
  final Color? borderColor;
  final double borderWidth;
  final bool strong;

  const _OpticalLiquidGlassDecoration({
    required this.borderRadius,
    required this.baseTint,
    required this.accentColor,
    required this.borderColor,
    required this.borderWidth,
    required this.strong,
  });

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _OpticalLiquidGlassBoxPainter(this);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _OpticalLiquidGlassDecoration &&
        other.borderRadius == borderRadius &&
        other.baseTint == baseTint &&
        other.accentColor == accentColor &&
        other.borderColor == borderColor &&
        other.borderWidth == borderWidth &&
        other.strong == strong;
  }

  @override
  int get hashCode => Object.hash(
    borderRadius,
    baseTint,
    accentColor,
    borderColor,
    borderWidth,
    strong,
  );
}

class _OpticalLiquidGlassBoxPainter extends BoxPainter {
  final _OpticalLiquidGlassDecoration d;

  _OpticalLiquidGlassBoxPainter(this.d);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;

    final rect = offset & size;
    final minDim = math.min(size.width, size.height);
    final effectiveRadius = d.borderRadius.clamp(0.0, minDim / 2);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(effectiveRadius),
    );
    final isDarkGlass = d.baseTint.computeLuminance() < 0.35;

    // 1. Multi-depth elevation shadows (single crisp pass on Web for 60fps scrolling)
    if (kIsWeb) {
      final webShadow = Paint()
        ..color = Colors.black.withValues(alpha: isDarkGlass ? 0.34 : 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawRRect(rrect.shift(const Offset(0, 5)).deflate(1.5), webShadow);
    } else {
      final contactShadow = Paint()
        ..color = Colors.black.withValues(alpha: isDarkGlass ? 0.28 : 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawRRect(rrect.shift(const Offset(0, 2)).deflate(0.8), contactShadow);

      final ambientShadow = Paint()
        ..color = Colors.black.withValues(alpha: isDarkGlass ? 0.34 : 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawRRect(rrect.shift(const Offset(0, 8)).deflate(2.5), ambientShadow);

      final causticGlow = Paint()
        ..color = (d.borderColor ?? d.baseTint).withValues(
          alpha: isDarkGlass ? 0.18 : 0.14,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawRRect(rrect.shift(const Offset(0, 4)).deflate(1.5), causticGlow);
    }

    // 2. Clipped optical crystal body + curved meniscus + 3D inner bevel + prismatic rim
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.translate(offset.dx, offset.dy);

    final bodyPainter = _LiquidGlassBodyPainter(
      isCircle: false,
      borderRadius: effectiveRadius,
      baseTint: d.baseTint,
      accentColor: d.accentColor,
      isDarkGlass: isDarkGlass,
      hasBackdropBlur: false,
      depth: d.strong ? 1.12 : 0.96,
    );
    bodyPainter.paint(canvas, size);

    final rimPainter = _LiquidGlassRimPainter(
      isCircle: false,
      borderRadius: effectiveRadius,
      baseTint: d.baseTint,
      borderColor: d.borderColor,
      isDarkGlass: isDarkGlass,
      depth: d.strong ? 1.08 : 0.94,
    );
    rimPainter.paint(canvas, size);

    canvas.restore();
  }
}

