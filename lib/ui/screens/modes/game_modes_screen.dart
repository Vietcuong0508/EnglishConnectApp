import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/core/data/built_in_vocabulary.dart';
import 'package:english_connect/models/model.dart';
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

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final stats = context.watch<PlayerStatsService>();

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
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    Text(
                      Strings.chooseModeSubtitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.textColor.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Difficulty selector chips (All / Easy A1-A2 / Medium B1-B2 / Hard C1)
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
                                  setState(() => _selectedDifficulty = diff);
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

                    // Mode 1: Daily Wordle Challenge
                    _ModeCard(
                      emoji: '🧩',
                      title: Strings.modeWordleTitle,
                      description: Strings.modeWordleDesc,
                      accentColor: Colors.green.shade600,
                      badgeText:
                          stats.isDailyCompletedToday
                              ? '✓ ${Strings.dailyDoneBadge}'
                              : '🔥 ${Strings.dailyChallenge}',
                      theme: theme,
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          RouteNames.wordleView,
                          arguments: {
                            'topicName': _selectedTopicName,
                            'difficulty': _selectedDifficulty,
                            'dailyMode':
                                _selectedTopicName == null &&
                                _selectedDifficulty == null,
                          },
                        );
                      },
                    ),

                    // Mode 2: 60s Speed Blitz
                    _ModeCard(
                      emoji: '⚡',
                      title: Strings.modeBlitzTitle,
                      description: Strings.modeBlitzDesc,
                      accentColor: Colors.deepOrange.shade600,
                      badgeText:
                          stats.bestBlitzScore > 0
                              ? '🏆 ${Strings.bestScore}: ${stats.bestBlitzScore}'
                              : '60s • x3 Combo',
                      theme: theme,
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          RouteNames.speedBlitzView,
                          arguments: {
                            'topicName': _selectedTopicName,
                            'difficulty': _selectedDifficulty,
                          },
                        );
                      },
                    ),

                    // Mode 3: Listening Quiz (3 Hearts)
                    _ModeCard(
                      emoji: '🎧',
                      title: Strings.modeListeningTitle,
                      description: Strings.modeListeningDesc,
                      accentColor: Colors.indigo.shade600,
                      badgeText: '❤️❤️❤️ Audio + 🐢',
                      theme: theme,
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          RouteNames.listeningView,
                          arguments: {
                            'topicName': _selectedTopicName,
                            'difficulty': _selectedDifficulty,
                          },
                        );
                      },
                    ),

                    // Mode 4: Classic Word Connect
                    _ModeCard(
                      emoji: '🎯',
                      title: Strings.modeClassicTitle,
                      description: Strings.modeClassicDesc,
                      accentColor: theme.iconColor,
                      badgeText:
                          _selectedDifficulty?.cefrLabel ?? 'A1–C1',
                      theme: theme,
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          RouteNames.gameView,
                          arguments: {
                            'topicName': _selectedTopicName,
                            'difficulty': _selectedDifficulty,
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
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

  const _ModeCard({
    required this.emoji,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.badgeText,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(emoji, style: const TextStyle(fontSize: 30)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: theme.textColor,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.textColor.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: accentColor, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
