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

/// Top-Store Duolingo-style Sentence Context Builder:
/// Masks the vocabulary word inside a real English example sentence and lets learners
/// complete the sentence with visual cues and full-sentence TTS pronunciation.
class SentenceBuilderScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;

  const SentenceBuilderScreen({super.key, this.topicName, this.difficulty});

  @override
  State<SentenceBuilderScreen> createState() => _SentenceBuilderScreenState();
}

class _SentenceBuilderScreenState extends State<SentenceBuilderScreen>
    with ModeSpotlightMixin<SentenceBuilderScreen> {
  static const int _totalQuestions = 8;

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
  List<WordModel> _options = [];
  int _currentIndex = 0;
  int? _selectedIndex;
  int _correctCount = 0;
  int _earnedXp = 0;
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _wrongShake = 0;

  WordModel? get _currentWord =>
      _questions.isNotEmpty && _currentIndex < _questions.length
          ? _questions[_currentIndex]
          : null;

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _startSession();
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

  String _maskedSentence(WordModel w) {
    final ex = (w.example ?? '').trim();
    if (ex.isEmpty) {
      return 'This word means "${w.meaning}": _______.';
    }
    final escaped = RegExp.escape(w.word.trim());
    final reg = RegExp(escaped, caseSensitive: false);
    if (reg.hasMatch(ex)) {
      return ex.replaceFirst(reg, '_______');
    }
    return '$ex (_______)';
  }

  Future<void> _startSession() async {
    _advanceTimer?.cancel();
    setState(() {
      _isLoading = true;
      _isFinished = false;
      _locked = false;
      _currentIndex = 0;
      _selectedIndex = null;
      _correctCount = 0;
      _earnedXp = 0;
    });

    var pool = await _wordService.getWordPool(
      topicName: widget.topicName,
      difficulty: widget.difficulty,
    );
    var withExamples =
        pool.where((w) => (w.example ?? '').trim().isNotEmpty).toList();
    if (withExamples.length < 4) {
      pool = await _wordService.getWordPool();
      withExamples =
          pool.where((w) => (w.example ?? '').trim().isNotEmpty).toList();
    }

    if (!mounted) return;
    _pool = withExamples;
    final shuffled = List<WordModel>.from(withExamples)..shuffle(_random);
    _questions = shuffled.take(_totalQuestions).toList();
    _prepareOptions();
    setState(() => _isLoading = false);
  }

  void _prepareOptions() {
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
    _selectedIndex = null;
    _locked = false;
  }

  Future<void> _speakSentence(String text) async {
    if (text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(GameSettingsService.instance.speechRate);
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> _playFeedback(bool correct) {
    return SoundEffectsService.instance.playFeedback(correct: correct);
  }

  Future<void> _onSelect(int index) async {
    final target = _currentWord;
    if (_locked || target == null) return;
    final isCorrect = _options[index].word == target.word;

    setState(() {
      _locked = true;
      _selectedIndex = index;
      if (!isCorrect) _wrongShake++;
    });
    _playFeedback(isCorrect);

    if (isCorrect) {
      final xp = await PlayerStatsService.instance.recordCorrectWord(
        target.word,
        difficulty: target.difficulty,
      );
      if (GameSettingsService.instance.autoPronounce &&
          (target.example ?? '').isNotEmpty) {
        _speakSentence(target.example!);
      }
      if (mounted) {
        setState(() {
          _correctCount++;
          _earnedXp += xp;
        });
        _juiceController.burst(
          label: '✍️ +$xp XP',
          color: const Color(0xFF65A30D),
        );
      }
    } else {
      await PlayerStatsService.instance.recordWrongAttempt();
    }

    if (!mounted) return;
    _advanceTimer?.cancel();
    _advanceTimer = Timer(Duration(milliseconds: isCorrect ? 1400 : 1200), () {
      if (!mounted) return;
      if (_currentIndex >= _questions.length - 1) {
        _finishSession();
      } else {
        setState(() {
          _currentIndex++;
          _prepareOptions();
        });
      }
    });
  }

  Future<void> _finishSession() async {
    await PlayerStatsService.instance.recordRoundCompleted();
    if (!mounted) return;
    setState(() {
      _earnedXp += 30;
      _isFinished = true;
    });
    _leftConfetti.play();
    _rightConfetti.play();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final ui = ResponsiveUi.of(context);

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
            title: Text(Strings.modeSentenceTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.sentenceBuilder,
                      onStartInteractiveTour:
                          () => launchModeSpotlight(
                            GameModeType.sentenceBuilder,
                          ),
                    ),
              ),
              IconButton(
                tooltip: Strings.playAgain,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _startSession,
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
                        emoji: '✍️',
                        title: Strings.modeSentenceTitle,
                      )
                      : _isFinished
                      ? KeyedSubtree(
                        key: const ValueKey('summary'),
                        child: _buildSummary(theme),
                      )
                      : KeyedSubtree(
                        key: const ValueKey('play'),
                        child: _buildGameplay(theme, ui),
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

  Widget _buildGameplay(ThemeColors theme, ResponsiveUi ui) {
    final target = _currentWord;
    if (target == null) return const SizedBox.shrink();
    scheduleModeSpotlightOnce(GameModeType.sentenceBuilder);

    final displaySentence =
        _locked && (target.example ?? '').isNotEmpty
            ? target.example!
            : _maskedSentence(target);

    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ui.contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  ui.horizontalPadding,
                  6,
                  ui.horizontalPadding,
                  14,
                ),
                child: Column(
                  children: [
                    // Progress bar
                    Container(
                      key: spotlightStep3Key,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 16),
                      child: Row(
                        children: [
                          Text(
                            '✍️ ${_currentIndex + 1}/${_questions.length}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.textColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: JuiceSmoothProgressBar(
                              minHeight: 8,
                              value: (_currentIndex + 1) / _questions.length,
                              backgroundColor: Colors.black12,
                              color: Colors.amber.shade800,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '✨ +$_earnedXp XP',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sentence Context Card with Visual Cue
                    JuiceShake(
                      key: spotlightStep1Key,
                      trigger: _wrongShake,
                      child: JuiceCardSwitcher(
                        child: Container(
                          key: ValueKey<int>(_currentIndex),
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: LiquidGlassSurface.decoration(
                            context,
                            theme,
                            borderRadius: 24,
                            borderColor: Colors.amber.shade600.withValues(
                              alpha: 0.55,
                            ),
                            borderWidth: 2,
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  WordVisualCard(
                                    word: target.word,
                                    meaning: target.meaning,
                                    size: WordVisualSize.medium,
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: target.difficulty.color
                                                .withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            target.difficulty.cefrLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: target.difficulty.color,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          target.meaning,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: theme.textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '“$displaySentence”',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: ui.fontSize(20),
                                  height: 1.4,
                                  fontWeight: FontWeight.w700,
                                  color: theme.textColor,
                                ),
                              ),
                              if (_locked &&
                                  (target.example ?? '').isNotEmpty) ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed:
                                      () => _speakSentence(target.example!),
                                  icon: const Icon(Icons.volume_up_rounded),
                                  label: Text(Strings.pronounce),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      Strings.sentencePrompt,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: theme.textColor.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 4 Ergonomic Word Choice Buttons
                    Expanded(
                      child: ListView.separated(
                        key: spotlightStep2Key,
                        itemCount: _options.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final opt = _options[idx];
                          final isTarget = opt.word == target.word;
                          final isSelected = _selectedIndex == idx;

                          Color bg = theme.cardColor.withValues(alpha: 0.96);
                          Color border = theme.borderColor.withValues(
                            alpha: 0.45,
                          );
                          if (_locked && isTarget) {
                            bg = Colors.green.shade50;
                            border = Colors.green.shade600;
                          } else if (_locked && isSelected) {
                            bg = Colors.red.shade50;
                            border = Colors.red.shade600;
                          }

                          return Material(
                            color: bg,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _locked ? null : () => _onSelect(idx),
                              child: Container(
                                constraints: BoxConstraints(
                                  minHeight: ui.buttonHeight + 6,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: border,
                                    width:
                                        _locked && (isTarget || isSelected)
                                            ? 2.2
                                            : 1.4,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            opt.word,
                                            style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                              color: theme.textColor,
                                            ),
                                          ),
                                          if (opt.pronunciation.isNotEmpty)
                                            Text(
                                              opt.pronunciation,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: theme.textColor
                                                    .withValues(alpha: 0.65),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (_locked && isTarget)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: Colors.green.shade700,
                                      )
                                    else if (_locked && isSelected)
                                      Icon(
                                        Icons.cancel_rounded,
                                        color: Colors.red.shade700,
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
          ),
        ),
        const AdBannerPlaceholder(),
      ],
    );
  }

  Widget _buildSummary(ThemeColors theme) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24, borderColor: Colors.amber.shade700, borderWidth: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('✍️✨', style: TextStyle(fontSize: 50)),
              const SizedBox(height: 8),
              Text(
                Strings.sentenceComplete,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: theme.textColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$_correctCount/${_questions.length}  •  ✨ +$_earnedXp XP',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber.shade900,
                ),
              ),
              const SizedBox(height: 20),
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
                        backgroundColor: Colors.amber.shade800,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _startSession,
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
}
