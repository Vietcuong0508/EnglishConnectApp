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

class ListeningQuizScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;
  const ListeningQuizScreen({super.key, this.topicName, this.difficulty});

  @override
  State<ListeningQuizScreen> createState() => _ListeningQuizScreenState();
}

class _ListeningQuizScreenState extends State<ListeningQuizScreen>
    with ModeSpotlightMixin<ListeningQuizScreen> {
  static const int _totalQuestions = 10;
  static const int _maxHearts = 3;

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final FlutterTts _tts = FlutterTts();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  Timer? _advanceTimer;

  bool _isLoading = true;
  bool _isFinished = false;
  bool _locked = false;

  List<WordModel> _pool = [];
  List<WordModel> _questions = [];
  int _currentIndex = 0;
  int _hearts = _maxHearts;
  int _correctCount = 0;
  int _earnedXp = 0;
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _wrongShake = 0;
  int _audioPulseTrigger = 0;
  List<WordModel> _options = [];
  int? _selectedOptionIndex;

  WordModel? get _currentWord =>
      _questions.isNotEmpty && _currentIndex < _questions.length
          ? _questions[_currentIndex]
          : null;

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _startNewSession();
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _juiceController.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  Future<void> _startNewSession() async {
    _advanceTimer?.cancel();
    setState(() {
      _isLoading = true;
      _isFinished = false;
      _locked = false;
      _currentIndex = 0;
      _hearts = _maxHearts;
      _correctCount = 0;
      _earnedXp = 0;
      _selectedOptionIndex = null;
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
    final shuffled = List<WordModel>.from(_pool)..shuffle(_random);
    _questions = shuffled.take(_totalQuestions).toList();
    _prepareCurrentOptions();
    setState(() => _isLoading = false);

    // Automatically pronounce the first word.
    _speakCurrentWord();
  }

  void _prepareCurrentOptions() {
    final target = _currentWord;
    if (target == null) return;

    final distractors = <WordModel>[];
    final used = <String>{target.word.trim().toLowerCase()};
    final shuffled = List<WordModel>.from(_pool)..shuffle(_random);

    for (final w in shuffled) {
      if (distractors.length >= 3) break;
      if (used.add(w.word.trim().toLowerCase())) {
        distractors.add(w);
      }
    }

    _options = [target, ...distractors]..shuffle(_random);
    _selectedOptionIndex = null;
    _locked = false;
  }

  Future<void> _speakCurrentWord({bool slow = false}) async {
    final word = _currentWord?.word;
    if (word == null || word.isEmpty) return;
    if (mounted) {
      setState(() => _audioPulseTrigger++);
    }
    try {
      await _tts.stop();
      await _tts.setLanguage('en-US');
      await _tts.setPitch(1.0);
      final baseRate = GameSettingsService.instance.speechRate;
      await _tts.setSpeechRate(
        slow ? (baseRate * 0.6).clamp(0.2, 0.45) : baseRate,
      );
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
      final xp = await PlayerStatsService.instance.recordCorrectWord(
        _currentWord!.word,
        difficulty: _currentWord!.difficulty,
      );
      if (mounted) {
        setState(() {
          _correctCount++;
          _earnedXp += xp;
        });
        _juiceController.burst(
          label: '🎧 +$xp XP',
          color: const Color(0xFF4F46E5),
        );
      }
    } else {
      await PlayerStatsService.instance.recordWrongAttempt();
      if (mounted) {
        setState(() {
          _wrongShake++;
          _hearts = (_hearts - 1).clamp(0, _maxHearts);
        });
      }
    }

    if (!mounted) return;
    _advanceTimer?.cancel();
    _advanceTimer = Timer(Duration(milliseconds: isCorrect ? 950 : 1250), () {
      if (!mounted) return;
      if (_hearts <= 0 || _currentIndex >= _questions.length - 1) {
        _finishSession();
      } else {
        setState(() {
          _currentIndex++;
          _prepareCurrentOptions();
        });
        _speakCurrentWord();
      }
    });
  }

  Future<void> _finishSession() async {
    _advanceTimer?.cancel();
    if (_hearts > 0) {
      await PlayerStatsService.instance.recordRoundCompleted();
      if (!mounted) return;
      _earnedXp += 30;
      _leftConfetti.play();
      _rightConfetti.play();
    }
    if (mounted) {
      setState(() => _isFinished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;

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
            title: Text(Strings.modeListeningTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.listening,
                      onStartInteractiveTour:
                          () => launchModeSpotlight(GameModeType.listening),
                    ),
              ),
              IconButton(
                tooltip: Strings.playAgain,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _startNewSession,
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
                        emoji: '🎧',
                        title: Strings.modeListeningTitle,
                      )
                      : _isFinished
                      ? KeyedSubtree(
                        key: const ValueKey('summary'),
                        child: _buildSummary(theme),
                      )
                      : KeyedSubtree(
                        key: const ValueKey('play'),
                        child: _buildQuizBody(theme),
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

  Widget _buildQuizBody(ThemeColors theme) {
    scheduleModeSpotlightOnce(GameModeType.listening);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            children: [
              // Progress & Hearts Bar
              Container(
                key: spotlightStep3Key,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 18),
                child: Row(
                  children: [
                    Text(
                      '${Strings.questionLabel} ${_currentIndex + 1}/${_questions.length}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: theme.textColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: JuiceSmoothProgressBar(
                        minHeight: 8,
                        value:
                            _questions.isEmpty
                                ? 0
                                : (_currentIndex + 1) / _questions.length,
                        backgroundColor: Colors.black12,
                        color: theme.iconColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_maxHearts, (i) {
                        return Icon(
                          i < _hearts
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: i < _hearts ? Colors.red : Colors.grey,
                          size: 22,
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Audio Player Card with concentric pulse ripples & wrong shake
              JuiceShake(
                trigger: _wrongShake,
                child: Container(
                  key: spotlightStep1Key,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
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
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        button: true,
                        label: Strings.tapToListen,
                        child: GestureDetector(
                          onTap: () => _speakCurrentWord(),
                          child: JuiceAudioPulseOrb(
                            pulseTrigger: _audioPulseTrigger,
                            color: theme.iconColor,
                            size: 84,
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                color: theme.iconColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.shadowColor,
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.volume_up_rounded,
                                color: Colors.white,
                                size: 42,
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      _locked && _currentWord != null
                          ? '${_currentWord!.word}  ${_currentWord!.pronunciation}'
                          : Strings.tapToListen,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: _locked ? 18 : 14,
                        fontWeight:
                            _locked ? FontWeight.bold : FontWeight.w500,
                        color: theme.textColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.iconColor,
                            side: BorderSide(color: theme.iconColor),
                          ),
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: Text(Strings.listenAgain),
                          onPressed: () => _speakCurrentWord(),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.iconColor,
                            side: BorderSide(color: theme.iconColor),
                          ),
                          icon: const Text('🐢', style: TextStyle(fontSize: 16)),
                          label: Text(Strings.listenSlow),
                          onPressed: () => _speakCurrentWord(slow: true),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
              const SizedBox(height: 18),

              // 4 Word + Meaning Options
              Expanded(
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
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: borderColor,
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  WordVisualCard(
                                    word: option.word,
                                    meaning: option.meaning,
                                    size: WordVisualSize.compact,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          option.word,
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                            color: theme.textColor,
                                          ),
                                        ),
                                        Text(
                                          option.meaning,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: theme.textColor.withValues(
                                              alpha: 0.72,
                                            ),
                                          ),
                                        ),
                                      ],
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

  Widget _buildSummary(ThemeColors theme) {
    final won = _hearts > 0;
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
              Text(won ? '🎧' : '💔', style: const TextStyle(fontSize: 52)),
              const SizedBox(height: 8),
              Text(
                won ? Strings.roundCompleteTitle : Strings.outOfHearts,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.textColor,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      Text(
                        '$_correctCount/${_questions.length}',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: theme.textColor,
                        ),
                      ),
                      Text(
                        Strings.wordsSolved,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        '+$_earnedXp',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: theme.iconColor,
                        ),
                      ),
                      Text(
                        Strings.xp,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        '$_hearts/$_maxHearts',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      Text(
                        Strings.livesLeft,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.buttonColor,
                        side: BorderSide(color: theme.buttonColor, width: 2),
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
                        backgroundColor: theme.buttonColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _startNewSession,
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
