import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/widgets/firework_effect.dart';
import 'package:english_connect/ui/widgets/game_juice_fx.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:english_connect/ui/widgets/mode_spotlight_demos.dart';
import 'package:english_connect/ui/widgets/word_visual_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

class SpeedBlitzScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;
  const SpeedBlitzScreen({super.key, this.topicName, this.difficulty});

  @override
  State<SpeedBlitzScreen> createState() => _SpeedBlitzScreenState();
}

class _SpeedBlitzScreenState extends State<SpeedBlitzScreen>
    with ModeSpotlightMixin<SpeedBlitzScreen> {
  static const int _initialSeconds = 60;

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final FlutterTts _tts = FlutterTts();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  Timer? _countdownTimer;
  Timer? _feedbackTimer;

  bool _isLoading = true;
  bool _isFinished = false;
  bool _isNewRecord = false;
  bool _locked = false;

  List<WordModel> _pool = [];
  WordModel? _currentWord;
  List<WordModel> _options = [];
  int? _selectedOptionIndex;
  bool _showBonusBanner = false;

  int _secondsLeft = _initialSeconds;
  final ValueNotifier<int> _secondsNotifier = ValueNotifier<int>(_initialSeconds);
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _wrongShake = 0;
  int _questionSeq = 0;
  int _score = 0;
  int _correctCount = 0;
  int _combo = 0;
  int _bestCombo = 0;

  int get _multiplier => _combo >= 6 ? 3 : (_combo >= 3 ? 2 : 1);

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _startNewGame();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _feedbackTimer?.cancel();
    _secondsNotifier.dispose();
    _juiceController.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  Future<void> _startNewGame() async {
    _countdownTimer?.cancel();
    _feedbackTimer?.cancel();
    _secondsLeft = _initialSeconds;
    _secondsNotifier.value = _initialSeconds;

    setState(() {
      _isLoading = true;
      _isFinished = false;
      _isNewRecord = false;
      _locked = false;
      _score = 0;
      _correctCount = 0;
      _combo = 0;
      _bestCombo = 0;
      _selectedOptionIndex = null;
      _showBonusBanner = false;
    });

    var pool = await _wordService.getWordPool(
      topicName: widget.topicName,
      difficulty: widget.difficulty,
    );
    if (pool.length < 4) {
      final allWords = await _wordService.getWordPool(
        difficulty: widget.difficulty,
      );
      final seen = pool.map((e) => e.word.toLowerCase()).toSet();
      for (final w in allWords) {
        if (seen.add(w.word.toLowerCase())) {
          pool.add(w);
        }
      }
    }
    if (pool.length < 4) {
      pool = await _wordService.getWordPool();
    }

    if (!mounted) return;
    _pool = pool;
    _nextQuestion();
    setState(() => _isLoading = false);

    if (_pool.isNotEmpty) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (_secondsLeft <= 1) {
          _secondsLeft = 0;
          _secondsNotifier.value = 0;
          _finishGame();
        } else {
          _secondsLeft--;
          _secondsNotifier.value = _secondsLeft;
        }
      });
    }
  }

  void _nextQuestion() {
    if (_pool.isEmpty) return;
    final target = _pool[_random.nextInt(_pool.length)];
    final distractors = <WordModel>[];
    final usedMeanings = <String>{target.meaning.trim().toLowerCase()};

    final shuffled = List<WordModel>.from(_pool)..shuffle(_random);
    for (final candidate in shuffled) {
      if (distractors.length >= 3) break;
      final meaningKey = candidate.meaning.trim().toLowerCase();
      if (meaningKey.isNotEmpty && usedMeanings.add(meaningKey)) {
        distractors.add(candidate);
      }
    }

    final options = [target, ...distractors]..shuffle(_random);
    setState(() {
      _currentWord = target;
      _options = options;
      _selectedOptionIndex = null;
      _locked = false;
    });
  }

  Future<void> _speakCurrentWord() async {
    final word = _currentWord?.word;
    if (word == null || word.isEmpty) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(GameSettingsService.instance.speechRate);
      await _tts.speak(word);
    } catch (_) {}
  }

  Future<void> _playFeedback(bool correct) {
    return SoundEffectsService.instance.playFeedback(correct: correct);
  }

  Future<void> _onOptionTap(int index) async {
    if (_locked || _isFinished || _currentWord == null) return;
    final chosen = _options[index];
    final isCorrect = chosen.word == _currentWord!.word;

    setState(() {
      _locked = true;
      _selectedOptionIndex = index;
    });

    _playFeedback(isCorrect);

    if (isCorrect) {
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
      final points =
          (10 * _multiplier * _currentWord!.difficulty.xpMultiplier).round();
      final earnedTimeBonus = _combo % 3 == 0;

      setState(() {
        _score += points;
        _correctCount++;
        if (earnedTimeBonus) {
          _secondsLeft = (_secondsLeft + 2).clamp(0, 99);
          _secondsNotifier.value = _secondsLeft;
          _showBonusBanner = true;
        }
      });
      _juiceController.burst(
        label:
            earnedTimeBonus
                ? '⚡ +$points  ⏱️ +2s!'
                : '⚡ +$points${_multiplier > 1 ? ' • x$_multiplier' : ''}',
        color:
            earnedTimeBonus ? Colors.amber.shade700 : const Color(0xFFEA580C),
      );

      PlayerStatsService.instance.recordCorrectWord(
        _currentWord!.word,
        difficulty: _currentWord!.difficulty,
      );
    } else {
      setState(() {
        _combo = 0;
        _wrongShake++;
        _showBonusBanner = false;
      });
      PlayerStatsService.instance.recordWrongAttempt();
    }

    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(Duration(milliseconds: isCorrect ? 380 : 680), () {
      if (!mounted || _isFinished) return;
      setState(() {
        _showBonusBanner = false;
        _questionSeq++;
      });
      _nextQuestion();
    });
  }

  Future<void> _finishGame() async {
    _countdownTimer?.cancel();
    _feedbackTimer?.cancel();
    if (_isFinished) return;
    _locked = true;
    _isFinished = true;

    final isNewRecord = await PlayerStatsService.instance.recordBlitzFinished(
      _score,
    );
    if (!mounted) return;

    _secondsLeft = 0;
    _secondsNotifier.value = 0;
    setState(() {
      _isNewRecord = isNewRecord;
    });

    if (_score > 0) {
      _leftConfetti.play();
      _rightConfetti.play();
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
            centerTitle: true,
            title: Text(Strings.modeBlitzTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.speedBlitz,
                      onStartInteractiveTour:
                          () => launchModeSpotlight(GameModeType.speedBlitz),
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
                        emoji: '⚡',
                        title: Strings.modeBlitzTitle,
                      )
                      : _isFinished
                      ? KeyedSubtree(
                        key: const ValueKey('summary'),
                        child: _buildSummaryView(theme, stats),
                      )
                      : KeyedSubtree(
                        key: const ValueKey('play'),
                        child: _buildGameplayView(theme),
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

  Widget _buildGameplayView(ThemeColors theme) {
    scheduleModeSpotlightOnce(GameModeType.speedBlitz);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            children: [
              // Timer & Score HUD (timer updates scoped via ValueListenableBuilder)
              Container(
                key: spotlightStep3Key,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 18),
                child: ValueListenableBuilder<int>(
                  valueListenable: _secondsNotifier,
                  builder: (_, secondsLeft, __) {
                    final isUrgent = secondsLeft <= 10;
                    return Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.timer_rounded,
                                  color: isUrgent ? Colors.red : theme.iconColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${secondsLeft}s',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        isUrgent ? Colors.red : theme.textColor,
                                  ),
                                ),
                                if (_showBonusBanner) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade600,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      Strings.bonusTime,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Row(
                              children: [
                                if (_combo > 0)
                                  Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.deepOrange.withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '🔥 $_combo  x$_multiplier',
                                      style: const TextStyle(
                                        color: Colors.deepOrange,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                Text(
                                  '⭐ $_score',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: theme.textColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value:
                                (secondsLeft / _initialSeconds).clamp(0.0, 1.0),
                            backgroundColor: Colors.black12,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isUrgent ? Colors.red : theme.iconColor,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Question Word Card
              Expanded(
                flex: 4,
                child: JuiceShake(
                  key: spotlightStep1Key,
                  trigger: _wrongShake,
                  child: JuiceCardSwitcher(
                    duration: const Duration(milliseconds: 190),
                    child: Container(
                      key: ValueKey<int>(_questionSeq),
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: theme.cardColor.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: theme.borderColor.withValues(alpha: 0.55),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor,
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_currentWord != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _currentWord!.difficulty.color
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _currentWord!.difficulty.cefrLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _currentWord!.difficulty.color,
                                ),
                              ),
                            ),
                          Text(
                            _currentWord?.word ?? '',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: theme.textColor,
                            ),
                          ),
                          if ((_currentWord?.pronunciation ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              _currentWord!.pronunciation,
                              style: TextStyle(
                                fontSize: 15,
                                color: theme.textColor.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.iconColor,
                              side: BorderSide(color: theme.iconColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            icon: const Icon(Icons.volume_up_rounded),
                            label: Text(Strings.pronounce),
                            onPressed: _speakCurrentWord,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 4 Answer Choices
              Expanded(
                flex: 5,
                child: Column(
                  key: spotlightStep2Key,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(_options.length, (index) {
                    final option = _options[index];
                    final isTarget = option.word == _currentWord?.word;
                    final isSelected = _selectedOptionIndex == index;

                    Color bgColor = theme.cardColor.withValues(alpha: 0.95);
                    Color borderColor = theme.borderColor.withValues(
                      alpha: 0.45,
                    );
                    if (_locked) {
                      if (isTarget) {
                        bgColor = Colors.green.shade100;
                        borderColor = Colors.green.shade600;
                      } else if (isSelected) {
                        bgColor = Colors.red.shade100;
                        borderColor = Colors.red.shade600;
                      }
                    }

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Material(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(16),
                          elevation: 2,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _onOptionTap(index),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: borderColor,
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.centerLeft,
                              child: Row(
                                children: [
                                  WordVisualCard(
                                    word: option.word,
                                    meaning: option.meaning,
                                    size: WordVisualSize.compact,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      option.meaning,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: theme.textColor,
                                      ),
                                    ),
                                  ),
                                  if (_locked && isTarget)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: Colors.green.shade700,
                                    ),
                                  if (_locked && isSelected && !isTarget)
                                    Icon(
                                      Icons.cancel_rounded,
                                      color: Colors.red.shade700,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryView(ThemeColors theme, PlayerStatsService stats) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⚡', style: TextStyle(fontSize: 52)),
              const SizedBox(height: 8),
              Text(
                Strings.timeUp,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: theme.textColor,
                ),
              ),
              if (_isNewRecord && _score > 0) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade600,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '🏆 ${Strings.newRecord}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.spaceEvenly,
                spacing: 16,
                runSpacing: 10,
                children: [
                  _BlitzStat(
                    label: Strings.score,
                    value: '$_score',
                    color: theme.textColor,
                  ),
                  _BlitzStat(
                    label: Strings.wordsSolved,
                    value: '$_correctCount',
                    color: theme.textColor,
                  ),
                  _BlitzStat(
                    label: Strings.bestStreak,
                    value: '$_bestCombo',
                    color: theme.textColor,
                  ),
                  _BlitzStat(
                    label: Strings.bestScore,
                    value: '${stats.bestBlitzScore}',
                    color: theme.iconColor,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.textColor,
                        side: BorderSide(color: theme.iconColor, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(Strings.backHome),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.iconColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _startNewGame,
                      child: Text(Strings.playAgain),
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
}

class _BlitzStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BlitzStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}
