import 'dart:async';

import 'package:english_connect/core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Tracks pending async loading holds inside a [SmoothRouteShell] so the
/// full-screen loading curtain stays opaque until the destination screen has
/// finished BOTH async data loading and first-frame GPU painting.
class RouteReadinessController extends ChangeNotifier {
  int _pendingHolds = 0;
  bool _curtainVisible = true;

  int get pendingHolds => _pendingHolds;
  bool get isIdle => _pendingHolds == 0;
  bool get isCurtainVisible => _curtainVisible;

  /// Marks an async loading phase as active and returns an idempotent release
  /// callback to invoke once that loading phase completes.
  VoidCallback hold() {
    _pendingHolds++;
    notifyListeners();
    bool released = false;
    return () {
      if (released) return;
      released = true;
      if (_pendingHolds > 0) {
        _pendingHolds--;
      }
      notifyListeners();
    };
  }

  void markCurtainDismissed() {
    if (!_curtainVisible) return;
    _curtainVisible = false;
    notifyListeners();
  }
}

/// Inherited scope exposing the enclosing [RouteReadinessController] to child
/// screens and inner [ScreenLoadingView] instances.
class RouteReadinessScope extends InheritedWidget {
  final RouteReadinessController controller;

  const RouteReadinessScope({
    super.key,
    required this.controller,
    required super.child,
  });

  static RouteReadinessController? maybeOf(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<RouteReadinessScope>()
        ?.controller;
  }

  @override
  bool updateShouldNotify(RouteReadinessScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Lightweight, 60fps themed Loading Screen displayed while route transitions
/// settle or async word pools / puzzles are being prepared.
///
/// When placed inside an async screen underneath an active [SmoothRouteShell],
/// it automatically registers a readiness hold so the top loading curtain stays
/// visible until the screen finishes loading completely (avoiding double-loading
/// flickers and Web shader compilation stutter).
class ScreenLoadingView extends StatefulWidget {
  final String emoji;
  final IconData? icon;
  final bool useAppIcon;
  final String? title;
  final String? subtitle;
  final bool fullScreen;
  final bool isOverlayCover;

  const ScreenLoadingView({
    super.key,
    this.emoji = '✨',
    this.icon,
    this.useAppIcon = false,
    this.title,
    this.subtitle,
    this.fullScreen = false,
    this.isOverlayCover = false,
  });

  static IconData iconForEmoji(String emoji) {
    switch (emoji.trim()) {
      case '🎯':
        return Icons.gps_fixed_rounded;
      case '🧭':
        return Icons.explore_rounded;
      case '⚡':
        return Icons.bolt_rounded;
      case '🎧':
        return Icons.headphones_rounded;
      case '🧩':
        return Icons.extension_rounded;
      case '🃏':
        return Icons.style_rounded;
      case '⚔️':
      case '⚔':
        return Icons.sports_martial_arts_rounded;
      case '🎙️':
      case '🎙':
        return Icons.record_voice_over_rounded;
      case '🔍':
        return Icons.search_rounded;
      case '✍️':
      case '✍':
        return Icons.edit_note_rounded;
      case '🐉':
        return Icons.local_fire_department_rounded;
      case '🏆':
        return Icons.emoji_events_rounded;
      case '🛍️':
      case '🛍':
        return Icons.storefront_rounded;
      case '⚙️':
      case '⚙':
        return Icons.settings_rounded;
      case '👤':
        return Icons.person_rounded;
      case '📚':
        return Icons.menu_book_rounded;
      case '🔑':
        return Icons.vpn_key_rounded;
      case '🇬🇧':
        return Icons.school_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  @override
  State<ScreenLoadingView> createState() => _ScreenLoadingViewState();
}

class _ScreenLoadingViewState extends State<ScreenLoadingView> {
  VoidCallback? _releaseHold;
  RouteReadinessController? _boundController;

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.isOverlayCover) return;
    final controller = RouteReadinessScope.maybeOf(context);
    if (controller != _boundController) {
      _boundController?.removeListener(_onControllerChanged);
      _releaseHold?.call();
      _releaseHold = null;
      _boundController = controller;
      controller?.addListener(_onControllerChanged);
      if (controller != null && controller.isCurtainVisible) {
        _releaseHold = controller.hold();
      }
    }
  }

  @override
  void dispose() {
    _boundController?.removeListener(_onControllerChanged);
    _releaseHold?.call();
    _releaseHold = null;
    super.dispose();
  }

  (IconData, String) _pickTip() {
    final tips = [
      (Icons.lightbulb_rounded, Strings.loadingTip1),
      (Icons.local_fire_department_rounded, Strings.loadingTip2),
      (Icons.music_note_rounded, Strings.loadingTip3),
      (Icons.auto_awesome_rounded, Strings.loadingTip4),
    ];
    final seed = (widget.title?.hashCode ?? 0) ^ widget.emoji.hashCode;
    final selected = tips[seed.abs() % tips.length];
    // Strip leading decorative emoji (e.g. "💡 ", "🔥 ", "🎵 ", "✨ ") so the
    // loading screen never renders CanvasKit tofu boxes before emoji fonts load.
    final cleaned = selected.$2.replaceFirst(
      RegExp(r'^[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\uFE0F\u200D]+\s*', unicode: true),
      '',
    );
    return (selected.$1, cleaned.isNotEmpty ? cleaned : selected.$2);
  }

  @override
  Widget build(BuildContext context) {
    // If an enclosing SmoothRouteShell curtain is already covering the viewport,
    // keep the hold active silently without painting a duplicate progress UI behind it.
    if (!widget.isOverlayCover &&
        (_boundController?.isCurtainVisible ?? false)) {
      return const SizedBox.shrink();
    }

    final theme = context.watch<ThemeManager>().currentTheme;
    final displayTitle =
        (widget.title != null && widget.title!.trim().isNotEmpty)
            ? widget.title!
            : Strings.loadingScreenTitle;
    final displaySubtitle = widget.subtitle ?? Strings.loadingScreenSubtitle;
    final badgeIcon = widget.icon ?? ScreenLoadingView.iconForEmoji(widget.emoji);
    final (tipIcon, tipText) = _pickTip();

    final Widget badge =
        widget.useAppIcon
            ? Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.78),
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.iconColor.withValues(alpha: 0.24),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21.8),
                child: Image.asset(
                  'assets/icons/app_icon.png',
                  width: 84,
                  height: 84,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: theme.cardColor.withValues(alpha: 0.92),
                    alignment: Alignment.center,
                    child: Icon(
                      badgeIcon,
                      size: 38,
                      color: theme.iconColor,
                    ),
                  ),
                ),
              ),
            )
            : Container(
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
              child: Icon(
                badgeIcon,
                size: 38,
                color: theme.iconColor,
              ),
            );

    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              badge,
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1.5, right: 6),
                      child: Icon(
                        tipIcon,
                        size: 15,
                        color: theme.iconColor,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        tipText,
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
            ],
          ),
        ),
      ),
    );

    if (!widget.fullScreen) {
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

/// Wraps a pushed route with a 3-phase stutter-free curtain:
/// 1. **Transition phase**: renders only the lightweight [ScreenLoadingView]
///    while the route push animation runs at 60fps.
/// 2. **Hidden pre-render & async load phase**: mounts the destination screen
///    *underneath* the opaque loading curtain so layout, CanvasKit/WebGL shader
///    compilation, and async data fetches finish completely out of sight.
/// 3. **Curtain lift**: once all async holds are released AND at least 2 painted
///    frames + [postRenderSettle] elapse, smoothly fades the loading screen out.
class SmoothRouteShell extends StatefulWidget {
  final WidgetBuilder builder;
  final String emoji;
  final String Function()? titleBuilder;
  final Duration postRenderSettle;
  final Duration maxHoldTimeout;

  const SmoothRouteShell({
    super.key,
    required this.builder,
    this.emoji = '✨',
    this.titleBuilder,
    this.postRenderSettle = const Duration(
      milliseconds: kIsWeb ? 140 : 60,
    ),
    this.maxHoldTimeout = const Duration(seconds: 4),
  });

  @override
  State<SmoothRouteShell> createState() => _SmoothRouteShellState();
}

class _SmoothRouteShellState extends State<SmoothRouteShell> {
  final RouteReadinessController _readiness = RouteReadinessController();

  Animation<double>? _routeAnimation;
  Timer? _settleTimer;
  Timer? _safetyTimeoutTimer;

  bool _mountChild = false;
  bool _dismissOverlay = false;
  bool _removeOverlay = false;
  Widget? _builtChild;

  @override
  void initState() {
    super.initState();
    _readiness.addListener(_onReadinessChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mountChild) return;

    final anim = ModalRoute.of(context)?.animation;
    if (anim == _routeAnimation && _routeAnimation != null) return;

    _routeAnimation?.removeStatusListener(_handleAnimationStatus);
    _routeAnimation = anim;

    if (anim == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _beginMountChild());
    } else if (anim.status == AnimationStatus.completed) {
      // Re-check after frame 0 in case Navigator starts the push transition next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _mountChild) return;
        if (anim.status == AnimationStatus.completed) {
          _beginMountChild();
        } else {
          anim.addStatusListener(_handleAnimationStatus);
        }
      });
    } else {
      anim.addStatusListener(_handleAnimationStatus);
    }
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _routeAnimation?.removeStatusListener(_handleAnimationStatus);
      _beginMountChild();
    }
  }

  void _beginMountChild() {
    if (_mountChild || !mounted) return;
    setState(() {
      _builtChild = widget.builder(context);
      _mountChild = true;
    });

    // Guard against any unexpected stuck hold so the loading curtain always lifts.
    _safetyTimeoutTimer = Timer(widget.maxHoldTimeout, _liftCurtain);

    // Wait for the child's first layout + paint frame so any inner ScreenLoadingView
    // has registered its hold() before we check readiness.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _dismissOverlay) return;
      _checkAndScheduleLift();
    });
  }

  void _onReadinessChanged() {
    if (!_mountChild || _dismissOverlay || !mounted) return;
    if (_readiness.isIdle) {
      _checkAndScheduleLift();
    } else {
      // A child registered a new async loading hold; pause lift until it finishes.
      _settleTimer?.cancel();
      _settleTimer = null;
    }
  }

  void _checkAndScheduleLift() {
    if (!_mountChild || _dismissOverlay || !_readiness.isIdle || !mounted) {
      return;
    }
    _settleTimer?.cancel();
    // Wait for 2 painted frames of the fully-loaded destination UI + a brief GPU
    // settle window so Web shader compilation happens invisibly behind the curtain.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _dismissOverlay || !_readiness.isIdle) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _dismissOverlay || !_readiness.isIdle) return;
        _settleTimer = Timer(widget.postRenderSettle, () {
          if (!mounted || _dismissOverlay || !_readiness.isIdle) return;
          _liftCurtain();
        });
      });
    });
  }

  void _liftCurtain() {
    if (_dismissOverlay || !mounted) return;
    _settleTimer?.cancel();
    _safetyTimeoutTimer?.cancel();
    _readiness.markCurtainDismissed();
    setState(() {
      _dismissOverlay = true;
    });
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_handleAnimationStatus);
    _readiness.removeListener(_onReadinessChanged);
    _readiness.dispose();
    _settleTimer?.cancel();
    _safetyTimeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RouteReadinessScope(
      controller: _readiness,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_mountChild && _builtChild != null)
            IgnorePointer(
              ignoring: !_dismissOverlay,
              child: _builtChild!,
            ),
          if (!_removeOverlay)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _dismissOverlay,
                child: AnimatedOpacity(
                  opacity: _dismissOverlay ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  onEnd: () {
                    if (mounted && _dismissOverlay && !_removeOverlay) {
                      setState(() => _removeOverlay = true);
                    }
                  },
                  child: ScreenLoadingView(
                    emoji: widget.emoji,
                    title: widget.titleBuilder?.call(),
                    fullScreen: true,
                    isOverlayCover: true,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Wraps a modal bottom sheet (`MusicPickerSheet`, `ModeGuideSheet`,
/// `ReleaseNotesSheet`) with a 3-phase loading curtain so:
/// 1. The slide-up animation renders only a lightweight Loading Card at 60fps
///    (zero heavy BackdropFilter / list / demo compilation mid-animation).
/// 2. Once slid up, the real sheet mounts and pre-renders invisibly behind the
///    opaque loading cover for 2 painted frames + [postRenderSettle].
/// 3. The loading cover smoothly fades out revealing the 100%-ready popup.
class SmoothSheetShell extends StatefulWidget {
  final WidgetBuilder builder;
  final String emoji;
  final String title;
  final double maxWidth;
  final double minLoadingHeight;
  final Duration postRenderSettle;

  const SmoothSheetShell({
    super.key,
    required this.builder,
    required this.emoji,
    required this.title,
    this.maxWidth = 560,
    this.minLoadingHeight = 230,
    this.postRenderSettle = const Duration(milliseconds: kIsWeb ? 110 : 40),
  });

  @override
  State<SmoothSheetShell> createState() => _SmoothSheetShellState();
}

class _SmoothSheetShellState extends State<SmoothSheetShell> {
  Animation<double>? _routeAnimation;
  Timer? _settleTimer;

  bool _mountChild = false;
  bool _dismissOverlay = false;
  bool _removeOverlay = false;
  Widget? _builtChild;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mountChild) return;

    final anim = ModalRoute.of(context)?.animation;
    if (anim == _routeAnimation && _routeAnimation != null) return;

    _routeAnimation?.removeStatusListener(_handleAnimationStatus);
    _routeAnimation = anim;

    if (anim == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _beginMountChild());
    } else if (anim.status == AnimationStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _mountChild) return;
        if (anim.status == AnimationStatus.completed) {
          _beginMountChild();
        } else {
          anim.addStatusListener(_handleAnimationStatus);
        }
      });
    } else {
      anim.addStatusListener(_handleAnimationStatus);
    }
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _routeAnimation?.removeStatusListener(_handleAnimationStatus);
      _beginMountChild();
    }
  }

  void _beginMountChild() {
    if (_mountChild || !mounted) return;
    setState(() {
      _builtChild = widget.builder(context);
      _mountChild = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _dismissOverlay) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _dismissOverlay) return;
        _settleTimer = Timer(widget.postRenderSettle, () {
          if (!mounted || _dismissOverlay) return;
          setState(() => _dismissOverlay = true);
        });
      });
    });
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_handleAnimationStatus);
    _settleTimer?.cancel();
    super.dispose();
  }

  Widget _buildLoadingCard(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: widget.maxWidth,
            minHeight: widget.minLoadingHeight,
          ),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.cardColor.withValues(alpha: 0.98),
                  Color.alphaBlend(
                    theme.primaryColor.withValues(alpha: 0.10),
                    theme.cardColor,
                  ).withValues(alpha: 0.96),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.72),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 36),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 42,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: theme.textColor.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: Strings.close,
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: theme.textColor.withValues(
                          alpha: 0.08,
                        ),
                        foregroundColor: theme.textColor,
                        minimumSize: const Size(44, 44),
                        padding: EdgeInsets.zero,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.iconColor.withValues(alpha: 0.14),
                    border: Border.all(
                      color: theme.iconColor.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.emoji,
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: theme.textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  Strings.loadingScreenTitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: theme.textColor.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 150,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      backgroundColor: theme.iconColor.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.iconColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the Stack ancestry stable when `_removeOverlay` flips so `_builtChild`'s
    // State is never unmounted and recreated as the loading curtain lifts.
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        if (_mountChild && _builtChild != null)
          IgnorePointer(
            ignoring: !_dismissOverlay,
            child: Opacity(
              opacity: _dismissOverlay ? 1.0 : 0.01,
              child: _builtChild!,
            ),
          ),
        if (!_removeOverlay)
          IgnorePointer(
            ignoring: _dismissOverlay,
            child: AnimatedOpacity(
              opacity: _dismissOverlay ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              onEnd: () {
                if (mounted && _dismissOverlay && !_removeOverlay) {
                  setState(() => _removeOverlay = true);
                }
              },
              child: _buildLoadingCard(context),
            ),
          ),
      ],
    );
  }
}
