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
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

class WordGuessScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;
  final bool dailyMode;

  const WordGuessScreen({
    super.key,
    this.topicName,
    this.difficulty,
    this.dailyMode = false,
  });

  @override
  State<WordGuessScreen> createState() => _WordGuessScreenState();
}

class _WordGuessScreenState extends State<WordGuessScreen>
    with ModeSpotlightMixin<WordGuessScreen> {
  static const int _maxAttempts = 5;
  static const List<String> _keyboardRows = [
    'QWERTYUIOP',
    'ASDFGHJKL',
    'ZXCVBNM',
  ];

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final FlutterTts _tts = FlutterTts();
  final FocusNode _hardwareKeyboardFocus = FocusNode();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  bool _isLoading = true;
  bool _isDaily = false;
  bool _isFinished = false;
  bool _didWin = false;
  int _earnedXp = 0;

  List<WordModel> _eligiblePool = [];
  WordModel? _targetModel;
  String _targetWord = '';

  final List<String> _submittedGuesses = [];
  final List<List<LetterMatchState>> _submittedStates = [];
  final Map<String, LetterMatchState> _keyStates = {};
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _rowShake = 0;
  String _currentInput = '';

  @override
  void initState() {
    super.initState();
    _isDaily = widget.dailyMode;
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _loadPoolAndStart();
  }

  @override
  void dispose() {
    _hardwareKeyboardFocus.dispose();
    _juiceController.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  Future<void> _loadPoolAndStart() async {
    setState(() => _isLoading = true);
    var pool = await _wordService.getWordPool(
      topicName: _isDaily ? null : widget.topicName,
      difficulty: _isDaily ? null : widget.difficulty,
    );
    var eligible =
        pool.where((w) {
          final clean = normalizeAlphaWord(w.word);
          return clean.length >= 4 && clean.length <= 7;
        }).toList();

    if (eligible.isEmpty) {
      pool = await _wordService.getWordPool();
      eligible =
          pool.where((w) {
            final clean = normalizeAlphaWord(w.word);
            return clean.length >= 4 && clean.length <= 7;
          }).toList();
    }

    if (!mounted) return;
    _eligiblePool = eligible;
    _startWord(daily: _isDaily);
    setState(() => _isLoading = false);
  }

  void _startWord({required bool daily}) {
    if (_eligiblePool.isEmpty) return;
    final WordModel chosen =
        daily
            ? (selectDailyWord(DateTime.now(), _eligiblePool) ??
                _eligiblePool.first)
            : _eligiblePool[_random.nextInt(_eligiblePool.length)];

    setState(() {
      _isDaily = daily;
      _targetModel = chosen;
      _targetWord = normalizeAlphaWord(chosen.word);
      _submittedGuesses.clear();
      _submittedStates.clear();
      _keyStates.clear();
      _currentInput = '';
      _isFinished = false;
      _didWin = false;
      _earnedXp = 0;
    });
  }

  void _onKeyTap(String letter) {
    if (_isFinished || _targetWord.isEmpty) return;
    if (_currentInput.length >= _targetWord.length) return;
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _currentInput += letter.toLowerCase());
  }

  void _onBackspace() {
    if (_isFinished || _currentInput.isEmpty) return;
    setState(
      () => _currentInput = _currentInput.substring(0, _currentInput.length - 1),
    );
  }

  Future<void> _onSubmit() async {
    if (_isFinished || _targetWord.isEmpty) return;
    if (_currentInput.length < _targetWord.length) {
      setState(() => _rowShake++);
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Strings.wordleEnterFull),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final guess = _currentInput.toLowerCase();
    final evaluation = evaluateWordleGuess(guess, _targetWord);

    setState(() {
      _submittedGuesses.add(guess);
      _submittedStates.add(evaluation);
      for (int i = 0; i < guess.length; i++) {
        final ch = guess[i].toUpperCase();
        final newState = evaluation[i];
        final prev = _keyStates[ch];
        if (prev == null || newState.index > prev.index) {
          _keyStates[ch] = newState;
        }
      }
      _currentInput = '';
    });

    final won = guess == _targetWord;
    final outOfTries = _submittedGuesses.length >= _maxAttempts;

    if (won) {
      _playFeedback(true);
      int xp;
      if (_isDaily) {
        xp = await PlayerStatsService.instance.recordDailyChallengeCompleted(
          _targetModel?.word ?? _targetWord,
        );
      } else {
        xp = await PlayerStatsService.instance.recordCorrectWord(
          _targetModel?.word ?? _targetWord,
        );
      }
      if (GameSettingsService.instance.autoPronounce) {
        _speakTargetWord();
      }
      if (!mounted) return;
      setState(() {
        _isFinished = true;
        _didWin = true;
        _earnedXp = xp;
      });
      _juiceController.burst(
        label: '🧩 +$xp XP!',
        color: const Color(0xFF15803D),
      );
      _leftConfetti.play();
      _rightConfetti.play();
    } else if (outOfTries) {
      _playFeedback(false);
      await PlayerStatsService.instance.recordWrongAttempt();
      if (!mounted) return;
      setState(() {
        _rowShake++;
        _isFinished = true;
        _didWin = false;
      });
    } else {
      setState(() => _rowShake++);
      if (GameSettingsService.instance.hapticsEnabled) {
        HapticFeedback.lightImpact();
      }
    }
  }

  Future<void> _playFeedback(bool correct) {
    return SoundEffectsService.instance.playFeedback(correct: correct);
  }

  Future<void> _speakTargetWord() async {
    final word = _targetModel?.word;
    if (word == null || word.isEmpty) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(GameSettingsService.instance.speechRate);
      await _tts.speak(word);
    } catch (_) {}
  }

  Color _tileColor(LetterMatchState state, ThemeColors theme) {
    switch (state) {
      case LetterMatchState.correct:
        return Colors.green.shade600;
      case LetterMatchState.present:
        return Colors.amber.shade700;
      case LetterMatchState.absent:
        return Colors.blueGrey.shade600;
      case LetterMatchState.empty:
        return theme.cardColor.withValues(alpha: 0.85);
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
        KeyboardListener(
          focusNode: _hardwareKeyboardFocus,
          autofocus: true,
          onKeyEvent: (event) {
            if (event is! KeyDownEvent) return;
            final label = event.logicalKey.keyLabel;
            if (event.logicalKey == LogicalKeyboardKey.backspace) {
              _onBackspace();
            } else if (event.logicalKey == LogicalKeyboardKey.enter) {
              _onSubmit();
            } else if (label.length == 1 &&
                RegExp(r'^[a-zA-Z]$').hasMatch(label)) {
              _onKeyTap(label);
            }
          },
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              centerTitle: true,
              title: Text(
                _isDaily ? Strings.dailyChallenge : Strings.modeWordleTitle,
              ),
              actions: [
                IconButton(
                  tooltip: Strings.howToPlay,
                  icon: const Icon(Icons.help_outline_rounded),
                  onPressed:
                      () => ModeGuideSheet.show(
                        context,
                        GameModeType.wordle,
                        onStartInteractiveTour:
                            () => launchModeSpotlight(GameModeType.wordle),
                      ),
                ),
                IconButton(
                  tooltip: Strings.pronounce,
                  icon: const Icon(Icons.volume_up_rounded),
                  onPressed: _speakTargetWord,
                ),
                IconButton(
                  tooltip: Strings.nextWord,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => _startWord(daily: false),
                ),
              ],
            ),
            body: SafeArea(
              child:
                  _isLoading
                      ? ScreenLoadingView(
                        emoji: '🧩',
                        title: Strings.modeWordleTitle,
                      )
                      : Builder(
                        builder: (_) {
                          scheduleModeSpotlightOnce(GameModeType.wordle);
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Column(
                                children: [
                                  // Mode toggle (Daily vs Unlimited)
                                  Padding(
                                    key: spotlightStep3Key,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 4,
                                    ),
                                    child: SegmentedButton<bool>(
                                      segments: [
                                        ButtonSegment(
                                          value: true,
                                          label: Text(
                                            stats.isDailyCompletedToday
                                                ? '${Strings.dailyChallenge} ✓'
                                                : Strings.dailyChallenge,
                                          ),
                                        ),
                                        ButtonSegment(
                                          value: false,
                                          label: Text(
                                            Strings.practiceUnlimited,
                                          ),
                                        ),
                                      ],
                                      selected: {_isDaily},
                                      onSelectionChanged: (sel) {
                                        _startWord(daily: sel.first);
                                      },
                                    ),
                                  ),

                                  // Meaning hint banner
                                  Container(
                                    key: spotlightStep1Key,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    decoration: LiquidGlassSurface.decoration(
                                      context,
                                      theme,
                                      borderRadius: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        if (_targetModel != null)
                                          WordVisualCard(
                                            word: _targetModel!.word,
                                            meaning: _targetModel!.meaning,
                                            size: WordVisualSize.compact,
                                          )
                                        else
                                          Icon(
                                            Icons.lightbulb_rounded,
                                            color: Colors.amber.shade700,
                                            size: 22,
                                          ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            '${Strings.wordleMeaningHint}: ${_targetModel?.meaning ?? ''}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: theme.textColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // 5-row Wordle Grid
                                  Expanded(
                                    child: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: JuiceShake(
                                          key: spotlightStep2Key,
                                          trigger: _rowShake,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: List.generate(
                                              _maxAttempts,
                                              (rowIndex) {
                                                return _buildGridRow(
                                                  rowIndex,
                                                  theme,
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Result Banner when finished
                                  if (_isFinished) _buildResultCard(theme),

                                  // On-screen QWERTY Keyboard
                                  if (!_isFinished) _buildKeyboard(theme),
                                ],
                              ),
                            ),
                          );
                        },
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

  Widget _buildGridRow(int rowIndex, ThemeColors theme) {
    final wordLen = _targetWord.length;
    final isSubmitted = rowIndex < _submittedGuesses.length;
    final isCurrent = rowIndex == _submittedGuesses.length && !_isFinished;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(wordLen, (col) {
          String char = '';
          LetterMatchState state = LetterMatchState.empty;

          if (isSubmitted) {
            char = _submittedGuesses[rowIndex][col].toUpperCase();
            state = _submittedStates[rowIndex][col];
          } else if (isCurrent && col < _currentInput.length) {
            char = _currentInput[col].toUpperCase();
          }

          final double tileSize = wordLen >= 7 ? 42 : (wordLen == 6 ? 46 : 50);
          final isFilled = state != LetterMatchState.empty;

          return AnimatedScale(
            scale: char.isNotEmpty && isCurrent ? 1.06 : 1.0,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: tileSize,
              height: tileSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _tileColor(state, theme),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color:
                      isFilled
                          ? Colors.transparent
                          : (char.isNotEmpty
                              ? theme.borderColor
                              : theme.borderColor.withValues(alpha: 0.35)),
                  width: char.isNotEmpty ? 2 : 1.3,
                ),
              ),
              child: Text(
                char,
                style: TextStyle(
                  fontSize: tileSize * 0.48,
                  fontWeight: FontWeight.bold,
                  color: isFilled ? Colors.white : theme.textColor,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildResultCard(ThemeColors theme) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 18),
      child: Column(
        children: [
          Text(
            _didWin ? '🎉 ${Strings.wordleWin}' : '😅 ${Strings.wordleLose}',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _didWin ? Colors.green.shade700 : Colors.red.shade700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${Strings.wordleAnswerWas}: ${_targetModel?.word ?? _targetWord}  ${_targetModel?.pronunciation ?? ''}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: theme.textColor,
            ),
          ),
          if (_didWin && _earnedXp > 0) ...[
            const SizedBox(height: 4),
            Text(
              '+$_earnedXp ${Strings.xp}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.iconColor,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(Strings.backHome),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.buttonColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _startWord(daily: false),
                  child: Text(Strings.nextWord),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeyboard(ThemeColors theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int rowIdx = 0; rowIdx < _keyboardRows.length; rowIdx++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (rowIdx == 2)
                    _buildActionKey(
                      label: '✓',
                      color: theme.buttonColor,
                      textColor: Colors.white,
                      onTap: _onSubmit,
                    ),
                  ..._keyboardRows[rowIdx].split('').map((letter) {
                    final state = _keyStates[letter] ?? LetterMatchState.empty;
                    final isColored = state != LetterMatchState.empty;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Material(
                          color: _tileColor(state, theme),
                          borderRadius: BorderRadius.circular(8),
                          elevation: 1,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _onKeyTap(letter),
                            child: SizedBox(
                              height: 44,
                              child: Center(
                                child: Text(
                                  letter,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color:
                                        isColored
                                            ? Colors.white
                                            : theme.textColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  if (rowIdx == 2)
                    _buildActionKey(
                      icon: Icons.backspace_outlined,
                      color: Colors.red.shade400,
                      textColor: Colors.white,
                      onTap: _onBackspace,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionKey({
    String? label,
    IconData? icon,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(8),
        elevation: 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 44,
            child: Center(
              child:
                  icon != null
                      ? Icon(icon, color: textColor, size: 20)
                      : Text(
                        label ?? '',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
            ),
          ),
        ),
      ),
    );
  }
}
