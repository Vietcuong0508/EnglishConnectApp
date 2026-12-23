import 'dart:async';

import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Lightweight, 60fps themed Loading Screen displayed while route transitions
/// settle or async word pools / puzzles are being prepared.
/// Intentionally avoids expensive [BackdropFilter] blurs so transitions never stutter.
class ScreenLoadingView extends StatelessWidget {
  final String emoji;
  final String? title;
  final String? subtitle;
  final bool fullScreen;

  const ScreenLoadingView({
    super.key,
    this.emoji = '✨',
    this.title,
    this.subtitle,
    this.fullScreen = false,
  });

  String _pickTip() {
    final tips = [
      Strings.loadingTip1,
      Strings.loadingTip2,
      Strings.loadingTip3,
      Strings.loadingTip4,
    ];
    final seed = (title?.hashCode ?? 0) ^ emoji.hashCode;
    return tips[seed.abs() % tips.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final displayTitle =
        (title != null && title!.trim().isNotEmpty)
            ? title!
            : Strings.loadingScreenTitle;
    final displaySubtitle = subtitle ?? Strings.loadingScreenSubtitle;

    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.cardColor.withValues(alpha: 0.88),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.72),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.iconColor.withValues(alpha: 0.22),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 38)),
              ),
              const SizedBox(height: 18),
              Text(
                displayTitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: theme.textColor,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                displaySubtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: theme.textColor.withValues(alpha: 0.76),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 176,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    backgroundColor: theme.iconColor.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(theme.iconColor),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: theme.cardColor.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.50),
                    width: 1,
                  ),
                ),
                child: Text(
                  _pickTip(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: theme.textColor.withValues(alpha: 0.84),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!fullScreen) {
      return content;
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: theme.backgroundGradient),
        child: SafeArea(child: content),
      ),
    );
  }
}

/// Wraps a pushed route so that during the page push animation, only the
/// ultra-lightweight [ScreenLoadingView] is rendered (preventing heavy
/// BackdropFilter/layout jank mid-transition). Once the route animation settles
/// and the brief [minDisplayDuration] elapses, it lazily builds the real
/// destination screen and smoothly cross-fades it in.
class SmoothRouteShell extends StatefulWidget {
  final WidgetBuilder builder;
  final String emoji;
  final String Function()? titleBuilder;
  final Duration minDisplayDuration;

  const SmoothRouteShell({
    super.key,
    required this.builder,
    this.emoji = '✨',
    this.titleBuilder,
    this.minDisplayDuration = const Duration(milliseconds: 220),
  });

  @override
  State<SmoothRouteShell> createState() => _SmoothRouteShellState();
}

class _SmoothRouteShellState extends State<SmoothRouteShell> {
  Animation<double>? _routeAnimation;
  Timer? _minDelayTimer;
  bool _animationDone = false;
  bool _minDelayDone = false;
  bool _ready = false;
  Widget? _builtChild;

  @override
  void initState() {
    super.initState();
    _minDelayTimer = Timer(widget.minDisplayDuration, () {
      _minDelayDone = true;
      _tryReveal();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;

    final anim = ModalRoute.of(context)?.animation;
    if (anim == _routeAnimation && _routeAnimation != null) return;

    _routeAnimation?.removeStatusListener(_handleAnimationStatus);
    _routeAnimation = anim;

    if (anim == null || anim.status == AnimationStatus.completed) {
      _animationDone = true;
      _tryReveal();
    } else {
      anim.addStatusListener(_handleAnimationStatus);
    }
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _routeAnimation?.removeStatusListener(_handleAnimationStatus);
      _animationDone = true;
      _tryReveal();
    }
  }

  void _tryReveal() {
    if (_ready || !_animationDone || !_minDelayDone || !mounted) return;
    setState(() {
      _builtChild = widget.builder(context);
      _ready = true;
    });
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_handleAnimationStatus);
    _minDelayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      child:
          _ready
              ? KeyedSubtree(
                key: const ValueKey('route_loaded'),
                child: _builtChild ?? widget.builder(context),
              )
              : ScreenLoadingView(
                key: const ValueKey('route_loading'),
                emoji: widget.emoji,
                title: widget.titleBuilder?.call(),
                fullScreen: true,
              ),
    );
  }
}
