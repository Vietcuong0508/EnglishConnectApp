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
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.08,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
    required ThemeColors theme,
    double size = 48,
    double iconSize = 24,
    String? label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: theme.buttonColor,
              shape: BoxShape.circle,
              border: Border.all(color: theme.borderColor, width: 2),
              boxShadow: [
                BoxShadow(
                  color: theme.shadowColor,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: theme.iconColor, size: iconSize),
          ),
        ),
        if (label != null)
          Container(
            margin: const EdgeInsets.only(top: 5),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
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
    required VoidCallback onTap,
    bool highlight = false,
  }) {
    return Material(
      color:
          highlight
              ? theme.primaryColor.withValues(alpha: 0.94)
              : theme.cardColor.withValues(alpha: 0.93),
      borderRadius: BorderRadius.circular(18),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: theme.borderColor.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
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
    final stats = context.watch<PlayerStatsService>();
    final econ = context.watch<MonetizationService>();

    return BaseView<HomeViewModel>(
      onViewModelReady: (_) {},
      builder: (context, viewModel, _) {
        return Scaffold(
          body: Stack(
            children: [
              const SizedBox.expand(
                child: RiveAnimation.asset(
                  'assets/animations/big_ben_english.riv',
                  fit: BoxFit.cover,
                ),
              ),

              // Center Play Button + Quick Trending Modes Dock
              Align(
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: _scaleAnimation,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(context, RouteNames.gameView);
                          },
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              color: theme.buttonColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.borderColor,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.shadowColor,
                                  blurRadius: 14,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.play_arrow_rounded,
                                    size: 46,
                                    color: theme.iconColor,
                                  ),
                                  Text(
                                    Strings.play,
                                    style: TextStyle(
                                      fontSize: 15,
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
                      const SizedBox(height: 20),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildQuickModePill(
                            emoji: '⚔️',
                            label: Strings.modePkShort,
                            theme: theme,
                            onTap:
                                () => Navigator.pushNamed(
                                  context,
                                  RouteNames.pkArenaView,
                                ),
                          ),
                          _buildQuickModePill(
                            emoji: '🃏',
                            label: Strings.modeMatchShort,
                            theme: theme,
                            onTap:
                                () => Navigator.pushNamed(
                                  context,
                                  RouteNames.matchPairsView,
                                ),
                          ),
                          _buildQuickModePill(
                            emoji: '⚡',
                            label: Strings.modeBlitzShort,
                            theme: theme,
                            onTap:
                                () => Navigator.pushNamed(
                                  context,
                                  RouteNames.speedBlitzView,
                                ),
                          ),
                          _buildQuickModePill(
                            emoji: '🎧',
                            label: Strings.modeListeningShort,
                            theme: theme,
                            onTap:
                                () => Navigator.pushNamed(
                                  context,
                                  RouteNames.listeningView,
                                ),
                          ),
                          _buildQuickModePill(
                            emoji: '🧩',
                            label:
                                stats.isDailyCompletedToday
                                    ? '${Strings.modeWordleShort} ✓'
                                    : Strings.modeWordleShort,
                            theme: theme,
                            onTap:
                                () => Navigator.pushNamed(
                                  context,
                                  RouteNames.wordleView,
                                  arguments: {'dailyMode': true},
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildQuickModePill(
                        emoji: '🎮',
                        label: Strings.gameModes,
                        theme: theme,
                        highlight: true,
                        onTap:
                            () => Navigator.pushNamed(
                              context,
                              RouteNames.gameModesView,
                            ),
                      ),
                    ],
                  ),
                ),
              ),

              // Top bar: Player HUD pill (with Coins & PRO) + Help & Settings buttons
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: GestureDetector(
                          onTap:
                              () => Navigator.pushNamed(
                                context,
                                RouteNames.profileView,
                              ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: theme.cardColor.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: theme.borderColor.withValues(alpha: 0.6),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.shadowColor.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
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
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: theme.textColor,
                                              ),
                                            ),
                                          ),
                                          if (econ.isPro) ...[
                                            const SizedBox(width: 4),
                                            const Text(
                                              '👑',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ],
                                        ],
                                      ),
                                      Text(
                                        'LV ${stats.level} • 🪙 ${econ.coins}${stats.currentStreak > 0 ? ' • 🔥${stats.currentStreak}' : ''}',
                                        style: TextStyle(
                                          fontSize: 11,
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
                      ),
                      const SizedBox(width: 8),
                      Row(
                        children: [
                          _buildCircleButton(
                            theme: theme,
                            icon: Icons.help_outline_rounded,
                            size: 42,
                            iconSize: 21,
                            onTap: () => ModeGuideSheet.showAllModes(context),
                          ),
                          const SizedBox(width: 8),
                          _buildCircleButton(
                            theme: theme,
                            icon: Icons.settings_rounded,
                            size: 42,
                            iconSize: 21,
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                RouteNames.settingsView,
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom dock: Profile, Leaderboard, Store, Topics
              Positioned(
                left: 14,
                right: 14,
                bottom: 20,
                child: SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCircleButton(
                        theme: theme,
                        icon: Icons.manage_accounts_rounded,
                        label: Strings.profile,
                        onTap: () {
                          Navigator.pushNamed(context, RouteNames.profileView);
                        },
                      ),
                      _buildCircleButton(
                        theme: theme,
                        icon: Icons.emoji_events_rounded,
                        label: Strings.leaderboard,
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            RouteNames.leaderboardView,
                          );
                        },
                      ),
                      _buildCircleButton(
                        theme: theme,
                        icon: Icons.storefront_rounded,
                        label: Strings.shop,
                        onTap: () {
                          Navigator.pushNamed(context, RouteNames.shopView);
                        },
                      ),
                      _buildCircleButton(
                        theme: theme,
                        icon: Icons.menu_book_rounded,
                        label: Strings.topic,
                        onTap: () {
                          Navigator.pushNamed(context, RouteNames.topicView);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
