import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart' show RiveAnimation;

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

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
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
    if (mounted && _isRouteVisible) {
      setState(() => _isRouteVisible = false);
    }
  }

  @override
  void didPopNext() {
    if (mounted && !_isRouteVisible) {
      setState(() => _isRouteVisible = true);
    }
    if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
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
    required IconData icon,
    required VoidCallback onTap,
    required ThemeColors theme,
    required double size,
    String? tooltip,
    bool active = true,
  }) {
    final button = Material(
      color: theme.cardColor.withValues(alpha: 0.92),
      shape: CircleBorder(
        side: BorderSide(
          color: theme.borderColor.withValues(alpha: 0.55),
          width: 1.5,
        ),
      ),
      elevation: 3,
      shadowColor: theme.shadowColor,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            color:
                active
                    ? theme.iconColor
                    : theme.textColor.withValues(alpha: 0.45),
            size: 22,
          ),
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip, child: button) : button;
  }

  Widget _buildDockItem({
    required IconData icon,
    required String label,
    required ThemeColors theme,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: theme.iconColor, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final ui = ResponsiveUi.of(context);

    // PopScope(canPop: false) prevents swiping back or pressing Back at root HomeScreen.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            // Isolated Rive background: paused completely when another route is open.
            Positioned.fill(
              child: RepaintBoundary(
                child: TickerMode(
                  enabled: _isRouteVisible,
                  child: const RiveAnimation.asset(
                    'assets/animations/big_ben_english.riv',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

            // Subtle top & bottom gradient scrim so controls stay crisp & calm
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

            // Center Hero: Iconic Play Button + Single Clean Game Modes CTA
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
                      RepaintBoundary(
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: Material(
                            color: theme.buttonColor,
                            shape: CircleBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 4,
                              ),
                            ),
                            elevation: 10,
                            shadowColor: Colors.black.withValues(alpha: 0.35),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => _navigateTo(RouteNames.gameView),
                              child: SizedBox(
                                width: ui.playButtonSize,
                                height: ui.playButtonSize,
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.play_arrow_rounded,
                                        size: ui.playButtonSize * 0.44,
                                        color: theme.iconColor,
                                      ),
                                      Text(
                                        Strings.play,
                                        style: TextStyle(
                                          fontSize: ui.fontSize(15),
                                          fontWeight: FontWeight.w900,
                                          color: theme.textColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Clean single primary CTA opening all 10 curated game modes
                      Material(
                        color: theme.cardColor.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(24),
                        elevation: 5,
                        shadowColor: Colors.black.withValues(alpha: 0.25),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => _navigateTo(RouteNames.gameModesView),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: theme.borderColor.withValues(
                                  alpha: 0.65,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '🎮',
                                  style: TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${Strings.gameModes} (10)',
                                  style: TextStyle(
                                    fontSize: 14.5,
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
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Clean Top Bar: Profile HUD Pill + 1-Tap Music Picker + Settings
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
                          return Material(
                            color: theme.cardColor.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(26),
                            elevation: 3,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(26),
                              onTap: () => _navigateTo(RouteNames.profileView),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 46,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: theme.borderColor.withValues(
                                      alpha: 0.55,
                                    ),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      stats.avatarEmoji,
                                      style: const TextStyle(fontSize: 22),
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
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: theme.textColor,
                                                  ),
                                                ),
                                              ),
                                              if (econ.isPro) ...[
                                                const SizedBox(width: 4),
                                                const Text(
                                                  '👑',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          Text(
                                            'LV ${stats.level} • 🪙 ${econ.coins}${stats.currentStreak > 0 ? ' • 🔥${stats.currentStreak}' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: theme.iconColor,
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

            // Unified Bottom Glass Dock: 4 tidy destinations without clutter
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
                      child: Material(
                        color: theme.cardColor.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(24),
                        elevation: 6,
                        shadowColor: Colors.black.withValues(alpha: 0.25),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: theme.borderColor.withValues(alpha: 0.50),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              _buildDockItem(
                                theme: theme,
                                icon: Icons.menu_book_rounded,
                                label: Strings.topic,
                                onTap: () => _navigateTo(RouteNames.topicView),
                              ),
                              _buildDockItem(
                                theme: theme,
                                icon: Icons.emoji_events_rounded,
                                label: Strings.leaderboard,
                                onTap:
                                    () =>
                                        _navigateTo(RouteNames.leaderboardView),
                              ),
                              _buildDockItem(
                                theme: theme,
                                icon: Icons.storefront_rounded,
                                label: Strings.shop,
                                onTap: () => _navigateTo(RouteNames.shopView),
                              ),
                              _buildDockItem(
                                theme: theme,
                                icon: Icons.help_outline_rounded,
                                label: Strings.howToPlay,
                                onTap:
                                    () => ModeGuideSheet.showAllModes(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
