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

/// Pronunciation & Speaking mode ("What is this?"):
/// Displays a vivid hero visual cue, asks "What is this?", listens via Web Speech API
/// with live 0-100% pronunciation accuracy scoring, and offers a seamless audio/tap fallback.
class SpeakPictureScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;

  const SpeakPictureScreen({super.key, this.topicName, this.difficulty});

  @override
  State<SpeakPictureScreen> createState() => _SpeakPictureScreenState();
}

class _SpeakPictureScreenState extends State<SpeakPictureScreen>
    with SingleTickerProviderStateMixin, ModeSpotlightMixin<SpeakPictureScreen> {
  static const int _totalQuestions = 8;

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final SpeechRecognitionService _speech = SpeechRecognitionService();
  final FlutterTts _tts = FlutterTts();

  late AnimationController _pulseController;
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  bool _isLoading = true;
  bool _isFinished = false;
  bool _isListening = false;
  bool _showWordHint = false;
  bool _micErrorNotice = false;
  bool _roundPassed = false;
  bool _isEvaluating = false;

  List<WordModel> _pool = [];
  List<WordModel> _questions = [];
  List<WordModel> _quickChoices = [];
  int _currentIndex = 0;
  int _correctCount = 0;
  int _earnedXp = 0;

  String _spokenTranscript = '';
  int? _lastAccuracy;
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _wrongShake = 0;

  WordModel? get _currentWord =>
      _questions.isNotEmpty && _currentIndex < _questions.length
          ? _questions[_currentIndex]
          : null;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _startSession();
  }

  void _setListeningState(bool listening) {
    BackgroundMusicService.instance.setVoiceRecordingActive(listening);
    if (listening) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    BackgroundMusicService.instance.setVoiceRecordingActive(false);
    _speech.dispose();
    _pulseController.dispose();
    _juiceController.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  Future<void> _startSession() async {
    _speech.stop();
    _setListeningState(false);
    setState(() {
      _isLoading = true;
      _isFinished = false;
      _isListening = false;
      _showWordHint = false;
      _roundPassed = false;
      _isEvaluating = false;
      _currentIndex = 0;
      _correctCount = 0;
      _earnedXp = 0;
      _spokenTranscript = '';
      _lastAccuracy = null;
      _micErrorNotice = !_speech.isSupported;
    });

    // Prefer visual concrete nouns/colors/animals/fruits/food/vehicles/jobs first
    var pool = await _wordService.getWordPool(
      topicName: widget.topicName,
      difficulty: widget.difficulty,
    );
    if (pool.length < 4) {
      pool = await _wordService.getWordPool();
    }

    if (!mounted) return;
    _pool = pool;
    final aiWords =
        pool
            .where((w) => WordVisualHelper.hasAiIllustration(w.word))
            .toList()
          ..shuffle(_random);
    final otherWords =
        pool
            .where((w) => !WordVisualHelper.hasAiIllustration(w.word))
            .toList()
          ..shuffle(_random);
    // Surface up to 4 studio AI flashcards first so learners experience crisp meaning-accurate art immediately
    final prioritized = [
      ...aiWords.take(4),
      ...otherWords,
      ...aiWords.skip(4),
    ];
    _questions = prioritized.take(_totalQuestions).toList();
    _prepareQuickChoices();
    setState(() => _isLoading = false);
    _speakText('What is this called?');
  }

  void _prepareQuickChoices() {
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
    _quickChoices = [target, ...distractors]..shuffle(_random);
  }

  Future<void> _speakText(String text, {bool slow = false}) async {
    if (text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage('en-US');
      await _tts.setPitch(1.0);
      final baseRate = GameSettingsService.instance.speechRate;
      await _tts.setSpeechRate(
        slow ? (baseRate * 0.6).clamp(0.2, 0.45) : baseRate,
      );
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> _playFeedback(bool correct) {
    return SoundEffectsService.instance.playFeedback(correct: correct);
  }

  Future<void> _toggleMic() async {
    if (_roundPassed || _currentWord == null) return;
    if (_isListening) {
      _speech.stop();
      _setListeningState(false);
      setState(() => _isListening = false);
      return;
    }

    if (!_speech.isSupported) {
      setState(() => _micErrorNotice = true);
      return;
    }

    await _tts.stop();
    if (!mounted) return;
    _setListeningState(true);
    setState(() {
      _isListening = true;
      _spokenTranscript = '';
      _lastAccuracy = null;
      _micErrorNotice = false;
    });

    await _speech.startListening(
      onResult: (transcript, isFinal) {
        if (!mounted) return;
        setState(() => _spokenTranscript = transcript);
        if (isFinal) {
          _evaluateInput(transcript, viaVoice: true);
        }
      },
      onError: (code) {
        if (!mounted) return;
        _setListeningState(false);
        setState(() {
          _isListening = false;
          if (code == 'not-allowed' ||
              code == 'not-supported' ||
              code == 'service-not-allowed') {
            _micErrorNotice = true;
          }
        });
      },
      onDone: () {
        if (!mounted) return;
        final pending = _spokenTranscript.trim();
        _setListeningState(false);
        setState(() => _isListening = false);
        if (!_roundPassed &&
            !_isEvaluating &&
            _lastAccuracy == null &&
            pending.isNotEmpty) {
          _evaluateInput(pending, viaVoice: true);
        }
      },
    );
  }

  Future<void> _evaluateInput(String spoken, {required bool viaVoice}) async {
    final target = _currentWord;
    if (target == null || _roundPassed || _isEvaluating) return;

    final result = evaluateSpokenAnswer(spoken, target.word);
    setState(() {
      _spokenTranscript = spoken;
      _lastAccuracy = result.scorePercent;
    });

    if (result.passed) {
      _isEvaluating = true;
      _roundPassed = true;
      _speech.stop();
      _setListeningState(false);
      _playFeedback(true);
      try {
        final xp =
            viaVoice
                ? await PlayerStatsService.instance.recordPronunciationCorrect(
                  target.word,
                  difficulty: target.difficulty,
                )
                : await PlayerStatsService.instance.recordCorrectWord(
                  target.word,
                  difficulty: target.difficulty,
                );
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _correctCount++;
          _earnedXp += xp;
        });
        _juiceController.burst(
          label: '🎙️ ${result.scorePercent}% • +$xp XP!',
          color: const Color(0xFFDB2777),
        );
        if (GameSettingsService.instance.autoPronounce) {
          _speakText('It is called ${target.word}!');
        }
      } finally {
        _isEvaluating = false;
      }
    } else {
      setState(() => _wrongShake++);
      _playFeedback(false);
    }
  }

  void _nextQuestion() {
    _speech.stop();
    if (_currentIndex >= _questions.length - 1) {
      _finishSession();
      return;
    }
    setState(() {
      _currentIndex++;
      _roundPassed = false;
      _isEvaluating = false;
      _showWordHint = false;
      _spokenTranscript = '';
      _lastAccuracy = null;
      _prepareQuickChoices();
    });
    _speakText('What is this called?');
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
            title: Text(Strings.modeSpeakTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.speakPicture,
                      onStartInteractiveTour:
                          () => launchModeSpotlight(GameModeType.speakPicture),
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
                        emoji: '🎙️',
                        title: Strings.modeSpeakTitle,
                      )
                      : _isFinished
                      ? KeyedSubtree(
                        key: const ValueKey('summary'),
                        child: _buildSummary(theme, ui),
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
    scheduleModeSpotlightOnce(GameModeType.speakPicture);

    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ui.contentMaxWidth),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  ui.horizontalPadding,
                  4,
                  ui.horizontalPadding,
                  16,
                ),
                children: [
                  // Progress Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 16),
                    child: Row(
                      children: [
                        Text(
                          '🎙️ ${_currentIndex + 1}/${_questions.length}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.textColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: JuiceSmoothProgressBar(
                            value: (_currentIndex + 1) / _questions.length,
                            color: Colors.pink.shade600,
                            backgroundColor: Colors.black12,
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '✨ +$_earnedXp XP',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.pink.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Hero Visual Card + "What is this?" prompt
                  JuiceShake(
                    key: spotlightStep1Key,
                    trigger: _wrongShake,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.cardColor.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color:
                              _roundPassed
                                  ? Colors.green.shade500
                                  : Colors.pink.shade300,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor.withValues(alpha: 0.28),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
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
                              gradient: LinearGradient(
                                colors: [
                                  Colors.pink.shade600,
                                  Colors.deepOrange.shade500,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '🔥 VOICE CHALLENGE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Question pill with speaker
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _speakText('What is this called?'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.pink.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.record_voice_over_rounded,
                                    color: Colors.pink.shade700,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      Strings.whatIsThisQuestion,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: ui.fontSize(20),
                                        fontWeight: FontWeight.w900,
                                        color: Colors.pink.shade800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Smoothly animated Hero Associative Picture + Meaning Cue
                          JuiceCardSwitcher(
                            child: Column(
                              key: ValueKey<int>(_currentIndex),
                              children: [
                                WordVisualCard(
                                  word: target.word,
                                  meaning: target.meaning,
                                  size: WordVisualSize.hero,
                                ),
                                const SizedBox(height: 12),

                                // Vietnamese meaning cue + difficulty badge
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: target.difficulty.color
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(10),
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
                                    Text(
                                      target.meaning,
                                      style: TextStyle(
                                        fontSize: ui.fontSize(17),
                                        fontWeight: FontWeight.bold,
                                        color: theme.textColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                        // Revealed Word + IPA (when solved OR hint toggled)
                        if (_showWordHint || _roundPassed) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  _roundPassed
                                      ? Colors.green.shade50
                                      : Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color:
                                    _roundPassed
                                        ? Colors.green.shade400
                                        : Colors.amber.shade400,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  target.word,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color:
                                        _roundPassed
                                            ? Colors.green.shade800
                                            : theme.textColor,
                                  ),
                                ),
                                if (target.pronunciation.isNotEmpty)
                                  Text(
                                    target.pronunciation,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: theme.textColor.withValues(
                                        alpha: 0.72,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),

                        // Ergonomic Audio & Hint Controls (>= 48dp touch targets)
                        Wrap(
                          key: spotlightStep3Key,
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.indigo.shade700,
                                side: BorderSide(color: Colors.indigo.shade400),
                              ),
                              onPressed: () => _speakText(target.word),
                              icon: const Icon(Icons.volume_up_rounded, size: 19),
                              label: Text(Strings.hearSample),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.teal.shade700,
                                side: BorderSide(color: Colors.teal.shade400),
                              ),
                              onPressed:
                                  () => _speakText(target.word, slow: true),
                              icon: const Text('🐢'),
                              label: Text(Strings.listenSlow),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.amber.shade900,
                                side: BorderSide(color: Colors.amber.shade600),
                              ),
                              onPressed:
                                  () => setState(
                                    () => _showWordHint = !_showWordHint,
                                  ),
                              icon: Icon(
                                _showWordHint
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 19,
                              ),
                              label: Text(
                                _showWordHint
                                    ? Strings.hideHintWord
                                    : Strings.showHintWord,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ),
                  const SizedBox(height: 16),

                  // Big Glowing Microphone Area + Accuracy Feedback
                  Container(
                    key: spotlightStep2Key,
                    padding: const EdgeInsets.all(18),
                    decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 22),
                    child: Column(
                      children: [
                        if (!_roundPassed) ...[
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (_, child) {
                              final scale =
                                  _isListening
                                      ? 1.0 + (_pulseController.value * 0.12)
                                      : 1.0;
                              return Transform.scale(scale: scale, child: child);
                            },
                            child: GestureDetector(
                              onTap: _toggleMic,
                              child: Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors:
                                        _isListening
                                            ? [
                                              Colors.red.shade500,
                                              Colors.pink.shade600,
                                            ]
                                            : [
                                              Colors.pink.shade600,
                                              Colors.purple.shade600,
                                            ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (_isListening
                                              ? Colors.red
                                              : Colors.pink)
                                          .withValues(alpha: 0.42),
                                      blurRadius: _isListening ? 22 : 12,
                                      spreadRadius: _isListening ? 4 : 1,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _isListening
                                      ? Icons.graphic_eq_rounded
                                      : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 38,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _isListening
                                ? Strings.listeningNow
                                : Strings.tapMicToSpeak,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color:
                                  _isListening
                                      ? Colors.red.shade700
                                      : theme.textColor.withValues(alpha: 0.8),
                            ),
                          ),
                        ],

                        // Live Transcript & Pronunciation Accuracy Meter
                        if (_spokenTranscript.isNotEmpty ||
                            _lastAccuracy != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  _roundPassed
                                      ? Colors.green.shade50
                                      : Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color:
                                    _roundPassed
                                        ? Colors.green.shade500
                                        : Colors.orange.shade400,
                              ),
                            ),
                            child: Column(
                              children: [
                                if (_spokenTranscript.isNotEmpty)
                                  Text(
                                    '${Strings.youSaid}: "$_spokenTranscript"',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: theme.textColor,
                                    ),
                                  ),
                                if (_lastAccuracy != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '${Strings.pronunciationScore}: $_lastAccuracy% — ${_roundPassed ? Strings.speakExcellent : Strings.speakAlmost}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          _roundPassed
                                              ? Colors.green.shade800
                                              : Colors.deepOrange.shade800,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        if (_roundPassed) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: ui.buttonHeight,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade600,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _nextQuestion,
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: Text(
                                _currentIndex >= _questions.length - 1
                                    ? Strings.finishRound
                                    : Strings.nextWord,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],

                        if (_micErrorNotice && !_roundPassed) ...[
                          const SizedBox(height: 10),
                          Text(
                            Strings.speakMicUnavailable,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Seamless Tap/Type Practice Fallback (always playable in quiet rooms or unsupported browsers)
                  if (!_roundPassed) ...[
                    const SizedBox(height: 14),
                    Text(
                      Strings.practiceTypeHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.textColor.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          _quickChoices.map((choice) {
                            return ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.cardColor.withValues(
                                  alpha: 0.96,
                                ),
                                foregroundColor: theme.textColor,
                                side: BorderSide(
                                  color: theme.borderColor.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              onPressed: () {
                                _speakText(choice.word);
                                _evaluateInput(choice.word, viaVoice: false);
                              },
                              child: Text(
                                choice.word,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const AdBannerPlaceholder(),
      ],
    );
  }

  Widget _buildSummary(ThemeColors theme, ResponsiveUi ui) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24, borderColor: Colors.pink.shade400, borderWidth: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎙️🌟', style: TextStyle(fontSize: 50)),
              const SizedBox(height: 8),
              Text(
                Strings.roundCompleteTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: theme.textColor,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statBox(
                    '$_correctCount/${_questions.length}',
                    Strings.wordsSolved,
                    Colors.pink.shade700,
                  ),
                  _statBox('+$_earnedXp', Strings.xp, Colors.indigo),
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
                        backgroundColor: Colors.pink.shade600,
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

  Widget _statBox(String val, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            val,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
