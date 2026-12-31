import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/core/data/built_in_vocabulary.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/widgets/ad_banner_placeholder.dart';
import 'package:english_connect/ui/widgets/game_juice_fx.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:english_connect/ui/widgets/mode_spotlight_demos.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class GameModesScreen extends StatefulWidget {
  const GameModesScreen({super.key});

  @override
  State<GameModesScreen> createState() => _GameModesScreenState();
}

class _GameModesScreenState extends State<GameModesScreen> {
  String? _selectedTopicName;
  WordDifficulty? _selectedDifficulty;
  List<TopicModel> _topics = [];
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    final defaults = BuiltInVocabulary.getDefaultTopics();
    final locals = await LocalTopicStorage.loadTopics();
    if (!mounted) return;
    setState(() {
      _topics = [...defaults, ...locals];
    });
  }

  Future<void> _openRoute(String routeName, {Object? arguments}) async {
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

  String _difficultyLabel(WordDifficulty? diff) {
    switch (diff) {
      case WordDifficulty.easy:
        return '🟢 ${Strings.difficultyEasy}';
      case WordDifficulty.medium:
        return '🟡 ${Strings.difficultyMedium}';
      case WordDifficulty.hard:
        return '🔴 ${Strings.difficultyHard}';
      case null:
        return Strings.difficultyAll;
    }
  }

  Map<String, dynamic> get _navArgs => {
    'topicName': _selectedTopicName,
    'difficulty': _selectedDifficulty,
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final stats = context.watch<PlayerStatsService>();
    final ui = ResponsiveUi.of(context);

    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.45);
    final double cardHeight = (118.0 * textScale).roundToDouble();

    final modeCards = <Widget>[
      // 1. What is this called? Viral Voice Pronunciation Challenge
      _ModeCard(
        key: const ValueKey<String>('mode_card_speakPicture'),
        emoji: '🎙️',
        title: Strings.modeSpeakTitle,
        description: Strings.modeSpeakDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.speakPicture).accentColor,
        badgeText: '🔥 Hot Voice • Speaking',
        theme: theme,
        onHelp:
            () => ModeGuideSheet.show(context, GameModeType.speakPicture),
        onTap:
            () => _openRoute(
              RouteNames.speakPictureView,
              arguments: _navArgs,
            ),
      ),

      // 2. 1v1 PK Arena
      _ModeCard(
        key: const ValueKey<String>('mode_card_pkArena'),
        emoji: '⚔️',
        title: Strings.modePkTitle,
        description: Strings.modePkDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.pkArena).accentColor,
        badgeText: '🏆 ${stats.pkTrophies} • 1v1',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.pkArena),
        onTap:
            () => _openRoute(
              RouteNames.pkArenaView,
              arguments: _navArgs,
            ),
      ),

      // 3. Word Search 8x8..10x10 (Top Store)
      _ModeCard(
        key: const ValueKey<String>('mode_card_wordSearch'),
        emoji: '🔍',
        title: Strings.modeWordSearchTitle,
        description: Strings.modeWordSearchDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.wordSearch).accentColor,
        badgeText: '⭐ ${Strings.topStoreBadge}',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.wordSearch),
        onTap:
            () => _openRoute(
              RouteNames.wordSearchView,
              arguments: _navArgs,
            ),
      ),

      // 4. Keyword Chain Crossword (Multi-phrase -> Vertical Keyword Column)
      _ModeCard(
        key: const ValueKey<String>('mode_card_keywordChain'),
        emoji: '🔑',
        title: Strings.modeKeywordChainTitle,
        description: Strings.modeKeywordChainDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.keywordChain).accentColor,
        badgeText: '✨ NEW • ${Strings.keywordColumnLabel}',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.keywordChain),
        onTap:
            () => _openRoute(
              RouteNames.keywordChainView,
              arguments: _navArgs,
            ),
      ),

      // 5. Sentence Context Builder (Top Store)
      _ModeCard(
        key: const ValueKey<String>('mode_card_sentenceBuilder'),
        emoji: '✍️',
        title: Strings.modeSentenceTitle,
        description: Strings.modeSentenceDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.sentenceBuilder).accentColor,
        badgeText: '⭐ ${Strings.topStoreBadge}',
        theme: theme,
        onHelp:
            () => ModeGuideSheet.show(context, GameModeType.sentenceBuilder),
        onTap:
            () => _openRoute(
              RouteNames.sentenceBuilderView,
              arguments: _navArgs,
            ),
      ),

      // 6. Match Pairs Madness
      _ModeCard(
        key: const ValueKey<String>('mode_card_matchPairs'),
        emoji: '🃏',
        title: Strings.modeMatchTitle,
        description: Strings.modeMatchDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.matchPairs).accentColor,
        badgeText:
            stats.bestMatchScore > 0
                ? '🏆 ${Strings.bestScore}: ${stats.bestMatchScore}'
                : '3 Waves • Visual',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.matchPairs),
        onTap:
            () => _openRoute(
              RouteNames.matchPairsView,
              arguments: _navArgs,
            ),
      ),

      // 7. Daily Wordle Challenge
      _ModeCard(
        key: const ValueKey<String>('mode_card_wordle'),
        emoji: '🧩',
        title: Strings.modeWordleTitle,
        description: Strings.modeWordleDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.wordle).accentColor,
        badgeText:
            stats.isDailyCompletedToday
                ? '✓ ${Strings.dailyDoneBadge}'
                : '🔥 ${Strings.dailyChallenge}',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.wordle),
        onTap: () {
          _openRoute(
            RouteNames.wordleView,
            arguments: {
              'topicName': _selectedTopicName,
              'difficulty': _selectedDifficulty,
              'dailyMode':
                  _selectedTopicName == null && _selectedDifficulty == null,
            },
          );
        },
      ),

      // 8. 60s Speed Blitz
      _ModeCard(
        key: const ValueKey<String>('mode_card_speedBlitz'),
        emoji: '⚡',
        title: Strings.modeBlitzTitle,
        description: Strings.modeBlitzDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.speedBlitz).accentColor,
        badgeText:
            stats.bestBlitzScore > 0
                ? '🏆 ${Strings.bestScore}: ${stats.bestBlitzScore}'
                : '60s • x3 Combo',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.speedBlitz),
        onTap:
            () => _openRoute(
              RouteNames.speedBlitzView,
              arguments: _navArgs,
            ),
      ),

      // 9. Listening Quiz (3 Hearts)
      _ModeCard(
        key: const ValueKey<String>('mode_card_listening'),
        emoji: '🎧',
        title: Strings.modeListeningTitle,
        description: Strings.modeListeningDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.listening).accentColor,
        badgeText: '❤️❤️❤️ Audio + 🐢',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.listening),
        onTap:
            () => _openRoute(
              RouteNames.listeningView,
              arguments: _navArgs,
            ),
      ),

      // 10. Classic Word Connect
      _ModeCard(
        key: const ValueKey<String>('mode_card_classic'),
        emoji: '🎯',
        title: Strings.modeClassicTitle,
        description: Strings.modeClassicDesc,
        accentColor: ModeSpotlightTheme.of(GameModeType.classic).accentColor,
        badgeText: _selectedDifficulty?.cefrLabel ?? 'A1–C1',
        theme: theme,
        onHelp: () => ModeGuideSheet.show(context, GameModeType.classic),
        onTap:
            () => _openRoute(
              RouteNames.gameView,
              arguments: _navArgs,
            ),
      ),
    ];

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: theme.backgroundGradient),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(Strings.gameModes),
            actions: [
              IconButton(
                tooltip: Strings.leaderboard,
                icon: const Icon(Icons.emoji_events_rounded),
                onPressed: () => _openRoute(RouteNames.leaderboardView),
              ),
              IconButton(
                tooltip: Strings.shop,
                icon: const Icon(Icons.storefront_rounded),
                onPressed: () => _openRoute(RouteNames.shopView),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: ui.modeGridColumns > 1 ? 940 : 680,
                      ),
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          ui.horizontalPadding,
                          8,
                          ui.horizontalPadding,
                          20,
                        ),
                        children: [
                          Text(
                            Strings.chooseModeSubtitle,
                            style: TextStyle(
                              fontSize: ui.fontSize(15),
                              fontWeight: FontWeight.w600,
                              color: theme.textColor.withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Difficulty selector chips
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final diff in <WordDifficulty?>[
                                  null,
                                  WordDifficulty.easy,
                                  WordDifficulty.medium,
                                  WordDifficulty.hard,
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(_difficultyLabel(diff)),
                                      selected: _selectedDifficulty == diff,
                                      onSelected: (_) {
                                        setState(
                                          () => _selectedDifficulty = diff,
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Topic selector chips
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ChoiceChip(
                                  label: Text(Strings.allTopics),
                                  selected: _selectedTopicName == null,
                                  onSelected: (_) {
                                    setState(() => _selectedTopicName = null);
                                  },
                                ),
                                const SizedBox(width: 8),
                                ..._topics.map((topic) {
                                  final isSelected =
                                      _selectedTopicName == topic.name;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(topic.name),
                                      selected: isSelected,
                                      onSelected: (_) {
                                        setState(
                                          () => _selectedTopicName = topic.name,
                                        );
                                      },
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // FEATURED SPECIAL MODE HERO BANNER: Boss Rush Tower!
                          _buildSpecialBossBanner(
                            context,
                            stats,
                            ui,
                            cardHeight,
                          ),
                          const SizedBox(height: 12),

                          // Responsive 1-col (phone) or 2-col (tablet/desktop) uniform grid
                          if (ui.modeGridColumns > 1)
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: modeCards.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    mainAxisExtent: cardHeight,
                                  ),
                              itemBuilder: (_, index) => modeCards[index],
                            )
                          else
                            for (final card in modeCards)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: SizedBox(
                                  height: cardHeight,
                                  child: card,
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
                const AdBannerPlaceholder(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSpecialBossBanner(
    BuildContext context,
    PlayerStatsService stats,
    ResponsiveUi ui,
    double cardHeight,
  ) {
    return SizedBox(
      key: const ValueKey<String>('mode_card_bossRush'),
      height: cardHeight,
      child: JuiceTactileCard(
        pressedScale: 0.975,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.red.shade700,
                Colors.deepOrange.shade700,
                Colors.amber.shade800,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.38),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () {
                _openRoute(
                  RouteNames.bossRushView,
                  arguments: _navArgs,
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: const Text('🐉', style: TextStyle(fontSize: 30)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade300,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '✨ ${Strings.specialModeBadge}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                              if (stats.bestBossStage > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${Strings.bossStage} ${stats.bestBossStage}/10',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Strings.modeBossTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: ui.fontSize(16),
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            Strings.modeBossDesc,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.25,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: Strings.howToPlay,
                      icon: const Icon(
                        Icons.help_outline_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed:
                          () => ModeGuideSheet.show(context, GameModeType.bossRush),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String description;
  final Color accentColor;
  final String badgeText;
  final ThemeColors theme;
  final VoidCallback onTap;
  final VoidCallback onHelp;

  const _ModeCard({
    super.key,
    required this.emoji,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.badgeText,
    required this.theme,
    required this.onTap,
    required this.onHelp,
  });

  @override
  Widget build(BuildContext context) {
    return JuiceTactileCard(
      pressedScale: 0.975,
      child: Container(
        decoration: LiquidGlassSurface.decoration(
          context,
          theme,
          borderRadius: 22,
          borderColor: accentColor.withValues(alpha: 0.45),
          borderWidth: 1.6,
        ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(emoji, style: const TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          height: 1.2,
                          fontWeight: FontWeight.bold,
                          color: theme.textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.25,
                          color: theme.textColor.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: Strings.howToPlay,
                  icon: Icon(
                    Icons.help_outline_rounded,
                    color: accentColor.withValues(alpha: 0.85),
                    size: 22,
                  ),
                  onPressed: onHelp,
                ),
                Icon(Icons.chevron_right_rounded, color: accentColor, size: 26),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
