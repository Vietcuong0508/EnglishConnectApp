import 'dart:ui';

import 'package:english_connect/core/core.dart';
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
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final glassOn =
        context.select<GameSettingsService, bool>(
          (s) => s.liquidGlassEnabled,
        );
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
                    Colors.white.withValues(alpha: 0.48),
                    baseTint.withValues(alpha: 0.34),
                    baseTint.withValues(alpha: 0.22),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.64),
                  width: 1.4,
                ),
              )
              : BoxDecoration(
                shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: isCircle ? null : radius,
                color: baseTint.withValues(alpha: 0.94),
                border: Border.all(
                  color: theme.borderColor.withValues(alpha: 0.55),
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
      content = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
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
              color: Colors.white.withValues(alpha: 0.14),
              blurRadius: 1,
              spreadRadius: 0.5,
            ),
        ],
      ),
      child: RepaintBoundary(child: clipped),
    );
  }
}
