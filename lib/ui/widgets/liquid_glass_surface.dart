import 'dart:ui';

import 'package:english_connect/core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Reusable Liquid Glass (frosted translucent refraction) surface that
/// gracefully switches to a clean solid card when the user turns off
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

  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 14,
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

  /// Lightweight Liquid Glass [BoxDecoration] for scrolling lists, game option cards,
  /// and HUD pills without stacking excessive [BackdropFilter] passes.
  static BoxDecoration decoration(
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

    return BoxDecoration(
      borderRadius: radius,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: strong ? 0.62 : 0.48),
          baseTint.withValues(alpha: strong ? 0.56 : 0.42),
          baseTint.withValues(alpha: strong ? 0.36 : 0.26),
        ],
        stops: const [0.0, 0.48, 1.0],
      ),
      border: Border.all(
        color: borderColor ?? Colors.white.withValues(alpha: 0.68),
        width: borderWidth,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.12),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.18),
          blurRadius: 1,
          spreadRadius: 0.4,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final glassOn = isEnabled(context);
    final baseTint = tintColor ?? theme.cardColor;
    final radius = BorderRadius.circular(isCircle ? 999 : borderRadius);

    Widget content = Container(
      width: width,
      height: height,
      constraints: constraints,
      padding: padding,
      decoration:
          glassOn
              ? BoxDecoration(
                shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: isCircle ? null : radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.52),
                    baseTint.withValues(alpha: 0.38),
                    baseTint.withValues(alpha: 0.24),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
                border: Border.all(
                  color: borderColor ?? Colors.white.withValues(alpha: 0.68),
                  width: 1.4,
                ),
              )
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
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder:
              isCircle
                  ? const CircleBorder()
                  : RoundedRectangleBorder(borderRadius: radius),
          onTap: onTap,
          child: content,
        ),
      );
    }

    if (glassOn && enableBackdropBlur) {
      // On Flutter Web (CanvasKit), large Gaussian blur radii across multiple
      // surfaces can cause GPU frame spikes. Capping sigma keeps crisp frosted
      // refraction while cutting fragment shader work dramatically.
      final effectiveSigma = kIsWeb ? blurSigma.clamp(0.0, 6.5) : blurSigma;
      content = BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: effectiveSigma,
          sigmaY: effectiveSigma,
        ),
        child: content,
      );
    }

    final clipped =
        isCircle
            ? ClipOval(child: content)
            : ClipRRect(borderRadius: radius, child: content);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : radius,
        boxShadow: [
          BoxShadow(
            color:
                glassOn
                    ? Colors.black.withValues(alpha: 0.16)
                    : theme.shadowColor.withValues(alpha: 0.26),
            blurRadius: glassOn ? 20 : 10,
            offset: const Offset(0, 6),
          ),
          if (glassOn)
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.16),
              blurRadius: 1,
              spreadRadius: 0.5,
            ),
        ],
      ),
      child: RepaintBoundary(child: clipped),
    );
  }
}
