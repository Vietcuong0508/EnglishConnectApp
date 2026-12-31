import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/ad_banner_placeholder.dart';
import 'package:english_connect/ui/widgets/firework_effect.dart';
import 'package:english_connect/ui/widgets/game_juice_fx.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:english_connect/ui/widgets/mode_spotlight_demos.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:english_connect/ui/widgets/word_visual_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

/// Keyword Chain ("Chuỗi Từ Khóa"):
/// Solves a staggered chain of horizontal English clue words aligned along a
/// glowing vertical golden column that spells out a hidden secret Keyword.
/// Players can solve rows one by one OR guess the vertical Keyword early for
/// an Olympia-style early-solve bonus!
class KeywordChainScreen extends StatefulWidget {
  static const Key gridKey = ValueKey('keyword_chain_grid');
  static const Key guessKeywordButtonKey = ValueKey(
    'keyword_chain_guess_button',
  );
  static const Key hintButtonKey = ValueKey('keyword_chain_hint_button');

  final String? topicName;
  final WordDifficulty? difficulty;

  /// Optional prebuilt puzzle for deterministic widget tests.
  @visibleForTesting
  final KeywordChainPuzzle? initialPuzzle;

  /// Optional initial difficulty tier.
  @visibleForTesting
  final KeywordChainLevel? initialLevel;

  const KeywordChainScreen({
    super.key,
    this.topicName,
    this.difficulty,
    this.initialPuzzle,
    this.initialLevel,
  });

  @override
  State<KeywordChainScreen> createState() => _KeywordChainScreenState();
}

class _KeywordChainScreenState extends State<KeywordChainScreen>
    with ModeSpotlightMixin<KeywordChainScreen> {
  static const List<List<String>> _qwertyRows = [
    ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
    ['ENTER', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', 'BACK'],
  ];

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final FlutterTts _tts = FlutterTts();
  final FocusNode _keyboardFocusNode = FocusNode();
  final ValueNotifier<int> _elapsedSeconds = ValueNotifier<int>(0);
  final JuiceBurstController _juiceController = JuiceBurstController();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  late KeywordChainLevel _level;
  bool _isLoading = true;
  bool _isFinished = false;
  bool _solvedEarly = false;
  KeywordChainPuzzle? _puzzle;

  int _selectedRow = 0;
  final Set<int> _solvedRows = {};
  final Map<int, List<String>> _rowInputs = {};
  final Map<int, Set<int>> _revealedHintsByRow = {};

  int _hintsRemaining = 2;
  int _combo = 0;
  int _earnedXp = 0;
  int _earnedCoins = 0;
  int _wrongShake = 0;

  bool _isGuessingKeyword = false;
  List<String> _keywordGuessLetters = [];
  String _feedbackMessage = '';
  bool _feedbackIsError = false;
  Timer? _feedbackTimer;
  Timer? _clockTimer;

  KeywordChainLevel _resolveInitialLevel() {
    if (widget.initialLevel != null) return widget.initialLevel!;
    switch (widget.difficulty) {
      case WordDifficulty.easy:
        return KeywordChainLevel.easy;
      case WordDifficulty.hard:
        return KeywordChainLevel.hard;
      case WordDifficulty.medium:
      case null:
        return KeywordChainLevel.medium;
    }
  }

  @override
  void initState() {
    super.initState();
    _level = _resolveInitialLevel();
    _hintsRemaining = _level.maxHints;
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    if (widget.initialPuzzle != null) {
      _applyPuzzle(widget.initialPuzzle!);
    } else {
      _startNewChain();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _feedbackTimer?.cancel();
    _elapsedSeconds.dispose();
    _juiceController.dispose();
    _keyboardFocusNode.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  void _applyPuzzle(KeywordChainPuzzle puzzle) {
    _puzzle = puzzle;
    _solvedRows.clear();
    _rowInputs.clear();
    _revealedHintsByRow.clear();
    for (int i = 0; i < puzzle.rows.length; i++) {
      _rowInputs[i] = List<String>.filled(puzzle.rows[i].normalized.length, '');
      _revealedHintsByRow[i] = <int>{};
    }
    _selectedRow = 0;
    _hintsRemaining = _level.maxHints;
    _combo = 0;
    _earnedXp = 0;
    _earnedCoins = 0;
    _isFinished = false;
    _solvedEarly = false;
    _isGuessingKeyword = false;
    _keywordGuessLetters = List<String>.filled(puzzle.keyword.length, '');
    _feedbackMessage = '';
    _feedbackIsError = false;
    _isLoading = false;
    _startClock();
  }

  void _startClock() {
    _clockTimer?.cancel();
    _elapsedSeconds.value = 0;
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isFinished || _isLoading) return;
      _elapsedSeconds.value += 1;
    });
  }

  String _formatElapsed(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _switchLevel(KeywordChainLevel nextLevel) async {
    if (_level == nextLevel && !_isFinished) return;
    _level = nextLevel;
    await _startNewChain();
  }

  Future<void> _startNewChain() async {
    _clockTimer?.cancel();
    _feedbackTimer?.cancel();
    setState(() {
      _isLoading = true;
      _isFinished = false;
      _isGuessingKeyword = false;
    });

    final topicPool = await _wordService.getWordPool(
      topicName: widget.topicName,
      difficulty: widget.difficulty,
    );
    final fullPool = await _wordService.getWordPool();

    final puzzle = KeywordChainGenerator.generate(
      topicPool,
      fallbackPool: fullPool,
      level: _level,
      random: _random,
    );

    if (!mounted) return;
    if (puzzle == null) {
      setState(() => _isLoading = false);
      return;
    }
    setState(() => _applyPuzzle(puzzle));
  }

  Future<void> _speakWord(String word) async {
    try {
      await _tts.stop();
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(GameSettingsService.instance.speechRate);
      await _tts.speak(word);
    } catch (_) {}
  }

  void _showFeedback(String msg, {bool isError = false}) {
    _feedbackTimer?.cancel();
    setState(() {
      _feedbackMessage = msg;
      _feedbackIsError = isError;
    });
    _feedbackTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() {
          _feedbackMessage = '';
          _feedbackIsError = false;
        });
      }
    });
  }

  void _selectRow(int rowIndex) {
    final puzzle = _puzzle;
    if (puzzle == null || _isFinished) return;
    if (_solvedRows.contains(rowIndex)) {
      _speakWord(puzzle.rows[rowIndex].wordModel.word);
      return;
    }
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _isGuessingKeyword = false;
      _selectedRow = rowIndex;
    });
  }

  void _toggleKeywordGuessMode() {
    final puzzle = _puzzle;
    if (puzzle == null || _isFinished) return;
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _isGuessingKeyword = !_isGuessingKeyword;
      if (_isGuessingKeyword) {
        // Pre-fill letters already unlocked by solved rows.
        _keywordGuessLetters = List<String>.generate(
          puzzle.keyword.length,
          (i) => _solvedRows.contains(i) ? puzzle.keyword[i] : '',
        );
      }
    });
  }

  void _handleKeyInput(String key) {
    final puzzle = _puzzle;
    if (puzzle == null || _isFinished || _isLoading) return;

    if (key == 'ENTER') {
      if (_isGuessingKeyword) {
        _submitKeywordGuess();
      } else {
        _submitActiveRow();
      }
      return;
    }

    if (key == 'BACK') {
      if (_isGuessingKeyword) {
        for (int i = _keywordGuessLetters.length - 1; i >= 0; i--) {
          if (_solvedRows.contains(i)) continue;
          if (_keywordGuessLetters[i].isNotEmpty) {
            setState(() => _keywordGuessLetters[i] = '');
            return;
          }
        }
      } else {
        if (_solvedRows.contains(_selectedRow)) return;
        final inputs = _rowInputs[_selectedRow]!;
        final locked = _revealedHintsByRow[_selectedRow]!;
        for (int i = inputs.length - 1; i >= 0; i--) {
          if (locked.contains(i)) continue;
          if (inputs[i].isNotEmpty) {
            setState(() => inputs[i] = '');
            return;
          }
        }
      }
      return;
    }

    // Single A-Z letter
    if (key.length != 1) return;
    final letter = key.toUpperCase();
    if (!RegExp(r'^[A-Z]$').hasMatch(letter)) return;

    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }

    if (_isGuessingKeyword) {
      final emptyIdx = _keywordGuessLetters.indexWhere((c) => c.isEmpty);
      if (emptyIdx != -1) {
        setState(() => _keywordGuessLetters[emptyIdx] = letter);
      }
      return;
    }

    if (_solvedRows.contains(_selectedRow)) return;
    final inputs = _rowInputs[_selectedRow]!;
    final emptyIdx = inputs.indexWhere((c) => c.isEmpty);
    if (emptyIdx != -1) {
      setState(() => inputs[emptyIdx] = letter);
    }
  }

  Future<void> _submitActiveRow() async {
    final puzzle = _puzzle;
    if (puzzle == null || _isFinished) return;
    if (_solvedRows.contains(_selectedRow)) return;

    final row = puzzle.rows[_selectedRow];
    final inputs = _rowInputs[_selectedRow]!;
    final attempt = inputs.join();

    if (attempt.length < row.normalized.length) {
      SoundEffectsService.instance.playFeedback(
        correct: false,
        lightWrong: true,
      );
      _showFeedback(
        '${Strings.keywordRowCluePrefix} ${_selectedRow + 1}: ${attempt.length}/${row.normalized.length}',
        isError: true,
      );
      return;
    }

    if (attempt == row.normalized) {
      SoundEffectsService.instance.playFeedback(correct: true);
      if (GameSettingsService.instance.hapticsEnabled) {
        HapticFeedback.mediumImpact();
      }
      unawaited(_speakWord(row.wordModel.word));

      final nextCombo = _combo + 1;
      final rowXp = 12 + (nextCombo >= 3 ? 6 : 0);
      unawaited(
        PlayerStatsService.instance.recordCorrectWord(
          row.wordModel.word,
          difficulty: row.wordModel.difficulty,
        ),
      );
      unawaited(MonetizationService.instance.addCoins(4));

      setState(() {
        _solvedRows.add(_selectedRow);
        _combo = nextCombo;
        _earnedXp += rowXp;
        _earnedCoins += 4;
      });
      _showFeedback('✓ ${row.wordModel.word} (${row.wordModel.meaning})');
      _juiceController.burst(
        label: '🔑 "${row.keywordLetter}" +$rowXp XP!',
        color: const Color(0xFFCA8A04),
      );

      if (_solvedRows.length >= puzzle.rows.length) {
        await _completeChain(earlySolve: false);
      } else {
        // Auto-select the next unsolved row smoothly.
        final nextRow = _findNextUnsolvedRow(_selectedRow, puzzle.rows.length);
        if (mounted && nextRow != null) {
          setState(() => _selectedRow = nextRow);
        }
      }
    } else {
      SoundEffectsService.instance.playFeedback(
        correct: false,
        lightWrong: true,
      );
      if (GameSettingsService.instance.hapticsEnabled) {
        HapticFeedback.lightImpact();
      }
      // Clear only non-hinted letters that are wrong so player can retry cleanly.
      final locked = _revealedHintsByRow[_selectedRow]!;
      setState(() {
        _combo = 0;
        _wrongShake++;
        for (int i = 0; i < inputs.length; i++) {
          if (!locked.contains(i) && inputs[i] != row.normalized[i]) {
            inputs[i] = '';
          }
        }
      });
      _showFeedback('✕ $attempt', isError: true);
    }
  }

  Future<void> _submitKeywordGuess() async {
    final puzzle = _puzzle;
    if (puzzle == null || _isFinished) return;
    final guess = _keywordGuessLetters.join();
    if (guess.length < puzzle.keyword.length) {
      setState(() => _wrongShake++);
      _showFeedback(Strings.guessKeywordHint, isError: true);
      return;
    }

    if (guess == puzzle.keyword) {
      final remainingRows = puzzle.rows.length - _solvedRows.length;
      // Unlock all remaining rows visually!
      for (int i = 0; i < puzzle.rows.length; i++) {
        _solvedRows.add(i);
        _rowInputs[i] = puzzle.rows[i].normalized.split('');
      }
      await _completeChain(earlySolve: remainingRows > 0);
    } else {
      SoundEffectsService.instance.playFeedback(
        correct: false,
        lightWrong: true,
      );
      if (GameSettingsService.instance.hapticsEnabled) {
        HapticFeedback.lightImpact();
      }
      setState(() {
        _combo = 0;
        _wrongShake++;
        for (int i = 0; i < _keywordGuessLetters.length; i++) {
          if (!_solvedRows.contains(i)) {
            _keywordGuessLetters[i] = '';
          }
        }
      });
      _showFeedback(Strings.keywordWrongGuess, isError: true);
    }
  }

  int? _findNextUnsolvedRow(int current, int total) {
    for (int offset = 1; offset <= total; offset++) {
      final idx = (current + offset) % total;
      if (!_solvedRows.contains(idx)) return idx;
    }
    return null;
  }

  void _useHint() {
    final puzzle = _puzzle;
    if (puzzle == null || _isFinished || _hintsRemaining <= 0) return;

    if (_isGuessingKeyword) {
      setState(() => _isGuessingKeyword = false);
    }
    if (_solvedRows.contains(_selectedRow)) {
      final next = _findNextUnsolvedRow(_selectedRow, puzzle.rows.length);
      if (next == null) return;
      _selectedRow = next;
    }

    final row = puzzle.rows[_selectedRow];
    final inputs = _rowInputs[_selectedRow]!;
    final locked = _revealedHintsByRow[_selectedRow]!;

    // Prioritize revealing an unrevealed non-keyword letter first, then anchor.
    int? targetIdx;
    for (int i = 0; i < row.normalized.length; i++) {
      if (i == row.anchorIndex) continue;
      if (!locked.contains(i) && inputs[i] != row.normalized[i]) {
        targetIdx = i;
        break;
      }
    }
    targetIdx ??=
        (!locked.contains(row.anchorIndex) &&
                inputs[row.anchorIndex] != row.normalized[row.anchorIndex])
            ? row.anchorIndex
            : null;
    if (targetIdx == null) return;

    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _hintsRemaining--;
      locked.add(targetIdx!);
      inputs[targetIdx] = row.normalized[targetIdx];
    });

    // If revealing the hint completed the row accurately, auto-submit it!
    if (inputs.join() == row.normalized) {
      unawaited(_submitActiveRow());
    }
  }

  Future<void> _completeChain({required bool earlySolve}) async {
    final puzzle = _puzzle;
    if (puzzle == null || _isFinished) return;
    _clockTimer?.cancel();

    final bonusXp =
        _level.completionBonusXp +
        (earlySolve ? _level.earlySolveBonusXp : 0);
    final bonusCoins = earlySolve ? 25 : 15;

    unawaited(
      PlayerStatsService.instance.recordCorrectWord(
        puzzle.keywordModel.word,
        difficulty: puzzle.keywordModel.difficulty,
      ),
    );
    unawaited(PlayerStatsService.instance.recordRoundCompleted());
    unawaited(MonetizationService.instance.addCoins(bonusCoins));
    SoundEffectsService.instance.playFeedback(correct: true);
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
    unawaited(_speakWord(puzzle.keywordModel.word));

    setState(() {
      _isFinished = true;
      _solvedEarly = earlySolve;
      _isGuessingKeyword = false;
      _earnedXp += bonusXp;
      _earnedCoins += bonusCoins;
    });
    _juiceController.burst(
      label:
          earlySolve
              ? '👑 EARLY SOLVE! ${puzzle.keyword}'
              : '👑 ${puzzle.keyword}!',
      color: Colors.amber.shade700,
    );
    _leftConfetti.play();
    _rightConfetti.play();
  }

  void _handleHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final logical = event.logicalKey;
    if (logical == LogicalKeyboardKey.enter ||
        logical == LogicalKeyboardKey.numpadEnter) {
      _handleKeyInput('ENTER');
    } else if (logical == LogicalKeyboardKey.backspace) {
      _handleKeyInput('BACK');
    } else {
      final char = event.character;
      if (char != null && RegExp(r'^[a-zA-Z]$').hasMatch(char)) {
        _handleKeyInput(char.toUpperCase());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final ui = ResponsiveUi.of(context);
    final isVi =
        (Localizations.maybeLocaleOf(context)?.languageCode ?? 'vi') == 'vi';

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleHardwareKey,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(gradient: theme.backgroundGradient),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              centerTitle: true,
              title: Text(Strings.modeKeywordChainTitle),
              actions: [
                IconButton(
                  tooltip: Strings.howToPlay,
                  icon: const Icon(Icons.help_outline_rounded),
                  onPressed:
                      () => ModeGuideSheet.show(
                        context,
                        GameModeType.keywordChain,
                        onStartInteractiveTour:
                            () =>
                                launchModeSpotlight(GameModeType.keywordChain),
                      ),
                ),
                IconButton(
                  tooltip: Strings.keywordNewChain,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _startNewChain,
                ),
              ],
            ),
            body: SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child:
                    _isLoading || _puzzle == null
                        ? ScreenLoadingView(
                          key: const ValueKey('loading'),
                          emoji: '🔑',
                          icon: Icons.vpn_key_rounded,
                          title: Strings.modeKeywordChainTitle,
                        )
                        : _isFinished
                        ? KeyedSubtree(
                          key: const ValueKey('summary'),
                          child: _buildSummary(theme, ui),
                        )
                        : KeyedSubtree(
                          key: const ValueKey('play'),
                          child: _buildPlayLayout(theme, ui, isVi),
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
      ),
    );
  }

  Widget _buildPlayLayout(ThemeColors theme, ResponsiveUi ui, bool isVi) {
    final puzzle = _puzzle!;
    scheduleModeSpotlightOnce(GameModeType.keywordChain);
    final maxW = min(ui.width - ui.horizontalPadding * 2, 540.0);

    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW + ui.horizontalPadding * 2),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: ui.horizontalPadding),
                child: Column(
                  children: [
                    const SizedBox(height: 2),
                    _buildHud(theme, puzzle, isVi),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          children: [
                            JuiceShake(
                              key: spotlightStep2Key,
                              trigger: _wrongShake,
                              child: _buildCrosswordChainBoard(
                                theme,
                                puzzle,
                                maxW,
                              ),
                            ),
                            const SizedBox(height: 10),
                            KeyedSubtree(
                              key: spotlightStep1Key,
                              child:
                                  _isGuessingKeyword
                                      ? _buildKeywordGuessPanel(theme, puzzle)
                                      : _buildActiveClueCard(theme, puzzle),
                            ),
                            if (_feedbackMessage.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              _buildFeedbackBanner(),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    KeyedSubtree(
                      key: spotlightStep3Key,
                      child: _buildQwertyKeyboard(theme, maxW),
                    ),
                    const SizedBox(height: 6),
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

  Widget _buildHud(ThemeColors theme, KeywordChainPuzzle puzzle, bool isVi) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: LiquidGlassSurface.decoration(
        context,
        theme,
        borderRadius: 16,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: theme.textColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children:
                  KeywordChainLevel.values.map((lvl) {
                    final selected = lvl == _level;
                    return GestureDetector(
                      onTap: () => _switchLevel(lvl),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              selected
                                  ? Colors.amber.shade700
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isVi ? lvl.badgeLabel : lvl.badgeLabelEn,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color:
                                selected
                                    ? Colors.white
                                    : theme.textColor.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.vpn_key_rounded,
                    size: 14,
                    color: Colors.amber.shade800,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${_solvedRows.length}/${puzzle.rows.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.textColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.timer_outlined,
                    size: 13.5,
                    color: theme.textColor.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 2),
                  ValueListenableBuilder<int>(
                    valueListenable: _elapsedSeconds,
                    builder: (_, sec, __) {
                      return Text(
                        _formatElapsed(sec),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: theme.textColor.withValues(alpha: 0.8),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCrosswordChainBoard(
    ThemeColors theme,
    KeywordChainPuzzle puzzle,
    double maxWidth,
  ) {
    final cols = puzzle.totalColumns;
    const rowBadgeWidth = 24.0;
    const gap = 3.0;
    const boardPad = 10.0;
    final availableForCells =
        maxWidth - boardPad * 2 - rowBadgeWidth - 6 - (cols - 1) * gap;
    final cellSize = (availableForCells / cols).clamp(24.0, 38.0);
    final gridWidth = cols * cellSize + (cols - 1) * gap;

    return Container(
      key: KeywordChainScreen.gridKey,
      width: double.infinity,
      padding: const EdgeInsets.all(boardPad),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.borderColor.withValues(alpha: 0.45),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Golden vertical Keyword column header marker
              Padding(
                padding: EdgeInsets.only(
                  left:
                      rowBadgeWidth +
                      6 +
                      puzzle.keywordColumn * (cellSize + gap) -
                      16,
                  bottom: 6,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade600, Colors.orange.shade600],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.vpn_key_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        Strings.keywordColumnLabel,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Horizontal word chain rows aligned along keywordColumn
              ...List.generate(puzzle.rows.length, (r) {
                final row = puzzle.rows[r];
                final startCol = puzzle.rowStartCol(r);
                final isSolved = _solvedRows.contains(r);
                final isSelected = !_isGuessingKeyword && r == _selectedRow;
                final inputs = _rowInputs[r] ?? const <String>[];
                final lockedHints = _revealedHintsByRow[r] ?? const <int>{};
                final nextEmptyIdx = inputs.indexWhere((c) => c.isEmpty);

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: r < puzzle.rows.length - 1 ? 5 : 0,
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _selectRow(r),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Row index pill
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: rowBadgeWidth,
                          height: cellSize * 0.78,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color:
                                isSolved
                                    ? const Color(0xFF10B981)
                                    : isSelected
                                    ? Colors.blue.shade600
                                    : theme.textColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child:
                              isSolved
                                  ? const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  )
                                  : Text(
                                    '${r + 1}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color:
                                          isSelected
                                              ? Colors.white
                                              : theme.textColor.withValues(
                                                alpha: 0.78,
                                              ),
                                    ),
                                  ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: gridWidth,
                          height: cellSize,
                          child: Row(
                            children: List.generate(cols, (c) {
                              final localIdx = c - startCol;
                              final isInsideWord =
                                  localIdx >= 0 &&
                                  localIdx < row.normalized.length;
                              final isKeywordCol = c == puzzle.keywordColumn;

                              if (!isInsideWord) {
                                return Container(
                                  width: cellSize,
                                  height: cellSize,
                                  margin: EdgeInsets.only(
                                    right: c < cols - 1 ? gap : 0,
                                  ),
                                );
                              }

                              final letter =
                                  isSolved
                                      ? row.normalized[localIdx]
                                      : (localIdx < inputs.length
                                          ? inputs[localIdx]
                                          : '');
                              final isHinted = lockedHints.contains(localIdx);
                              final isCursor =
                                  isSelected &&
                                  !isSolved &&
                                  localIdx == nextEmptyIdx;

                              Color bg;
                              Color border;
                              Color fg;

                              if (isSolved && isKeywordCol) {
                                bg = Colors.amber.shade600;
                                border = Colors.orange.shade800;
                                fg = Colors.white;
                              } else if (isSolved) {
                                bg = const Color(0xFF10B981);
                                border = const Color(0xFF059669);
                                fg = Colors.white;
                              } else if (isKeywordCol) {
                                bg =
                                    isSelected
                                        ? Colors.amber.shade100
                                        : Colors.amber.shade50;
                                border =
                                    isCursor
                                        ? Colors.blue.shade600
                                        : Colors.amber.shade700;
                                fg = Colors.amber.shade900;
                              } else if (isHinted) {
                                bg = Colors.blue.shade50;
                                border = Colors.blue.shade400;
                                fg = Colors.blue.shade800;
                              } else if (isSelected) {
                                bg = Colors.white;
                                border =
                                    isCursor
                                        ? Colors.blue.shade600
                                        : Colors.blue.shade300;
                                fg = theme.textColor;
                              } else {
                                bg = Colors.white.withValues(alpha: 0.72);
                                border = theme.borderColor.withValues(
                                  alpha: 0.35,
                                );
                                fg = theme.textColor.withValues(alpha: 0.85);
                              }

                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                width: cellSize,
                                height: cellSize,
                                margin: EdgeInsets.only(
                                  right: c < cols - 1 ? gap : 0,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: border,
                                    width:
                                        isKeywordCol || isCursor ? 2.0 : 1.2,
                                  ),
                                  boxShadow:
                                      isKeywordCol
                                          ? [
                                            BoxShadow(
                                              color: Colors.amber.withValues(
                                                alpha: isSolved ? 0.38 : 0.20,
                                              ),
                                              blurRadius: 5,
                                            ),
                                          ]
                                          : null,
                                ),
                                child: Text(
                                  letter,
                                  style: TextStyle(
                                    fontSize: (cellSize * 0.48).clamp(
                                      12.0,
                                      18.0,
                                    ),
                                    fontWeight: FontWeight.w900,
                                    color: fg,
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveClueCard(ThemeColors theme, KeywordChainPuzzle puzzle) {
    final row = puzzle.rows[_selectedRow];
    final canUseHint = _hintsRemaining > 0 && !_solvedRows.contains(_selectedRow);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: LiquidGlassSurface.decoration(
        context,
        theme,
        borderRadius: 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              WordVisualCard(
                word: row.wordModel.word,
                meaning: row.wordModel.meaning,
                size: WordVisualSize.compact,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${Strings.keywordRowCluePrefix} ${_selectedRow + 1} • ${row.normalized.length} letters',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: theme.iconColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.wordModel.meaning,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: theme.textColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Hint button
              Tooltip(
                message: Strings.revealLetter,
                child: Material(
                  color:
                      canUseHint
                          ? Colors.amber.shade700
                          : theme.textColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: KeywordChainScreen.hintButtonKey,
                    borderRadius: BorderRadius.circular(14),
                    onTap: canUseHint ? _useHint : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 16,
                            color:
                                canUseHint
                                    ? Colors.white
                                    : theme.textColor.withValues(alpha: 0.45),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '$_hintsRemaining',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color:
                                  canUseHint
                                      ? Colors.white
                                      : theme.textColor.withValues(alpha: 0.45),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  Strings.keywordTapRowHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textColor.withValues(alpha: 0.68),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.amber.shade700,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  key: KeywordChainScreen.guessKeywordButtonKey,
                  borderRadius: BorderRadius.circular(14),
                  onTap: _toggleKeywordGuessMode,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.vpn_key_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          Strings.guessKeywordCta,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeywordGuessPanel(ThemeColors theme, KeywordChainPuzzle puzzle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.shade50.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.amber.shade600, width: 1.8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.vpn_key_rounded, size: 18, color: Colors.amber.shade800),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  Strings.guessKeywordHint,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, color: Colors.amber.shade900),
                onPressed: _toggleKeywordGuessMode,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            alignment: WrapAlignment.center,
            children: List.generate(puzzle.keyword.length, (i) {
              final locked = _solvedRows.contains(i);
              final ch = _keywordGuessLetters[i];
              return Container(
                width: 34,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: locked ? Colors.amber.shade600 : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color:
                        locked ? Colors.orange.shade800 : Colors.amber.shade700,
                    width: 1.8,
                  ),
                ),
                child: Text(
                  ch,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: locked ? Colors.white : Colors.amber.shade900,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color:
            _feedbackIsError
                ? const Color(0xFFEF4444).withValues(alpha: 0.92)
                : const Color(0xFF10B981).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        _feedbackMessage,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildQwertyKeyboard(ThemeColors theme, double maxW) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children:
          _qwertyRows.map((keys) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:
                    keys.map((k) {
                      final isAction = k == 'ENTER' || k == 'BACK';
                      return Expanded(
                        flex: isAction ? 15 : 10,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Material(
                            color:
                                k == 'ENTER'
                                    ? (_isGuessingKeyword
                                        ? Colors.amber.shade700
                                        : const Color(0xFF10B981))
                                    : k == 'BACK'
                                    ? theme.textColor.withValues(alpha: 0.16)
                                    : theme.cardColor.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => _handleKeyInput(k),
                              child: Container(
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color:
                                        k == 'ENTER'
                                            ? Colors.transparent
                                            : theme.borderColor.withValues(
                                              alpha: 0.28,
                                            ),
                                  ),
                                ),
                                child:
                                    k == 'BACK'
                                        ? Icon(
                                          Icons.backspace_outlined,
                                          size: 17,
                                          color: theme.textColor,
                                        )
                                        : k == 'ENTER'
                                        ? const Icon(
                                          Icons.check_rounded,
                                          size: 20,
                                          color: Colors.white,
                                        )
                                        : Text(
                                          k,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: theme.textColor,
                                          ),
                                        ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            );
          }).toList(),
    );
  }

  Widget _buildSummary(ThemeColors theme, ResponsiveUi ui) {
    final puzzle = _puzzle!;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: ui.horizontalPadding,
            vertical: 16,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: LiquidGlassSurface.decoration(
              context,
              theme,
              borderRadius: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                WordVisualCard(
                  word: puzzle.keywordModel.word,
                  meaning: puzzle.keywordModel.meaning,
                  size: WordVisualSize.large,
                ),
                const SizedBox(height: 12),
                Text(
                  Strings.keywordChainComplete,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.amber.shade800,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _speakWord(puzzle.keywordModel.word),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          puzzle.keyword,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3.0,
                            color: theme.textColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.volume_up_rounded,
                          color: theme.iconColor,
                          size: 24,
                        ),
                      ],
                    ),
                  ),
                ),
                Text(
                  puzzle.keywordModel.meaning,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: theme.textColor.withValues(alpha: 0.85),
                  ),
                ),
                if (_solvedEarly) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade600,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '⚡ ${Strings.keywordEarlyBonus} (+${_level.earlySolveBonusXp} XP)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _statPill(
                      Icons.bolt_rounded,
                      '+$_earnedXp XP',
                      Colors.blue.shade600,
                    ),
                    _statPill(
                      Icons.monetization_on_rounded,
                      '+$_earnedCoins',
                      Colors.amber.shade800,
                    ),
                    _statPill(
                      Icons.timer_outlined,
                      _formatElapsed(_elapsedSeconds.value),
                      Colors.teal.shade700,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Solved chain word recap (tappable for TTS)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children:
                      puzzle.rows.map((r) {
                        return ActionChip(
                          avatar: const Icon(
                            Icons.volume_up_rounded,
                            size: 15,
                          ),
                          label: Text(
                            '${r.wordModel.word} (${r.wordModel.meaning})',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () => _speakWord(r.wordModel.word),
                        );
                      }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _startNewChain,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(Strings.keywordNewChain),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statPill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
