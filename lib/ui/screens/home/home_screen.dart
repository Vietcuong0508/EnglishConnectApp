import 'dart:async';

import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart'
    show Artboard, RiveAnimation, RiveFile, SimpleAnimation;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, RouteAware {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  bool _isRouteVisible = true;
  bool _isNavigating = false;
  bool _tourRunning = false;

  late final RiveFile? _preloadedRive;
  SimpleAnimation? _riveAnimController;
  bool _riveReady = false;
  bool _hideLoadingCurtain = false;
  Timer? _riveFallbackTimer;

  final GlobalKey _playBtnKey = GlobalKey();
  final GlobalKey _exploreBtnKey = GlobalKey();
  final GlobalKey _profilePillKey = GlobalKey();
  final GlobalKey _musicBtnKey = GlobalKey();
  final GlobalKey _dockKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _preloadedRive = HomeBackgroundPreloader.cachedFile;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    if (_preloadedRive != null || HomeBackgroundPreloader.isUnavailable) {
      // Preloaded during Splash (or headless test runtime): paint 1 frame then reveal seamlessly.
      WidgetsBinding.instance.addPostFrameCallback((_) => _markRiveReady());
    } else {
      // Deep-link or slow network fallback: hold themed Loading Screen until
      // Rive finishes initializing (capped at 1.8s so it never stalls).
      unawaited(HomeBackgroundPreloader.preload());
      _riveFallbackTimer = Timer(
        const Duration(milliseconds: 1800),
        _markRiveReady,
      );
    }
  }

  /// Explicitly starts the artboard's default timeline animation whenever
  /// `onInit` is supplied (Rive skips auto-starting default animations when `onInit != null`).
  void _handleRiveInit(Artboard artboard) {
    _riveAnimController?.dispose();
    _riveAnimController = null;
    if (artboard.animations.isNotEmpty) {
      final anim = SimpleAnimation(
        artboard.animations.first.name,
        autoplay: _isRouteVisible,
      );
      _riveAnimController = anim;
      artboard.addController(anim);
    }
    _markRiveReady();
  }

  void _markRiveReady() {
    if (_riveReady || !mounted) return;
    _riveFallbackTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _riveReady) return;
      setState(() => _riveReady = true);
      _scheduleHomeTourIfNeeded();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      GlobalKeys.routeObserver.unsubscribe(this);
      GlobalKeys.routeObserver.subscribe(this, route);
    }
  }

  @override
  void didPushNext() {
    // Pause background Rive animation and Play pulse when another route covers Home.
    _controller.stop();
    _riveAnimController?.isActive = false;
    if (mounted && _isRouteVisible) {
      setState(() => _isRouteVisible = false);
    }
  }

  @override
  void didPopNext() {
    if (mounted && !_isRouteVisible) {
      setState(() => _isRouteVisible = true);
    }
    _riveAnimController?.isActive = true;
    if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
    if (_riveReady) {
      _scheduleHomeTourIfNeeded();
    }
  }

  void _scheduleHomeTourIfNeeded() {
    if (_tourRunning ||
        !_riveReady ||
        GameSettingsService.instance.hasSeenHomeTour) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 420));
      if (!mounted ||
          !_isRouteVisible ||
          _tourRunning ||
          !_riveReady ||
          GameSettingsService.instance.hasSeenHomeTour) {
        return;
      }
      // Never show Home spotlight tour if another route (Splash/Onboarding/Settings) is on top.
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      if (_playBtnKey.currentContext == null) return;
      await _startHomeTour();
    });
  }

  Future<void> _startHomeTour() async {
    if (_tourRunning || !mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    _tourRunning = true;
    try {
      await CoachMarkOverlay.show(
        context,
        steps: [
          CoachMarkStep(
            targetKey: _playBtnKey,
            emoji: '▶️',
            title: Strings.tourHomePlayTitle,
            description: Strings.tourHomePlayDesc,
            isCircle: true,
            spotlightPadding: 10,
          ),
          CoachMarkStep(
            targetKey: _exploreBtnKey,
            emoji: '🧭',
            title: Strings.tourHomeExploreTitle,
            description: Strings.tourHomeExploreDesc,
            spotlightPadding: 8,
          ),
          CoachMarkStep(
            targetKey: _profilePillKey,
            emoji: '👤',
            title: Strings.tourHomeProfileTitle,
            description: Strings.tourHomeProfileDesc,
            spotlightPadding: 6,
          ),
          CoachMarkStep(
            targetKey: _musicBtnKey,
            emoji: '🎵',
            title: Strings.tourHomeMusicTitle,
            description: Strings.tourHomeMusicDesc,
            isCircle: true,
            spotlightPadding: 8,
          ),
          CoachMarkStep(
            targetKey: _dockKey,
            emoji: '✨',
            title: Strings.tourHomeDockTitle,
            description: Strings.tourHomeDockDesc,
            spotlightPadding: 8,
            visualDemo: const AnimatedSwipeDockDemo(),
          ),
        ],
        onComplete: () {
          GameSettingsService.instance.setHasSeenHomeTour(true);
        },
      );
    } finally {
      _tourRunning = false;
    }
  }

  @override
  void dispose() {
    _riveFallbackTimer?.cancel();
    _riveAnimController?.dispose();
    GlobalKeys.routeObserver.unsubscribe(this);
    _controller.dispose();
    super.dispose();
  }

  /// Debounced navigation preventing accidental duplicate route pushes on rapid double-taps.
  Future<void> _navigateTo(String routeName, {Object? arguments}) async {
    if (_isNavigating || !mounted) return;
    _isNavigating = true;
    try {
      await Navigator.pushNamed(context, routeName, arguments: arguments);
    } finally {
      if (mounted) {
        _isNavigating = false;
      }
    }
  }

  Widget _buildTopCircleButton({
    Key? buttonKey,
    required IconData icon,
    required VoidCallback onTap,
    required ThemeColors theme,
    required double size,
    String? tooltip,
    bool active = true,
  }) {
    final button = LiquidGlassSurface(
      key: buttonKey,
      isCircle: true,
      width: size,
      height: size,
      blurSigma: 18,
      depth: 1.15,
      onTap: onTap,
      child: Center(
        child: Icon(
          icon,
          color:
              active
                  ? theme.iconColor
                  : theme.textColor.withValues(alpha: 0.48),
          size: 22,
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip, child: button) : button;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final ui = ResponsiveUi.of(context);

    // PopScope(canPop: false) prevents swiping back or pressing Back at root HomeScreen.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A2E5C),
        body: Stack(
          children: [
            // Rich themed gradient underneath Rive so a white canvas can NEVER flash.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: theme.backgroundGradient),
              ),
            ),

            // Isolated Rive background: uses preloaded RiveFile for frame-0 render
            // and pauses completely when another route covers Home.
            if (!HomeBackgroundPreloader.isUnavailable)
              Positioned.fill(
                child: RepaintBoundary(
                  child: TickerMode(
                    enabled: _isRouteVisible,
                    child:
                        _preloadedRive != null
                            ? RiveAnimation.direct(
                              _preloadedRive,
                              fit: BoxFit.cover,
                              onInit: _handleRiveInit,
                            )
                            : RiveAnimation.asset(
                              HomeBackgroundPreloader.assetPath,
                              fit: BoxFit.cover,
                              onInit: _handleRiveInit,
                            ),
                  ),
                ),
              ),

            // Subtle top & bottom gradient scrim so Liquid Glass surfaces pop cleanly
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.20),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.24),
                      ],
                      stops: const [0.0, 0.22, 0.72, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // Center Hero: Iconic Play Button + Concise Explore CTA
            Align(
              alignment: const Alignment(0, 0.04),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: ui.contentMaxWidth),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: ui.horizontalPadding,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        key: _playBtnKey,
                        width: ui.playButtonSize,
                        height: ui.playButtonSize,
                        child: RepaintBoundary(
                          child: ScaleTransition(
                            scale: _scaleAnimation,
                            child: LiquidGlassSurface(
                              isCircle: true,
                              width: ui.playButtonSize,
                              height: ui.playButtonSize,
                              enableBackdropBlur: false,
                              depth: 1.28,
                              tintColor: theme.buttonColor,
                              onTap: () => _navigateTo(RouteNames.gameView),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.play_arrow_rounded,
                                      size: ui.playButtonSize * 0.44,
                                      color: theme.iconColor,
                                      shadows: [
                                        Shadow(
                                          color: Colors.white.withValues(
                                            alpha: 0.65,
                                          ),
                                          blurRadius: 8,
                                        ),
                                        Shadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.18,
                                          ),
                                          offset: const Offset(0, 2),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      Strings.play,
                                      style: TextStyle(
                                        fontSize: ui.fontSize(15),
                                        fontWeight: FontWeight.w900,
                                        color: theme.textColor,
                                        shadows: [
                                          Shadow(
                                            color: Colors.white.withValues(
                                              alpha: 0.55,
                                            ),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Clean short primary CTA ("Khám phá" / "Explore")
                      LiquidGlassSurface(
                        key: _exploreBtnKey,
                        borderRadius: 26,
                        blurSigma: 18,
                        depth: 1.15,
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 11,
                        ),
                        onTap: () => _navigateTo(RouteNames.gameModesView),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.explore_rounded,
                              size: 20,
                              color: theme.iconColor,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              Strings.homeModesCta,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: theme.textColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: theme.iconColor,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Clean Top Bar: Liquid Glass Profile HUD Pill + Music + Settings
            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: ui.horizontalPadding,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Consumer2<PlayerStatsService, MonetizationService>(
                        builder: (_, stats, econ, __) {
                          return LiquidGlassSurface(
                            key: _profilePillKey,
                            borderRadius: 26,
                            blurSigma: 18,
                            depth: 1.12,
                            constraints: const BoxConstraints(minHeight: 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            onTap: () => _navigateTo(RouteNames.profileView),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: theme.primaryColor.withValues(
                                      alpha: 0.22,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.55,
                                      ),
                                      width: 1.2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    stats.avatarEmoji,
                                    style: const TextStyle(fontSize: 19),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              stats.playerName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: theme.textColor,
                                              ),
                                            ),
                                          ),
                                          if (econ.isPro) ...[
                                            const SizedBox(width: 4),
                                            const Icon(
                                              Icons.workspace_premium_rounded,
                                              size: 14,
                                              color: Color(0xFFD97706),
                                            ),
                                          ],
                                        ],
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'LV ${stats.level} • ',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: theme.iconColor,
                                              ),
                                            ),
                                            const Icon(
                                              Icons.monetization_on_rounded,
                                              size: 13,
                                              color: Color(0xFFD97706),
                                            ),
                                            const SizedBox(width: 2),
                                            Text(
                                              '${econ.coins}',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: theme.iconColor,
                                              ),
                                            ),
                                            if (stats.currentStreak > 0) ...[
                                              Text(
                                                ' • ',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: theme.iconColor,
                                                ),
                                              ),
                                              const Icon(
                                                Icons
                                                    .local_fire_department_rounded,
                                                size: 13,
                                                color: Color(0xFFEA580C),
                                              ),
                                              const SizedBox(width: 1),
                                              Text(
                                                '${stats.currentStreak}',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: theme.iconColor,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Consumer<GameSettingsService>(
                          builder: (_, settings, __) {
                            return _buildTopCircleButton(
                              buttonKey: _musicBtnKey,
                              theme: theme,
                              icon:
                                  settings.musicEnabled
                                      ? Icons.music_note_rounded
                                      : Icons.music_off_rounded,
                              size: ui.topIconButtonSize,
                              active: settings.musicEnabled,
                              tooltip: Strings.musicPickerTitle,
                              onTap: () => MusicPickerSheet.show(context),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildTopCircleButton(
                          theme: theme,
                          icon: Icons.settings_rounded,
                          size: ui.topIconButtonSize,
                          tooltip: Strings.settingsTab,
                          onTap: () => _navigateTo(RouteNames.settingsView),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Swipeable Liquid Glass Bottom Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: ui.isCompactPhone ? 360 : 460,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: ui.horizontalPadding,
                      ),
                      child: SwipeableGlassDock(
                        key: _dockKey,
                        items: [
                          DockTabItem(
                            icon: Icons.menu_book_rounded,
                            label: Strings.topic,
                            onActivate: () => _navigateTo(RouteNames.topicView),
                          ),
                          DockTabItem(
                            icon: Icons.emoji_events_rounded,
                            label: Strings.leaderboard,
                            onActivate:
                                () => _navigateTo(RouteNames.leaderboardView),
                          ),
                          DockTabItem(
                            icon: Icons.storefront_rounded,
                            label: Strings.shop,
                            onActivate: () => _navigateTo(RouteNames.shopView),
                          ),
                          DockTabItem(
                            icon: Icons.help_outline_rounded,
                            label: Strings.howToPlay,
                            onActivate:
                                () => ModeGuideSheet.showAllModes(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Seasonal & Holiday ambient effects rendered ABOVE glass controls
            // (IgnorePointer) so 60fps particles don't force BackdropFilter repaints.
            Positioned.fill(
              child: Selector<GameSettingsService, HolidayEffectMode>(
                selector: (_, s) => s.holidayEffectMode,
                builder:
                    (_, holidayMode, __) => HolidayEffectOverlay(
                      mode: holidayMode,
                      enabled: _isRouteVisible,
                      showTopGarland: true,
                    ),
              ),
            ),

            // Smooth Loading Curtain: stays opaque until Big Ben Rive animation is
            // fully decoded & painted so a white screen never flashes on Web/mobile.
            if (!_hideLoadingCurtain)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: _riveReady,
                  child: AnimatedOpacity(
                    opacity: _riveReady ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOut,
                    onEnd: () {
                      if (mounted && _riveReady && !_hideLoadingCurtain) {
                        setState(() => _hideLoadingCurtain = true);
                      }
                    },
                    child: ScreenLoadingView(
                      useAppIcon: true,
                      title: Strings.appName,
                      fullScreen: true,
                      isOverlayCover: true,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DockTabItem {
  final IconData icon;
  final String label;
  final VoidCallback onActivate;

  const DockTabItem({
    required this.icon,
    required this.label,
    required this.onActivate,
  });
}

/// Interactive Liquid Glass bottom dock supporting both direct taps and
/// smooth horizontal finger-glide swiping with a luminous sliding lens pill.
class SwipeableGlassDock extends StatefulWidget {
  final List<DockTabItem> items;

  const SwipeableGlassDock({super.key, required this.items});

  @override
  State<SwipeableGlassDock> createState() => _SwipeableGlassDockState();
}

class _SwipeableGlassDockState extends State<SwipeableGlassDock> {
  int _activeIndex = 0;
  bool _isDragging = false;
  double? _dragFraction; // 0.0 .. (items.length - 1)

  void _triggerHaptic() {
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _updateDrag(double localDx, double innerWidth) {
    if (innerWidth <= 0 || widget.items.isEmpty) return;
    final count = widget.items.length;
    final slotWidth = innerWidth / count;
    final clamped = ((localDx - slotWidth / 2) / slotWidth).clamp(
      0.0,
      (count - 1).toDouble(),
    );
    final nearest = clamped.round().clamp(0, count - 1);
    if (nearest != _activeIndex) {
      _triggerHaptic();
    }
    setState(() {
      _isDragging = true;
      _dragFraction = clamped;
      _activeIndex = nearest;
    });
  }

  void _finishDrag({bool activate = true}) {
    if (!_isDragging) return;
    final selectedIndex = _activeIndex;
    setState(() {
      _isDragging = false;
      _dragFraction = null;
    });
    if (activate && selectedIndex >= 0 && selectedIndex < widget.items.length) {
      widget.items[selectedIndex].onActivate();
    }
  }

  void _handleTap(int index) {
    _triggerHaptic();
    setState(() {
      _activeIndex = index;
      _isDragging = false;
      _dragFraction = null;
    });
    widget.items[index].onActivate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final glassOn = context.select<GameSettingsService, bool>(
      (s) => s.liquidGlassEnabled,
    );
    final count = widget.items.length;

    return LiquidGlassSurface(
      borderRadius: 28,
      blurSigma: 22,
      depth: 1.22,
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final innerWidth = constraints.maxWidth;
          final slotWidth = count > 0 ? innerWidth / count : innerWidth;
          final positionFraction = _dragFraction ?? _activeIndex.toDouble();
          final lensLeft = (positionFraction * slotWidth).clamp(
            0.0,
            (innerWidth - slotWidth).clamp(0.0, double.infinity),
          );

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (details) {
              _updateDrag(details.localPosition.dx, innerWidth);
            },
            onHorizontalDragUpdate: (details) {
              _updateDrag(details.localPosition.dx, innerWidth);
            },
            onHorizontalDragEnd: (_) => _finishDrag(activate: true),
            onHorizontalDragCancel: () => _finishDrag(activate: false),
            child: SizedBox(
              height: 58,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Gliding Convex Optical Liquid Lens Indicator
                  AnimatedPositioned(
                    duration:
                        _isDragging
                            ? const Duration(milliseconds: 45)
                            : const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    left: lensLeft,
                    top: 1,
                    bottom: 1,
                    width: slotWidth,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 160),
                      scale: _isDragging ? 1.08 : 1.0,
                      child:
                          glassOn
                              ? LiquidGlassSurface(
                                borderRadius: 22,
                                enableBackdropBlur: false,
                                depth: _isDragging ? 1.24 : 1.05,
                                tintColor: Color.lerp(
                                  Colors.white,
                                  theme.iconColor,
                                  0.20,
                                ),
                                child: const SizedBox.expand(),
                              )
                              : DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  color: theme.iconColor.withValues(
                                    alpha: 0.14,
                                  ),
                                  border: Border.all(
                                    color: theme.iconColor.withValues(
                                      alpha: 0.35,
                                    ),
                                    width: 1.2,
                                  ),
                                ),
                              ),
                    ),
                  ),

                  // 4 Interactive Tab Items
                  Row(
                    children: List.generate(count, (index) {
                      final item = widget.items[index];
                      final isHighlighted = index == _activeIndex;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _handleTap(index),
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 160),
                            scale:
                                isHighlighted
                                    ? (_isDragging ? 1.12 : 1.04)
                                    : 0.96,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  item.icon,
                                  color:
                                      isHighlighted
                                          ? theme.iconColor
                                          : theme.textColor.withValues(
                                            alpha: 0.78,
                                          ),
                                  size: 23,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight:
                                        isHighlighted
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                    color: theme.textColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
