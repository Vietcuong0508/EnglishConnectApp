import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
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

/// Popular Store game style (Duolingo Match Madness):
/// 3 waves x 6 pairs linking English words (with audio) to visual Vietnamese meanings.
class MatchPairsScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;

  const MatchPairsScreen({super.key, this.topicName, this.difficulty});

  @override
  State<MatchPairsScreen> createState() => _MatchPairsScreenState();
}

class _MatchPairsScreenState extends State<MatchPairsScreen>
    with ModeSpotlightMixin<MatchPairsScreen> {
  static const int _totalWaves = 3;
  static const int _pairsPerWave = 6;

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final FlutterTts _tts = FlutterTts();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  Timer? _elapsedTimer;
  Timer? _mismatchTimer;

  bool _isLoading = true;
  bool _isFinished = false;
  bool _isNewRecord = false;

  List<WordModel> _pool = [];
  List<WordModel> _leftWords = [];
  List<WordModel> _rightMeanings = [];
  final Set<String> _matchedWordKeys = {};

  String? _selectedLeftKey;
  String? _selectedRightKey;
  String? _mismatchLeftKey;
  String? _mismatchRightKey;

  int _wave = 1;
  int _score = 0;
  int _speedBonus = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _mistakes = 0;
  int _elapsedSeconds = 0;
  final ValueNotifier<int> _elapsedNotifier = ValueNotifier<int>(0);
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _mismatchShake = 0;
  bool _isTransitioningWave = false;
  Timer? _waveTimer;

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _startNewGame();
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _mismatchTimer?.cancel();
    _waveTimer?.cancel();
    _elapsedNotifier.dispose();
    _juiceController.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  String _keyOf(WordModel w) => w.word.trim().toLowerCase();

  Future<void> _startNewGame() async {
    _elapsedTimer?.cancel();
    _mismatchTimer?.cancel();
    _waveTimer?.cancel();
    _isTransitioningWave = false;
    _elapsedSeconds = 0;
    _elapsedNotifier.value = 0;

    setState(() {
      _isLoading = true;
      _isFinished = false;
      _isNewRecord = false;
      _wave = 1;
      _score = 0;
      _speedBonus = 0;
      _combo = 0;
      _bestCombo = 0;
      _mistakes = 0;
      _matchedWordKeys.clear();
      _selectedLeftKey = null;
      _selectedRightKey = null;
      _mismatchLeftKey = null;
      _mismatchRightKey = null;
    });

    var pool = await _wordService.getWordPool(
      topicName: widget.topicName,
      difficulty: widget.difficulty,
    );
    if (pool.length < _pairsPerWave) {
      final fallback = await _wordService.getWordPool(
        difficulty: widget.difficulty,
      );
      final seen = pool.map(_keyOf).toSet();
      for (final w in fallback) {
        if (seen.add(_keyOf(w))) pool.add(w);
      }
    }
    if (pool.length < _pairsPerWave) {
      pool = await _wordService.getWordPool();
    }

    if (!mounted) return;
    _pool = List<WordModel>.from(pool)..shuffle(_random);
    _prepareWave(1);
    setState(() => _isLoading = false);

    if (_pool.isNotEmpty) {
      _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _isFinished) return;
        _elapsedSeconds++;
        _elapsedNotifier.value = _elapsedSeconds;
      });
    }
  }

  void _prepareWave(int waveNumber) {
    if (_pool.isEmpty) return;
    final startIdx = ((waveNumber - 1) * _pairsPerWave) % _pool.length;
    final picked = <WordModel>[];
    final usedMeanings = <String>{};

    for (int offset = 0; offset < _pool.length && picked.length < _pairsPerWave; offset++) {
      final candidate = _pool[(startIdx + offset) % _pool.length];
      final mKey = candidate.meaning.trim().toLowerCase();
      if (mKey.isNotEmpty && usedMeanings.add(mKey)) {
        picked.add(candidate);
      }
    }

    final left = List<WordModel>.from(picked)..shuffle(_random);
    final right = List<WordModel>.from(picked)..shuffle(_random);

    setState(() {
      _wave = waveNumber;
      _leftWords = left;
      _rightMeanings = right;
      _matchedWordKeys.clear();
      _selectedLeftKey = null;
      _selectedRightKey = null;
      _mismatchLeftKey = null;
      _mismatchRightKey = null;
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

  void _onTapLeft(WordModel word) {
    final key = _keyOf(word);
    if (_isFinished || _isTransitioningWave || _matchedWordKeys.contains(key)) {
      return;
    }
    _speakWord(word.word);
    setState(() {
      _mismatchLeftKey = null;
      _mismatchRightKey = null;
      _selectedLeftKey = key;
    });
    _evaluateSelection();
  }

  void _onTapRight(WordModel word) {
    final key = _keyOf(word);
    if (_isFinished || _isTransitioningWave || _matchedWordKeys.contains(key)) {
      return;
    }
    setState(() {
      _mismatchLeftKey = null;
      _mismatchRightKey = null;
      _selectedRightKey = key;
    });
    _evaluateSelection();
  }

  Future<void> _evaluateSelection() async {
    final left = _selectedLeftKey;
    final right = _selectedRightKey;
    if (left == null || right == null) return;

    if (left == right) {
      _playFeedback(true);
      final matchedModel = _leftWords.firstWhere((w) => _keyOf(w) == left);
      final nextCombo = _combo + 1;
      final mult = nextCombo >= 6 ? 3 : (nextCombo >= 3 ? 2 : 1);
      final pts = (15 * mult * matchedModel.difficulty.xpMultiplier).round();

      setState(() {
        _matchedWordKeys.add(left);
        _selectedLeftKey = null;
        _selectedRightKey = null;
        _combo = nextCombo;
        if (_combo > _bestCombo) _bestCombo = _combo;
        _score += pts;
      });
      _juiceController.burst(
        label: mult > 1 ? '🃏 +$pts • x$mult 🔥' : '🃏 +$pts',
        color: const Color(0xFF0D9488),
      );

      PlayerStatsService.instance.recordCorrectWord(
        matchedModel.word,
        difficulty: matchedModel.difficulty,
      );

      if (_matchedWordKeys.length >= _leftWords.length) {
        if (_wave < _totalWaves) {
          _isTransitioningWave = true;
          final nextWave = _wave + 1;
          _waveTimer?.cancel();
          _waveTimer = Timer(const Duration(milliseconds: 420), () {
            if (!mounted) return;
            _isTransitioningWave = false;
            _prepareWave(nextWave);
          });
        } else {
          await _finishGame();
        }
      }
    } else {
      _playFeedback(false);
      PlayerStatsService.instance.recordWrongAttempt();
      setState(() {
        _combo = 0;
        _mistakes++;
        _mismatchShake++;
        _mismatchLeftKey = left;
        _mismatchRightKey = right;
        _selectedLeftKey = null;
        _selectedRightKey = null;
      });
      _mismatchTimer?.cancel();
      _mismatchTimer = Timer(const Duration(milliseconds: 520), () {
        if (!mounted) return;
        setState(() {
          _mismatchLeftKey = null;
          _mismatchRightKey = null;
        });
      });
    }
  }

  Future<void> _finishGame() async {
    _elapsedTimer?.cancel();
    _mismatchTimer?.cancel();
    if (_isFinished) return;

    final bonus = (120 - _elapsedSeconds).clamp(0, 90);
    final totalScore = _score + bonus;
    final isNew = await PlayerStatsService.instance.recordMatchPairsFinished(
      totalScore,
    );
    if (!mounted) return;

    setState(() {
      _speedBonus = bonus;
      _score = totalScore;
      _isFinished = true;
      _isNewRecord = isNew;
    });
    _leftConfetti.play();
    _rightConfetti.play();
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
            centerTitle: true,
            title: Text(Strings.modeMatchTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.matchPairs,
                      onStartInteractiveTour:
                          () => launchModeSpotlight(GameModeType.matchPairs),
                    ),
              ),
              IconButton(
                tooltip: Strings.playAgain,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _startNewGame,
              ),
            ],
          ),
          body: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child:
                  _isLoading
                      ? ScreenLoadingView(
                        key: const ValueKey('loading'),
                        emoji: '🃏',
                        title: Strings.modeMatchTitle,
                      )
                      : _isFinished
                      ? KeyedSubtree(
                        key: const ValueKey('summary'),
                        child: _buildSummary(theme, stats),
                      )
                      : KeyedSubtree(
                        key: const ValueKey('play'),
                        child: _buildBoard(theme),
                      ),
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

  Widget _buildBoard(ThemeColors theme) {
    scheduleModeSpotlightOnce(GameModeType.matchPairs);
    final pairsLeft = (_leftWords.length - _matchedWordKeys.length).clamp(0, _pairsPerWave);

    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                child: Column(
                  children: [
                    // HUD Bar (Wrap prevents overflow on narrow screens / long translations)
                    Container(
                      key: spotlightStep3Key,
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.cardColor.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: theme.borderColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _hudChip(
                            '🌊 ${Strings.waveLabel} $_wave/$_totalWaves',
                            Colors.teal.shade700,
                          ),
                          ValueListenableBuilder<int>(
                            valueListenable: _elapsedNotifier,
                            builder: (_, sec, __) {
                              return _hudChip(
                                '⏱️ ${sec}s',
                                Colors.indigo.shade700,
                              );
                            },
                          ),
                          _hudChip(
                            '⭐ $_score',
                            theme.iconColor,
                          ),
                          if (_combo >= 2)
                            _hudChip('🔥 x$_combo', Colors.deepOrange)
                          else
                            _hudChip(
                              '🃏 $pairsLeft',
                              Colors.blueGrey.shade700,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Two-column Match Grid (shakes smoothly on mismatch)
                    Expanded(
                      child: JuiceShake(
                        trigger: _mismatchShake,
                        amplitude: 7.5,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ListView.separated(
                                key: spotlightStep1Key,
                                itemCount: _leftWords.length,
                                separatorBuilder:
                                    (_, __) => const SizedBox(height: 10),
                                itemBuilder: (_, index) {
                                  final item = _leftWords[index];
                                  return _buildWordTile(item, theme);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ListView.separated(
                                key: spotlightStep2Key,
                                itemCount: _rightMeanings.length,
                                separatorBuilder:
                                    (_, __) => const SizedBox(height: 10),
                                itemBuilder: (_, index) {
                                  final item = _rightMeanings[index];
                                  return _buildMeaningTile(item, theme);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const AdBannerPlaceholder(),
      ],
    );
  }

  Widget _hudChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildWordTile(WordModel item, ThemeColors theme) {
    final key = _keyOf(item);
    final isMatched = _matchedWordKeys.contains(key);
    final isSelected = _selectedLeftKey == key;
    final isMismatch = _mismatchLeftKey == key;

    Color bg = theme.cardColor.withValues(alpha: 0.96);
    Color border = theme.borderColor.withValues(alpha: 0.45);
    if (isMatched) {
      bg = Colors.green.shade50;
      border = Colors.green.shade500;
    } else if (isMismatch) {
      bg = Colors.red.shade50;
      border = Colors.red.shade500;
    } else if (isSelected) {
      bg = Colors.teal.shade50;
      border = Colors.teal.shade600;
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 240),
      opacity: isMatched ? 0.36 : 1.0,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        elevation: isSelected ? 5 : 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isMatched ? null : () => _onTapLeft(item),
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: border,
                width: isSelected || isMismatch ? 2.4 : 1.4,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isMatched
                      ? Icons.check_circle_rounded
                      : Icons.volume_up_rounded,
                  size: 18,
                  color:
                      isMatched
                          ? Colors.green.shade600
                          : Colors.teal.shade600,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.word,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.textColor,
                        ),
                      ),
                      if (item.pronunciation.isNotEmpty)
                        Text(
                          item.pronunciation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textColor.withValues(alpha: 0.62),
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
    );
  }

  Widget _buildMeaningTile(WordModel item, ThemeColors theme) {
    final key = _keyOf(item);
    final isMatched = _matchedWordKeys.contains(key);
    final isSelected = _selectedRightKey == key;
    final isMismatch = _mismatchRightKey == key;

    Color bg = theme.cardColor.withValues(alpha: 0.96);
    Color border = theme.borderColor.withValues(alpha: 0.45);
    if (isMatched) {
      bg = Colors.green.shade50;
      border = Colors.green.shade500;
    } else if (isMismatch) {
      bg = Colors.red.shade50;
      border = Colors.red.shade500;
    } else if (isSelected) {
      bg = Colors.teal.shade50;
      border = Colors.teal.shade600;
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 240),
      opacity: isMatched ? 0.36 : 1.0,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        elevation: isSelected ? 5 : 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isMatched ? null : () => _onTapRight(item),
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: border,
                width: isSelected || isMismatch ? 2.4 : 1.4,
              ),
            ),
            child: Row(
              children: [
                WordVisualCard(
                  word: item.word,
                  meaning: item.meaning,
                  size: WordVisualSize.compact,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.meaning,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: theme.textColor,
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

  Widget _buildSummary(ThemeColors theme, PlayerStatsService stats) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24, borderColor: Colors.teal.shade400, borderWidth: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🃏✨', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 8),
              Text(
                Strings.matchComplete,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: theme.textColor,
                ),
              ),
              if (_isNewRecord) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade700,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '🏆 ${Strings.newRecord}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  _summaryStat(Strings.score, '$_score', Colors.teal.shade700),
                  _summaryStat(
                    Strings.speedBonus,
                    '+$_speedBonus',
                    Colors.green.shade700,
                  ),
                  _summaryStat(
                    Strings.timeElapsed,
                    '${_elapsedSeconds}s',
                    Colors.indigo,
                  ),
                  _summaryStat(
                    Strings.mistakesLabel,
                    '$_mistakes',
                    Colors.red.shade600,
                  ),
                  _summaryStat(
                    Strings.bestScore,
                    '${stats.bestMatchScore}',
                    Colors.amber.shade800,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(Strings.backHome),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal.shade600,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _startNewGame,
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

  Widget _summaryStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }
}
