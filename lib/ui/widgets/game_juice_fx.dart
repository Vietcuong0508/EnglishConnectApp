import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Event-driven burst payload rendered by [JuiceBurstOverlay].
class JuiceBurstEvent {
  final int id;
  final String label;
  final Color color;
  final Alignment alignment;
  final bool showParticles;

  const JuiceBurstEvent({
    required this.id,
    required this.label,
    required this.color,
    this.alignment = const Alignment(0, -0.18),
    this.showParticles = true,
  });
}

/// Controller for triggering 60fps floating score/combo popups & sparkle bursts.
/// Consumes 0% CPU/GPU at rest — only animates during active 760ms bursts.
class JuiceBurstController extends ValueNotifier<JuiceBurstEvent?> {
  int _seq = 0;

  JuiceBurstController() : super(null);

  void burst({
    required String label,
    required Color color,
    Alignment alignment = const Alignment(0, -0.18),
    bool showParticles = true,
  }) {
    value = JuiceBurstEvent(
      id: ++_seq,
      label: label,
      color: color,
      alignment: alignment,
      showParticles: showParticles,
    );
  }
}

/// Non-interactive 60fps celebration & floating feedback overlay.
/// Place inside a screen's top-level [Stack] and trigger via [JuiceBurstController].
class JuiceBurstOverlay extends StatefulWidget {
  final JuiceBurstController controller;

  const JuiceBurstOverlay({super.key, required this.controller});

  @override
  State<JuiceBurstOverlay> createState() => _JuiceBurstOverlayState();
}

class _JuiceBurstOverlayState extends State<JuiceBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  JuiceBurstEvent? _activeEvent;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _activeEvent = null);
      }
    });
    widget.controller.addListener(_onEvent);
  }

  void _onEvent() {
    final evt = widget.controller.value;
    if (evt == null || !mounted) return;
    setState(() => _activeEvent = evt);
    _anim.forward(from: 0.0);
  }

  @override
  void didUpdateWidget(covariant JuiceBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onEvent);
      widget.controller.addListener(_onEvent);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onEvent);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final evt = _activeEvent;
    if (evt == null) return const SizedBox.shrink();

    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, _) {
              final t = _anim.value.clamp(0.0, 1.0);
              final riseT = Curves.easeOutCubic.transform(t);
              final popT =
                  t < 0.28
                      ? Curves.easeOutBack.transform((t / 0.28).clamp(0.0, 1.0))
                      : 1.0;
              final opacity =
                  t < 0.65 ? 1.0 : (1.0 - (t - 0.65) / 0.35).clamp(0.0, 1.0);

              return Stack(
                children: [
                  if (evt.showParticles)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _JuiceParticlePainter(
                          progress: t,
                          color: evt.color,
                          alignment: evt.alignment,
                          seed: evt.id,
                        ),
                      ),
                    ),
                  Align(
                    alignment: evt.alignment,
                    child: Transform.translate(
                      offset: Offset(0, -56.0 * riseT),
                      child: Transform.scale(
                        scale: 0.72 + 0.28 * popT,
                        child: Opacity(
                          opacity: opacity,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  evt.color,
                                  Color.lerp(evt.color, Colors.black, 0.2)!,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 1.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: evt.color.withValues(alpha: 0.42),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Text(
                              evt.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _JuiceParticlePainter extends CustomPainter {
  final double progress;
  final Color color;
  final Alignment alignment;
  final int seed;

  const _JuiceParticlePainter({
    required this.progress,
    required this.color,
    required this.alignment,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    final origin = Offset(
      size.width * (0.5 + alignment.x * 0.5),
      size.height * (0.5 + alignment.y * 0.5),
    );
    final ease = Curves.easeOutCubic.transform(progress);
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final palette = [
      color,
      Colors.amber.shade400,
      Colors.white,
      Color.lerp(color, Colors.cyanAccent, 0.45)!,
    ];

    const count = 14;
    for (int i = 0; i < count; i++) {
      final angle =
          (i / count) * math.pi * 2 + ((seed * 37 + i * 17) % 100) * 0.006;
      final speed = 52.0 + ((seed * 19 + i * 29) % 44);
      final dx = math.cos(angle) * speed * ease;
      final dy =
          math.sin(angle) * speed * ease + 28.0 * progress * progress; // light gravity
      final pos = origin + Offset(dx, dy);
      final r = (4.6 - 2.6 * progress).clamp(1.2, 5.0);
      final paint =
          Paint()
            ..color = palette[i % palette.length].withValues(alpha: 0.9 * fade)
            ..style = PaintingStyle.fill;

      if (i.isEven) {
        canvas.drawCircle(pos, r, paint);
      } else {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(progress * 4.5 + i);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: r * 2.1, height: r * 1.15),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _JuiceParticlePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.seed != seed ||
      oldDelegate.color != color;
}

/// Declarative 320ms horizontal damped-sine shake (wrong answer / boss hit).
/// Increment [trigger] to fire a fresh shake; consumes 0% CPU when idle.
class JuiceShake extends StatefulWidget {
  final int trigger;
  final double amplitude;
  final Widget child;

  const JuiceShake({
    super.key,
    required this.trigger,
    required this.child,
    this.amplitude = 9.0,
  });

  @override
  State<JuiceShake> createState() => _JuiceShakeState();
}

class _JuiceShakeState extends State<JuiceShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
  }

  @override
  void didUpdateWidget(covariant JuiceShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      child: widget.child,
      builder: (_, child) {
        if (!_ctrl.isAnimating) return child!;
        final t = _ctrl.value;
        final dx = math.sin(t * math.pi * 5) * widget.amplitude * (1.0 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Smooth 240ms slide + fade + gentle scale switcher for question / prompt cards.
class JuiceCardSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const JuiceCardSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 240),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        final slide = Tween<Offset>(
          begin: const Offset(0.05, 0),
          end: Offset.zero,
        ).animate(anim);
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: child,
    );
  }
}

/// Smoothly animated progress / HP / score bar using [TweenAnimationBuilder].
class JuiceSmoothProgressBar extends StatelessWidget {
  final double value;
  final double minHeight;
  final Color backgroundColor;
  final Color color;
  final double borderRadius;
  final Duration duration;

  const JuiceSmoothProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.minHeight = 9,
    this.backgroundColor = Colors.black12,
    this.borderRadius = 8,
    this.duration = const Duration(milliseconds: 340),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value.clamp(0.0, 1.0)),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (_, animatedValue, __) {
          return LinearProgressIndicator(
            minHeight: minHeight,
            value: animatedValue,
            backgroundColor: backgroundColor,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          );
        },
      ),
    );
  }
}

/// Subtle tactile spring press feedback (0.97× scale on pointer down) that does
/// not interfere with child [InkWell] or [GestureDetector] taps.
class JuiceTactileCard extends StatefulWidget {
  final Widget child;
  final double pressedScale;

  const JuiceTactileCard({
    super.key,
    required this.child,
    this.pressedScale = 0.97,
  });

  @override
  State<JuiceTactileCard> createState() => _JuiceTactileCardState();
}

class _JuiceTactileCardState extends State<JuiceTactileCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (!_pressed) setState(() => _pressed = true);
      },
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Event-driven concentric sound-wave ripple around an audio orb (850ms finite).
/// Increment [pulseTrigger] whenever audio plays; settles cleanly at rest.
class JuiceAudioPulseOrb extends StatefulWidget {
  final int pulseTrigger;
  final Color color;
  final double size;
  final Widget child;

  const JuiceAudioPulseOrb({
    super.key,
    required this.pulseTrigger,
    required this.color,
    required this.size,
    required this.child,
  });

  @override
  State<JuiceAudioPulseOrb> createState() => _JuiceAudioPulseOrbState();
}

class _JuiceAudioPulseOrbState extends State<JuiceAudioPulseOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void didUpdateWidget(covariant JuiceAudioPulseOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseTrigger != oldWidget.pulseTrigger &&
        widget.pulseTrigger > 0) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outerSize = widget.size + 28;
    return SizedBox(
      width: outerSize,
      height: outerSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) {
                if (!_ctrl.isAnimating) return const SizedBox.shrink();
                final t = Curves.easeOutCubic.transform(_ctrl.value);
                final ring1Opacity = (1.0 - t).clamp(0.0, 1.0);
                final ring2T = ((_ctrl.value - 0.18) / 0.82).clamp(0.0, 1.0);
                final ring2Opacity = (1.0 - ring2T).clamp(0.0, 1.0);
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: widget.size + 28 * t,
                      height: widget.size + 28 * t,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.color.withValues(
                            alpha: 0.55 * ring1Opacity,
                          ),
                          width: 3.0 * (1.0 - t * 0.5),
                        ),
                      ),
                    ),
                    if (ring2T > 0.0)
                      Container(
                        width: widget.size + 24 * ring2T,
                        height: widget.size + 24 * ring2T,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: widget.color.withValues(
                              alpha: 0.42 * ring2Opacity,
                            ),
                            width: 2.2 * (1.0 - ring2T * 0.4),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}
