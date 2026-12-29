import 'dart:math' as math;

import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Describes a single spotlight step inside an interactive [CoachMarkOverlay] tour.
class CoachMarkStep {
  final GlobalKey targetKey;
  final String emoji;
  final String title;
  final String description;
  final bool isCircle;
  final double spotlightPadding;
  final Widget? visualDemo;
  final Color? accentColor;
  final Color? haloColor;

  const CoachMarkStep({
    required this.targetKey,
    required this.emoji,
    required this.title,
    required this.description,
    this.isCircle = false,
    this.spotlightPadding = 8,
    this.visualDemo,
    this.accentColor,
    this.haloColor,
  });
}

/// Interactive spotlight coach-mark walkthrough that glides smoothly from one
/// UI control to the next, illuminating the exact button while showing a
/// Liquid Glass explanation card and optional live animated gameplay demo.
class CoachMarkOverlay extends StatefulWidget {
  final List<CoachMarkStep> steps;
  final VoidCallback? onComplete;
  final Color? accentColor;
  final Color? haloColor;

  const CoachMarkOverlay({
    super.key,
    required this.steps,
    this.onComplete,
    this.accentColor,
    this.haloColor,
  });

  static Future<void> show(
    BuildContext context, {
    required List<CoachMarkStep> steps,
    VoidCallback? onComplete,
    Color? accentColor,
    Color? haloColor,
  }) async {
    if (steps.isEmpty) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'CoachMarkTour',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, __) {
        return CoachMarkOverlay(
          steps: steps,
          onComplete: onComplete,
          accentColor: accentColor,
          haloColor: haloColor,
        );
      },
      transitionBuilder: (_, animation, __, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  @override
  State<CoachMarkOverlay> createState() => _CoachMarkOverlayState();
}

class _CoachMarkOverlayState extends State<CoachMarkOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _glideController;

  int _index = 0;
  Rect? _fromRect;
  Rect? _toRect;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _glideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final rect = _measureStep(_index);
      setState(() {
        _fromRect = rect;
        _toRect = rect;
      });
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _glideController.dispose();
    super.dispose();
  }

  Rect? _measureStep(int stepIndex) {
    if (stepIndex < 0 || stepIndex >= widget.steps.length) return null;
    final step = widget.steps[stepIndex];
    final targetCtx = step.targetKey.currentContext;
    if (targetCtx == null) return null;
    final renderObj = targetCtx.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return null;
    final offset = renderObj.localToGlobal(Offset.zero);
    final raw = offset & renderObj.size;
    return raw.inflate(step.spotlightPadding);
  }

  void _goToStep(int nextIndex) {
    if (nextIndex < 0 || nextIndex >= widget.steps.length) return;
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    final currentRect = _interpolatedRect() ?? _toRect;
    final nextRect = _measureStep(nextIndex);
    setState(() {
      _index = nextIndex;
      _fromRect = currentRect ?? nextRect;
      _toRect = nextRect;
    });
    _glideController
      ..reset()
      ..forward();
  }

  void _next() {
    if (_index + 1 < widget.steps.length) {
      _goToStep(_index + 1);
    } else {
      _finish();
    }
  }

  void _prev() {
    if (_index > 0) {
      _goToStep(_index - 1);
    }
  }

  void _finish() {
    if (_closing || !mounted) return;
    _closing = true;
    widget.onComplete?.call();
    Navigator.of(context).pop();
  }

  Rect? _interpolatedRect() {
    if (_fromRect == null || _toRect == null) return _toRect;
    final t = Curves.easeOutCubic.transform(_glideController.value);
    return Rect.lerp(_fromRect, _toRect, t);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final step = widget.steps[_index];
    final isLast = _index == widget.steps.length - 1;
    final effectiveAccent =
        step.accentColor ?? widget.accentColor ?? theme.iconColor;
    final effectiveHalo =
        step.haloColor ?? widget.haloColor ?? const Color(0xFFFFD54F);

    final tooltipCard = _buildTooltipCard(
      context,
      theme,
      step,
      isLast,
      effectiveAccent,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: Listenable.merge([_pulseController, _glideController]),
          child: tooltipCard,
          builder: (context, cachedTooltip) {
            final targetRect = _interpolatedRect() ?? _measureStep(_index);
            final pulse = Curves.easeInOut.transform(_pulseController.value);

            final bool placeAbove =
                targetRect != null &&
                targetRect.center.dy > screenSize.height * 0.52;

            final double safeTop = media.padding.top + 12;
            final double safeBottom = media.padding.bottom + 14;
            final double? cardTop =
                targetRect == null
                    ? null
                    : placeAbove
                    ? null
                    : (targetRect.bottom + 16).clamp(
                      safeTop,
                      math.max(safeTop, screenSize.height - safeBottom - 220),
                    );
            final double? cardBottom =
                targetRect == null
                    ? null
                    : placeAbove
                    ? (screenSize.height - targetRect.top + 16).clamp(
                      safeBottom,
                      math.max(safeBottom, screenSize.height - safeTop - 220),
                    )
                    : null;

            return Stack(
              children: [
                // Gliding darkened backdrop with crisp spotlight cutout & pulsing halo
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      // Tapping directly on the highlighted button advances the tour!
                      if (targetRect != null &&
                          targetRect.contains(details.globalPosition)) {
                        _next();
                      }
                    },
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _SpotlightScrimPainter(
                          targetRect: targetRect,
                          isCircle: step.isCircle,
                          pulseValue: pulse,
                          haloColor: effectiveHalo,
                        ),
                      ),
                    ),
                  ),
                ),

                // Bouncing pointer indicator right beside the illuminated button
                if (targetRect != null)
                  Positioned(
                    left: (targetRect.center.dx - 16).clamp(
                      12.0,
                      screenSize.width - 44.0,
                    ),
                    top:
                        placeAbove
                            ? (targetRect.top - 28 - pulse * 6).clamp(
                              safeTop,
                              screenSize.height - safeBottom - 28,
                            )
                            : (targetRect.bottom + 4 + pulse * 6).clamp(
                              safeTop,
                              screenSize.height - safeBottom - 28,
                            ),
                    child: IgnorePointer(
                      child: Icon(
                        placeAbove
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.keyboard_arrow_up_rounded,
                        color: effectiveHalo,
                        size: 32,
                        shadows: const [
                          Shadow(color: Colors.black54, blurRadius: 8),
                        ],
                      ),
                    ),
                  ),

                // Liquid Glass Explanation Bubble (cached across pulse frames)
                if (targetRect == null)
                  Center(child: cachedTooltip)
                else
                  Positioned(
                    left: 14,
                    right: 14,
                    top: cardTop,
                    bottom: cardBottom,
                    child: Align(
                      alignment:
                          placeAbove
                              ? Alignment.bottomCenter
                              : Alignment.topCenter,
                      child: cachedTooltip,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTooltipCard(
    BuildContext context,
    ThemeColors theme,
    CoachMarkStep step,
    bool isLast,
    Color accentColor,
  ) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.48;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
      child: LiquidGlassSurface(
        borderRadius: 24,
        blurSigma: 18,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        tintColor: theme.cardColor,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Signature mode-colored accent bar
              Container(
                height: 4,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accentColor,
                      accentColor.withValues(alpha: 0.45),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              // Step badge + Skip
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.42),
                      ),
                    ),
                    child: Text(
                      '${_index + 1}/${widget.steps.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: accentColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${step.emoji} ${step.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: theme.textColor,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _finish,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      foregroundColor: theme.textColor.withValues(alpha: 0.72),
                    ),
                    child: Text(
                      Strings.onboardingSkip,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                step.description,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: theme.textColor.withValues(alpha: 0.90),
                ),
              ),

              if (step.visualDemo != null) ...[
                const SizedBox(height: 10),
                step.visualDemo!,
              ],

              const SizedBox(height: 12),
              Row(
                children: [
                  if (_index > 0) ...[
                    Flexible(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: _prev,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.textColor,
                          side: BorderSide(
                            color: accentColor.withValues(alpha: 0.45),
                          ),
                          minimumSize: const Size(64, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          Strings.onboardingBack,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: 3,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              isLast ? Strings.tourDone : Strings.onboardingNext,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            isLast
                                ? Icons.check_circle_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightScrimPainter extends CustomPainter {
  final Rect? targetRect;
  final bool isCircle;
  final double pulseValue;
  final Color haloColor;

  _SpotlightScrimPainter({
    required this.targetRect,
    required this.isCircle,
    required this.pulseValue,
    required this.haloColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final scrimPaint = Paint()..color = Colors.black.withValues(alpha: 0.68);

    if (targetRect == null) {
      canvas.drawPath(full, scrimPaint);
      return;
    }

    final combined = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (isCircle) {
      final radius = math.max(targetRect!.width, targetRect!.height) / 2;
      combined.addOval(
        Rect.fromCircle(center: targetRect!.center, radius: radius),
      );
    } else {
      combined.addRRect(
        RRect.fromRectAndRadius(targetRect!, const Radius.circular(24)),
      );
    }

    canvas.drawPath(combined, scrimPaint);

    // Outer soft luminous aura + inner crisp pulsing ring in mode's custom halo color
    final auraPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0 + pulseValue * 3.0
          ..color = haloColor.withValues(alpha: 0.22 + pulseValue * 0.14);
    final haloPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 + pulseValue * 1.4
          ..color = haloColor.withValues(alpha: 0.78 + pulseValue * 0.22);

    final inflated = targetRect!.inflate(2 + pulseValue * 4);
    if (isCircle) {
      final r = math.max(inflated.width, inflated.height) / 2;
      canvas.drawCircle(inflated.center, r + 2, auraPaint);
      canvas.drawCircle(inflated.center, r, haloPaint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(inflated.inflate(2), const Radius.circular(28)),
        auraPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(inflated, const Radius.circular(26)),
        haloPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightScrimPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.isCircle != isCircle ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.haloColor != haloColor;
  }
}

/// Live looping visual mini-demo illustrating how to drag/connect letters
/// (`C` -> `A` -> `T`) to form an English word.
class AnimatedWordConnectDemo extends StatefulWidget {
  const AnimatedWordConnectDemo({super.key});

  @override
  State<AnimatedWordConnectDemo> createState() =>
      _AnimatedWordConnectDemoState();
}

class _AnimatedWordConnectDemoState extends State<AnimatedWordConnectDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    return Container(
      height: 112,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.iconColor.withValues(alpha: 0.28)),
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          // 0.0–0.25: C, 0.25–0.50: C->A, 0.50–0.75: C->A->T, 0.75–1.0: CAT ✓
          final stepCount =
              t < 0.20
                  ? 1
                  : t < 0.45
                  ? 2
                  : 3;
          final solved = t >= 0.72;
          final letters = const ['C', 'A', 'T'];
          final wordBuilt = letters.take(stepCount).join();

          return Column(
            children: [
              // Mini answer slot preview
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🐱', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color:
                          solved
                              ? Colors.green.shade600
                              : theme.iconColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      solved ? 'CAT  ✓' : wordBuilt,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: solved ? Colors.white : theme.textColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Animated 3-node connecting stroke + moving fingertip
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final w = c.maxWidth;
                    final h = c.maxHeight;
                    final centers = [
                      Offset(w * 0.20, h * 0.56),
                      Offset(w * 0.50, h * 0.34),
                      Offset(w * 0.80, h * 0.56),
                    ];
                    final dragT = (t / 0.70).clamp(0.0, 1.0);
                    final Offset fingerPos;
                    if (dragT < 0.5) {
                      fingerPos =
                          Offset.lerp(centers[0], centers[1], dragT * 2)!;
                    } else {
                      fingerPos = Offset.lerp(
                        centers[1],
                        centers[2],
                        (dragT - 0.5) * 2,
                      )!;
                    }

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _MiniConnectStrokePainter(
                              centers: centers,
                              progress: dragT,
                              strokeColor:
                                  solved
                                      ? Colors.green.shade500
                                      : const Color(0xFFFFB300),
                            ),
                          ),
                        ),
                        for (int i = 0; i < 3; i++)
                          Positioned(
                            left: centers[i].dx - 17,
                            top: centers[i].dy - 17,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    i < stepCount
                                        ? (solved
                                            ? Colors.green.shade500
                                            : theme.iconColor)
                                        : Colors.white,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.16),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                letters[i],
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color:
                                      i < stepCount
                                          ? Colors.white
                                          : theme.textColor,
                                ),
                              ),
                            ),
                          ),
                        // Moving finger pointer
                        if (!solved)
                          Positioned(
                            left: fingerPos.dx - 10,
                            top: fingerPos.dy + 4,
                            child: const Text(
                              '👆',
                              style: TextStyle(fontSize: 20),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MiniConnectStrokePainter extends CustomPainter {
  final List<Offset> centers;
  final double progress;
  final Color strokeColor;

  _MiniConnectStrokePainter({
    required this.centers,
    required this.progress,
    required this.strokeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = strokeColor
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

    final path = Path()..moveTo(centers[0].dx, centers[0].dy);
    if (progress <= 0.5) {
      final p = Offset.lerp(centers[0], centers[1], progress * 2)!;
      path.lineTo(p.dx, p.dy);
    } else {
      path.lineTo(centers[1].dx, centers[1].dy);
      final p = Offset.lerp(centers[1], centers[2], (progress - 0.5) * 2)!;
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MiniConnectStrokePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeColor != strokeColor;
  }
}

/// Live looping visual mini-demo illustrating how to glide a finger horizontally
/// across the Liquid Glass bottom bar.
class AnimatedSwipeDockDemo extends StatefulWidget {
  const AnimatedSwipeDockDemo({super.key});

  @override
  State<AnimatedSwipeDockDemo> createState() => _AnimatedSwipeDockDemoState();
}

class _AnimatedSwipeDockDemoState extends State<AnimatedSwipeDockDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    const icons = [
      Icons.menu_book_rounded,
      Icons.emoji_events_rounded,
      Icons.storefront_rounded,
      Icons.help_outline_rounded,
    ];

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final slotW = c.maxWidth / icons.length;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final curved = Curves.easeInOutCubic.transform(_controller.value);
              final left = curved * (c.maxWidth - slotW);
              final activeIdx = (curved * (icons.length - 1)).round();
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: left,
                    top: 2,
                    bottom: 2,
                    width: slotW,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.iconColor.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(icons.length, (i) {
                      return Expanded(
                        child: Center(
                          child: Icon(
                            icons[i],
                            size: 20,
                            color:
                                i == activeIdx
                                    ? theme.iconColor
                                    : theme.textColor.withValues(alpha: 0.5),
                          ),
                        ),
                      );
                    }),
                  ),
                  Positioned(
                    left: left + slotW / 2 - 10,
                    bottom: -6,
                    child: const Text('👆', style: TextStyle(fontSize: 18)),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
