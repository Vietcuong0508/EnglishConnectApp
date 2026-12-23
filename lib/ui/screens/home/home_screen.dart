import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart';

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
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.06,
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
    // Pause background Rive animation and Play button pulse when another screen covers Home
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

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
    required ThemeColors theme,
    required double size,
    double iconSize = 24,
    String? label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: theme.buttonColor,
          shape: CircleBorder(
            side: BorderSide(color: theme.borderColor, width: 2),
          ),
          elevation: 4,
          shadowColor: theme.shadowColor,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: theme.iconColor, size: iconSize),
            ),
          ),
        ),
        if (label != null)
          Container(
            margin: const EdgeInsets.only(top: 5),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildQuickModePill({
    required String emoji,
    required String label,
    required ThemeColors theme,
    required ResponsiveUi ui,
    required VoidCallback onTap,
    bool highlight = false,
    Color? accentBg,
  }) {
    final bg =
        accentBg ??
        (highlight
            ? theme.primaryColor.withValues(alpha: 0.95)
            : theme.cardColor.withValues(alpha: 0.94));
    final fg = accentBg != null ? Colors.white : theme.textColor;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: ui.isCompactPhone ? 42 : 46),
          padding: EdgeInsets.symmetric(
            horizontal: ui.isCompactPhone ? 12 : 14,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  accentBg != null
                      ? Colors.amber.shade200
                      : theme.borderColor.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                emoji,
                style: TextStyle(fontSize: ui.isCompactPhone ? 16 : 18),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: ui.isCompactPhone ? 12.5 : 13.5,
                  fontWeight: FontWeight.bold,
                  color: fg,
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

            // Center Play Button + Ergonomic Quick Modes Dock
            Align(
              alignment: Alignment.center,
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
                                color: theme.borderColor,
                                width: 4,
                              ),
                            ),
                            elevation: 8,
                            shadowColor: theme.shadowColor,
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
                                        size: ui.playButtonSize * 0.42,
                                        color: theme.iconColor,
                                      ),
                                      Text(
                                        Strings.play,
                                        style: TextStyle(
                                          fontSize: ui.fontSize(15),
                                          fontWeight: FontWeight.bold,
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
                      SizedBox(height: ui.isShortScreen ? 14 : 20),

                      // Quick-launch featured & top-Store modes
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildQuickModePill(
                            emoji: '🐉',
                            label: Strings.modeBossShort,
                            theme: theme,
                            ui: ui,
                            accentBg: Colors.red.shade700,
                            onTap: () => _navigateTo(RouteNames.bossRushView),
                          ),
                          _buildQuickModePill(
                            emoji: '🎙️',
                            label: Strings.modeSpeakShort,
                            theme: theme,
                            ui: ui,
                            onTap:
                                () => _navigateTo(RouteNames.speakPictureView),
                          ),
                          _buildQuickModePill(
                            emoji: '⚔️',
                            label: Strings.modePkShort,
                            theme: theme,
                            ui: ui,
                            onTap: () => _navigateTo(RouteNames.pkArenaView),
                          ),
                          _buildQuickModePill(
                            emoji: '🔍',
                            label: Strings.modeWordSearchShort,
                            theme: theme,
                            ui: ui,
                            onTap: () => _navigateTo(RouteNames.wordSearchView),
                          ),
                          _buildQuickModePill(
                            emoji: '🃏',
                            label: Strings.modeMatchShort,
                            theme: theme,
                            ui: ui,
                            onTap: () => _navigateTo(RouteNames.matchPairsView),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildQuickModePill(
                        emoji: '🎮',
                        label: '${Strings.gameModes} (10)',
                        theme: theme,
                        ui: ui,
                        highlight: true,
                        onTap: () => _navigateTo(RouteNames.gameModesView),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Top bar: Scoped Consumer2 HUD pill so coin/XP updates never rebuild Rive background
            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: ui.horizontalPadding,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Consumer2<PlayerStatsService, MonetizationService>(
                        builder: (_, stats, econ, __) {
                          return Material(
                            color: theme.cardColor.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(26),
                            elevation: 3,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(26),
                              onTap: () => _navigateTo(RouteNames.profileView),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: theme.borderColor.withValues(
                                      alpha: 0.6,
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
                                                    fontWeight: FontWeight.bold,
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
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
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
                      children: [
                        _buildCircleButton(
                          theme: theme,
                          icon: Icons.help_outline_rounded,
                          size: ui.topIconButtonSize,
                          iconSize: 23,
                          onTap: () => ModeGuideSheet.showAllModes(context),
                        ),
                        const SizedBox(width: 8),
                        _buildCircleButton(
                          theme: theme,
                          icon: Icons.settings_rounded,
                          size: ui.topIconButtonSize,
                          iconSize: 23,
                          onTap: () => _navigateTo(RouteNames.settingsView),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom dock: Ergonomic >= 48-58dp buttons
            Positioned(
              left: 0,
              right: 0,
              bottom: 18,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: ui.contentMaxWidth),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: ui.horizontalPadding,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildCircleButton(
                            theme: theme,
                            icon: Icons.manage_accounts_rounded,
                            size: ui.dockButtonSize,
                            iconSize: 25,
                            label: Strings.profile,
                            onTap: () => _navigateTo(RouteNames.profileView),
                          ),
                          _buildCircleButton(
                            theme: theme,
                            icon: Icons.emoji_events_rounded,
                            size: ui.dockButtonSize,
                            iconSize: 25,
                            label: Strings.leaderboard,
                            onTap:
                                () => _navigateTo(RouteNames.leaderboardView),
                          ),
                          _buildCircleButton(
                            theme: theme,
                            icon: Icons.storefront_rounded,
                            size: ui.dockButtonSize,
                            iconSize: 25,
                            label: Strings.shop,
                            onTap: () => _navigateTo(RouteNames.shopView),
                          ),
                          _buildCircleButton(
                            theme: theme,
                            icon: Icons.menu_book_rounded,
                            size: ui.dockButtonSize,
                            iconSize: 25,
                            label: Strings.topic,
                            onTap: () => _navigateTo(RouteNames.topicView),
                          ),
                        ],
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
