import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/widgets/ad_banner_placeholder.dart';
import 'package:english_connect/ui/widgets/firework_effect.dart';
import 'package:english_connect/ui/widgets/game_juice_fx.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:english_connect/ui/widgets/mode_spotlight_demos.dart';
import 'package:english_connect/ui/widgets/word_visual_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

/// Arena tiers scaling entry fee, coin reward, and opponent skill.
class PkArenaTier {
  final String id;
  final String leagueKey;
  final String emoji;
  final int entryCoins;
  final int winRewardCoins;
  final WordDifficulty? difficulty;
  final double rivalAccuracy;
  final int minReplyMs;
  final int maxReplyMs;
  final Color color;

  const PkArenaTier({
    required this.id,
    required this.leagueKey,
    required this.emoji,
    required this.entryCoins,
    required this.winRewardCoins,
    required this.difficulty,
    required this.rivalAccuracy,
    required this.minReplyMs,
    required this.maxReplyMs,
    required this.color,
  });
}

class PkOpponent {
  final String id;
  final String name;
  final String avatarEmoji;
  final int trophies;
  final bool isPro;

  const PkOpponent({
    required this.id,
    required this.name,
    required this.avatarEmoji,
    required this.trophies,
    this.isPro = false,
  });
}

class PkQuestion {
  final WordModel target;
  final List<WordModel> options;
  const PkQuestion({required this.target, required this.options});
}

/// Online-Ready PK match repository abstraction.
/// Swap [BotPkMatchRepository] with a Firestore / WebSocket implementation
/// to launch real-time PvP multiplayer without changing UI state logic.
abstract class PkMatchRepository {
  Future<PkOpponent> findOpponent(PkArenaTier tier);
  Future<List<PkQuestion>> generateMatchQuestions(
    PkArenaTier tier, {
    String? topicName,
    int rounds = 7,
  });
}

class BotPkMatchRepository implements PkMatchRepository {
  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();

  static const List<PkOpponent> _botPool = [
    PkOpponent(id: 'b1', name: 'Minh Anh', avatarEmoji: '🦉', trophies: 520, isPro: true),
    PkOpponent(id: 'b2', name: 'Alex Chen', avatarEmoji: '🚀', trophies: 410, isPro: true),
    PkOpponent(id: 'b3', name: 'Hoàng Nam', avatarEmoji: '🦁', trophies: 330),
    PkOpponent(id: 'b4', name: 'Linh Chi', avatarEmoji: '🦄', trophies: 265, isPro: true),
    PkOpponent(id: 'b5', name: 'Tuấn Kiệt', avatarEmoji: '🦊', trophies: 195),
    PkOpponent(id: 'b6', name: 'Hana Pham', avatarEmoji: '🐼', trophies: 130),
  ];

  @override
  Future<PkOpponent> findOpponent(PkArenaTier tier) async {
    await Future.delayed(const Duration(milliseconds: 1250));
    final bot = _botPool[_random.nextInt(_botPool.length)];
    final bonus = tier.entryCoins * 3;
    return PkOpponent(
      id: bot.id,
      name: bot.name,
      avatarEmoji: bot.avatarEmoji,
      trophies: (bot.trophies + bonus - 60 + _random.nextInt(90)).clamp(60, 999),
      isPro: bot.isPro,
    );
  }

  @override
  Future<List<PkQuestion>> generateMatchQuestions(
    PkArenaTier tier, {
    String? topicName,
    int rounds = 7,
  }) async {
    var pool = await _wordService.getWordPool(
      topicName: topicName,
      difficulty: tier.difficulty,
    );
    if (pool.length < rounds + 4) {
      final fallback = await _wordService.getWordPool(
        difficulty: tier.difficulty,
      );
      final seen = pool.map((w) => w.word.toLowerCase()).toSet();
      for (final w in fallback) {
        if (seen.add(w.word.toLowerCase())) pool.add(w);
      }
    }
    if (pool.length < rounds + 4) {
      pool = await _wordService.getWordPool();
    }

    final shuffledTargets = List<WordModel>.from(pool)..shuffle(_random);
    final selected = shuffledTargets.take(rounds).toList();
    final questions = <PkQuestion>[];

    for (final target in selected) {
      final usedMeanings = <String>{target.meaning.trim().toLowerCase()};
      final distractors = <WordModel>[];
      final candidates = List<WordModel>.from(pool)..shuffle(_random);
      for (final c in candidates) {
        if (distractors.length >= 3) break;
        final m = c.meaning.trim().toLowerCase();
        if (m.isNotEmpty && usedMeanings.add(m)) {
          distractors.add(c);
        }
      }
      final options = [target, ...distractors]..shuffle(_random);
      questions.add(PkQuestion(target: target, options: options));
    }
    return questions;
  }
}

enum _PkPhase { lobby, matchmaking, playing, result }

/// 1v1 Real-Time Speed Battle Arena with Trophy Leagues, Coin Wagers/Prizes,
/// and Online-Ready repository architecture.
class PkArenaScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;

  const PkArenaScreen({super.key, this.topicName, this.difficulty});

  @override
  State<PkArenaScreen> createState() => _PkArenaScreenState();
}

class _PkArenaScreenState extends State<PkArenaScreen>
    with ModeSpotlightMixin<PkArenaScreen> {
  static const int _totalRounds = 7;
  static const int _secondsPerRound = 10;

  static final List<PkArenaTier> _tiers = [
    PkArenaTier(
      id: 'bronze',
      leagueKey: 'pk_league_bronze',
      emoji: '🥉',
      entryCoins: 0,
      winRewardCoins: 40,
      difficulty: WordDifficulty.easy,
      rivalAccuracy: 0.62,
      minReplyMs: 3200,
      maxReplyMs: 6500,
      color: Colors.brown.shade600,
    ),
    PkArenaTier(
      id: 'silver',
      leagueKey: 'pk_league_silver',
      emoji: '🥈',
      entryCoins: 20,
      winRewardCoins: 80,
      difficulty: null,
      rivalAccuracy: 0.74,
      minReplyMs: 2400,
      maxReplyMs: 5200,
      color: Colors.blueGrey.shade600,
    ),
    PkArenaTier(
      id: 'gold',
      leagueKey: 'pk_league_gold',
      emoji: '🥇',
      entryCoins: 40,
      winRewardCoins: 140,
      difficulty: WordDifficulty.medium,
      rivalAccuracy: 0.82,
      minReplyMs: 1800,
      maxReplyMs: 4200,
      color: Colors.amber.shade800,
    ),
    PkArenaTier(
      id: 'diamond',
      leagueKey: 'pk_league_diamond',
      emoji: '💎',
      entryCoins: 60,
      winRewardCoins: 220,
      difficulty: WordDifficulty.hard,
      rivalAccuracy: 0.88,
      minReplyMs: 1500,
      maxReplyMs: 3600,
      color: Colors.purple.shade700,
    ),
  ];

  final PkMatchRepository _repository = BotPkMatchRepository();
  final Random _random = Random();
  final FlutterTts _tts = FlutterTts();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  _PkPhase _phase = _PkPhase.lobby;
  int _selectedTierIndex = 0;
  PkOpponent? _opponent;
  List<PkQuestion> _questions = [];

  int _roundIndex = 0;
  int _myScore = 0;
  int _rivalScore = 0;
  int _remainingMs = _secondsPerRound * 1000;
  final ValueNotifier<double> _timeProgressNotifier = ValueNotifier<double>(1.0);
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _wrongShake = 0;
  bool _isStartingMatch = false;

  int? _mySelectedIndex;
  bool _rivalAnswered = false;
  int _rivalRoundGain = 0;
  int _myRoundGain = 0;
  bool _roundLocked = false;

  int _trophyDelta = 0;
  int _coinReward = 0;
  int _xpReward = 0;

  Timer? _roundTimer;
  Timer? _rivalTimer;
  Timer? _advanceTimer;

  PkArenaTier get _tier => _tiers[_selectedTierIndex];
  PkQuestion? get _currentQuestion =>
      _questions.isNotEmpty && _roundIndex < _questions.length
          ? _questions[_roundIndex]
          : null;

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    if (widget.difficulty == WordDifficulty.medium) {
      _selectedTierIndex = 2;
    } else if (widget.difficulty == WordDifficulty.hard) {
      _selectedTierIndex = 3;
    }
  }

  @override
  void dispose() {
    _cancelTimers();
    _timeProgressNotifier.dispose();
    _juiceController.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  void _cancelTimers() {
    _roundTimer?.cancel();
    _rivalTimer?.cancel();
    _advanceTimer?.cancel();
  }

  Future<void> _startMatchmaking() async {
    if (_phase != _PkPhase.lobby || _isStartingMatch) return;
    _isStartingMatch = true;
    try {
      final econ = MonetizationService.instance;
      if (_tier.entryCoins > 0) {
        final paid = await econ.spendCoins(_tier.entryCoins);
        if (!paid) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..removeCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(Strings.notEnoughCoins),
                action: SnackBarAction(
                  label: Strings.shop,
                  onPressed:
                      () => Navigator.pushNamed(context, RouteNames.shopView),
                ),
              ),
            );
          return;
        }
      }

      if (!mounted) return;
      setState(() {
        _phase = _PkPhase.matchmaking;
        _myScore = 0;
        _rivalScore = 0;
        _roundIndex = 0;
      });

      final results = await Future.wait([
        _repository.findOpponent(_tier),
        _repository.generateMatchQuestions(
          _tier,
          topicName: widget.topicName,
          rounds: _totalRounds,
        ),
      ]);

      if (!mounted) return;
      _opponent = results[0] as PkOpponent;
      _questions = results[1] as List<PkQuestion>;

      setState(() => _phase = _PkPhase.playing);
      if (_questions.isNotEmpty) {
        _startRound(0);
      }
    } finally {
      _isStartingMatch = false;
    }
  }

  void _startRound(int index) {
    _cancelTimers();
    if (index < 0 || index >= _questions.length) return;
    _remainingMs = _secondsPerRound * 1000;
    _timeProgressNotifier.value = 1.0;
    setState(() {
      _roundIndex = index;
      _mySelectedIndex = null;
      _rivalAnswered = false;
      _rivalRoundGain = 0;
      _myRoundGain = 0;
      _roundLocked = false;
    });

    // Schedule AI rival response
    final replyMs =
        _tier.minReplyMs +
        _random.nextInt((_tier.maxReplyMs - _tier.minReplyMs).clamp(500, 8000));
    final rivalCorrect = _random.nextDouble() < _tier.rivalAccuracy;

    _rivalTimer = Timer(Duration(milliseconds: replyMs), () {
      if (!mounted || _phase != _PkPhase.playing || _roundLocked) return;
      final gain =
          rivalCorrect
              ? (70 + (((_secondsPerRound * 1000 - replyMs) / (_secondsPerRound * 1000)) * 80))
                  .round()
                  .clamp(70, 150)
              : 0;
      setState(() {
        _rivalAnswered = true;
        _rivalRoundGain = gain;
        _rivalScore += gain;
      });
      if (_mySelectedIndex != null) {
        _concludeRound();
      }
    });

    _roundTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _phase != _PkPhase.playing) return;
      if (_remainingMs <= 100) {
        _remainingMs = 0;
        _timeProgressNotifier.value = 0.0;
        _concludeRound();
      } else {
        _remainingMs -= 100;
        _timeProgressNotifier.value =
            (_remainingMs / (_secondsPerRound * 1000)).clamp(0.0, 1.0);
      }
    });
  }

  Future<void> _speakWord(String word) async {
    try {
      await _tts.stop();
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(GameSettingsService.instance.speechRate);
      await _tts.speak(word);
    } catch (_) {}
  }

  Future<void> _playFeedback(bool correct) {
    return SoundEffectsService.instance.playFeedback(correct: correct);
  }

  void _onPickOption(int idx) {
    final q = _currentQuestion;
    if (q == null || _mySelectedIndex != null || _roundLocked) return;

    final isCorrect = q.options[idx].word == q.target.word;
    final gain =
        isCorrect
            ? (70 + ((_remainingMs / (_secondsPerRound * 1000)) * 80))
                .round()
                .clamp(70, 150)
            : 0;

    _playFeedback(isCorrect);
    if (isCorrect) {
      PlayerStatsService.instance.recordCorrectWord(
        q.target.word,
        difficulty: q.target.difficulty,
      );
    } else {
      PlayerStatsService.instance.recordWrongAttempt();
    }

    setState(() {
      _mySelectedIndex = idx;
      _myRoundGain = gain;
      _myScore += gain;
      if (!isCorrect) _wrongShake++;
    });
    if (isCorrect) {
      _juiceController.burst(
        label: gain >= 130 ? '⚡ FAST +$gain!' : '⚔️ +$gain',
        color: const Color(0xFF9333EA),
      );
    }

    if (_rivalAnswered) {
      _concludeRound();
    } else {
      // Wait briefly if rival is almost done, or lock round quickly for snappy UX
      _advanceTimer?.cancel();
      _advanceTimer = Timer(const Duration(milliseconds: 850), () {
        if (!mounted || _roundLocked) return;
        if (!_rivalAnswered) {
          final rivalCorrect = _random.nextDouble() < _tier.rivalAccuracy;
          final fallbackGain = rivalCorrect ? 85 : 0;
          setState(() {
            _rivalAnswered = true;
            _rivalRoundGain = fallbackGain;
            _rivalScore += fallbackGain;
          });
        }
        _concludeRound();
      });
    }
  }

  void _concludeRound() {
    if (_roundLocked) return;
    _cancelTimers();
    setState(() => _roundLocked = true);

    _advanceTimer = Timer(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      if (_roundIndex >= _questions.length - 1) {
        _finishMatch();
      } else {
        _startRound(_roundIndex + 1);
      }
    });
  }

  Future<void> _finishMatch() async {
    _cancelTimers();
    final int outcome = _myScore.compareTo(_rivalScore);
    final res = await PlayerStatsService.instance.recordPkMatchResult(
      outcome,
      rewardCoins: _tier.winRewardCoins,
    );
    if (!mounted) return;

    setState(() {
      _trophyDelta = res.trophyDelta;
      _coinReward = res.coinReward;
      _xpReward = res.xpReward;
      _phase = _PkPhase.result;
    });

    if (outcome >= 0) {
      _leftConfetti.play();
      _rightConfetti.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final stats = context.watch<PlayerStatsService>();
    final econ = context.watch<MonetizationService>();

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: theme.backgroundGradient),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            centerTitle: true,
            title: Text(Strings.modePkTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.pkArena,
                      onStartInteractiveTour:
                          () => launchModeSpotlight(GameModeType.pkArena),
                    ),
              ),
              IconButton(
                tooltip: Strings.leaderboard,
                icon: const Icon(Icons.emoji_events_rounded),
                onPressed:
                    () => Navigator.pushNamed(
                      context,
                      RouteNames.leaderboardView,
                    ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: switch (_phase) {
                    _PkPhase.lobby => _buildLobby(theme, stats, econ),
                    _PkPhase.matchmaking => _buildMatchmaking(theme, stats),
                    _PkPhase.playing => _buildBattle(theme, stats),
                    _PkPhase.result => _buildResult(theme, stats),
                  },
                ),
                if (_phase != _PkPhase.playing) const AdBannerPlaceholder(),
              ],
            ),
          ),
        ),
        FireworksEffect(
          leftController: _leftConfetti,
          rightController: _rightConfetti,
        ),
        JuiceBurstOverlay(controller: _juiceController),
      ],
    );
  }

  Widget _buildLobby(
    ThemeColors theme,
    PlayerStatsService stats,
    MonetizationService econ,
  ) {
    scheduleModeSpotlightOnce(GameModeType.pkArena);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          children: [
            // Online-Ready Player Arena Header
            Container(
              key: spotlightStep3Key,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.purple.shade800,
                    Colors.indigo.shade700,
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '🌐 ${Strings.pkOnlineReadyBadge}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        child: Text(
                          stats.avatarEmoji,
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stats.playerName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              stats.pkLeagueKey.tr(),
                              style: TextStyle(
                                color: Colors.amber.shade300,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '🏆 ${stats.pkTrophies}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${stats.pkWins}W - ${stats.pkLosses}L • 🪙 ${econ.coins}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            Text(
              Strings.pkTierSelect,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.textColor,
              ),
            ),
            const SizedBox(height: 10),

            RadioGroup<int>(
              key: spotlightStep1Key,
              groupValue: _selectedTierIndex,
              onChanged: (v) => setState(() => _selectedTierIndex = v ?? 0),
              child: Column(
                children: List.generate(_tiers.length, (i) {
                  final t = _tiers[i];
                  final selected = i == _selectedTierIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedTierIndex = i),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 18, borderColor: selected ? t.color : Colors.black12, borderWidth: selected ? 2.4 : 1.2),
                      child: Row(
                        children: [
                          Text(t.emoji, style: const TextStyle(fontSize: 30)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.leagueKey.tr(),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: theme.textColor,
                                  ),
                                ),
                                Text(
                                  '${Strings.pkEntryFee}: ${t.entryCoins == 0 ? Strings.pkFreeEntry : '🪙 ${t.entryCoins}'} • ${Strings.pkRewardLabel}: +🪙 ${t.winRewardCoins}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: theme.textColor.withValues(alpha: 0.72),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Radio<int>(
                            value: i,
                            activeColor: t.color,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 10),
            ElevatedButton.icon(
              key: spotlightStep2Key,
              style: ElevatedButton.styleFrom(
                backgroundColor: _tier.color,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: _startMatchmaking,
              icon: const Icon(Icons.flash_on_rounded, size: 24),
              label: Text(
                '${Strings.pkFindMatch} (${_tier.entryCoins == 0 ? Strings.pkFreeEntry : '🪙 ${_tier.entryCoins}'})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchmaking(ThemeColors theme, PlayerStatsService stats) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(28),
        decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(stats.avatarEmoji, style: const TextStyle(fontSize: 44)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    '⚔️',
                    style: TextStyle(fontSize: 34),
                  ),
                ),
                const SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(strokeWidth: 4),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              Strings.pkSearching,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: theme.textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBattle(ThemeColors theme, PlayerStatsService stats) {
    final q = _currentQuestion;
    if (q == null) return const SizedBox.shrink();
    final rival = _opponent!;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            children: [
              // Dual Scoreboard (You vs Rival)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 20, borderColor: _tier.color.withValues(alpha: 0.5), borderWidth: 1.6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Text(stats.avatarEmoji, style: const TextStyle(fontSize: 26)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      Strings.pkYou,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.textColor.withValues(alpha: 0.7),
                                      ),
                                    ),
                                    Text(
                                      '$_myScore',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.indigo.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _tier.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${Strings.pkRound} ${_roundIndex + 1}/$_totalRounds',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: _tier.color,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      rival.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.textColor.withValues(alpha: 0.7),
                                      ),
                                    ),
                                    Text(
                                      '$_rivalScore',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.purple.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(rival.avatarEmoji, style: const TextStyle(fontSize: 26)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ValueListenableBuilder<double>(
                        valueListenable: _timeProgressNotifier,
                        builder: (_, progress, __) {
                          return LinearProgressIndicator(
                            minHeight: 7,
                            value: progress,
                            backgroundColor: Colors.black12,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress < 0.3
                                  ? Colors.red.shade600
                                  : _tier.color,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _myRoundGain > 0 ? '+$_myRoundGain' : '',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          _rivalAnswered
                              ? '⚡ ${Strings.pkRivalAnswered} ${_rivalRoundGain > 0 ? '(+$_rivalRoundGain)' : ''}'
                              : '💭 ${Strings.pkRivalThinking}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color:
                                _rivalAnswered
                                    ? Colors.purple.shade700
                                    : theme.textColor.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Question Prompt Card
              JuiceShake(
                trigger: _wrongShake,
                child: JuiceCardSwitcher(
                  child: Container(
                    key: ValueKey<int>(_roundIndex),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    decoration: LiquidGlassSurface.decoration(
                      context,
                      theme,
                      borderRadius: 22,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                q.target.word,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  color: theme.textColor,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: Strings.pronounce,
                              icon: Icon(
                                Icons.volume_up_rounded,
                                color: _tier.color,
                              ),
                              onPressed: () => _speakWord(q.target.word),
                            ),
                          ],
                        ),
                        if (q.target.pronunciation.isNotEmpty)
                          Text(
                            q.target.pronunciation,
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.textColor.withValues(alpha: 0.65),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4 Visual Answer Options
              Expanded(
                child: ListView.separated(
                  itemCount: q.options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final opt = q.options[idx];
                    final isSelected = _mySelectedIndex == idx;
                    final isTarget = opt.word == q.target.word;
                    final showResult = _mySelectedIndex != null || _roundLocked;

                    Color bg = theme.cardColor.withValues(alpha: 0.95);
                    Color border = theme.borderColor.withValues(alpha: 0.4);
                    if (showResult && isTarget) {
                      bg = Colors.green.shade50;
                      border = Colors.green.shade600;
                    } else if (showResult && isSelected && !isTarget) {
                      bg = Colors.red.shade50;
                      border = Colors.red.shade600;
                    }

                    return Material(
                      color: bg,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap:
                            _mySelectedIndex == null && !_roundLocked
                                ? () => _onPickOption(idx)
                                : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: border,
                              width: showResult && (isTarget || isSelected) ? 2.2 : 1.3,
                            ),
                          ),
                          child: Row(
                            children: [
                              WordVisualCard(
                                word: opt.word,
                                meaning: opt.meaning,
                                size: WordVisualSize.compact,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  opt.meaning,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: theme.textColor,
                                  ),
                                ),
                              ),
                              if (showResult && isTarget)
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: Colors.green.shade600,
                                )
                              else if (showResult && isSelected)
                                Icon(
                                  Icons.cancel_rounded,
                                  color: Colors.red.shade600,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResult(ThemeColors theme, PlayerStatsService stats) {
    final won = _myScore > _rivalScore;
    final draw = _myScore == _rivalScore;
    final title =
        won
            ? Strings.pkVictory
            : (draw ? Strings.pkDraw : Strings.pkDefeat);
    final accent =
        won
            ? Colors.green.shade600
            : (draw ? Colors.amber.shade700 : Colors.red.shade600);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24, borderColor: accent, borderWidth: 2.2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                won ? '🏆⚔️' : (draw ? '🤝' : '💪'),
                style: const TextStyle(fontSize: 48),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      Text(stats.avatarEmoji, style: const TextStyle(fontSize: 32)),
                      Text(Strings.pkYou, style: const TextStyle(fontSize: 12)),
                      Text(
                        '$_myScore',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: theme.textColor,
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.deepOrange,
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        _opponent?.avatarEmoji ?? '🦉',
                        style: const TextStyle(fontSize: 32),
                      ),
                      Text(
                        _opponent?.name ?? 'Rival',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        '$_rivalScore',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: theme.textColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _rewardPill(
                    '🏆 ${_trophyDelta >= 0 ? '+$_trophyDelta' : '$_trophyDelta'}',
                    _trophyDelta >= 0 ? Colors.amber.shade800 : Colors.red.shade600,
                  ),
                  _rewardPill('🪙 +$_coinReward', Colors.orange.shade800),
                  _rewardPill('✨ +$_xpReward XP', Colors.indigo),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          () => Navigator.pushNamed(
                            context,
                            RouteNames.leaderboardView,
                          ),
                      icon: const Icon(Icons.leaderboard_rounded),
                      label: Text(Strings.leaderboard),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _tier.color,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => setState(() => _phase = _PkPhase.lobby),
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(Strings.playAgain),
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

  Widget _rewardPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
