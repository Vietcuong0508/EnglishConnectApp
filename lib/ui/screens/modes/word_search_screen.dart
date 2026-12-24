import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/ad_banner_placeholder.dart';
import 'package:english_connect/ui/widgets/firework_effect.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:english_connect/ui/widgets/word_visual_card.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

/// Top-charting Store Word Search puzzle:
/// Ergonomic 8x8 letter grid with eager zero-scroll-hijack drag, 8-way compass
/// angle snapping, 2-tap start/end selection, layered highlighter capsules,
/// live selected-word preview, and interactive visual clue hints.
class WordSearchScreen extends StatefulWidget {
  static const Key boardKey = ValueKey('word_search_board');
  static const Key selectionPreviewKey = ValueKey('word_search_selection_preview');
  static const Key hintButtonKey = ValueKey('word_search_hint_button');

  final String? topicName;
  final WordDifficulty? difficulty;

  /// Optional prebuilt puzzle used for deterministic tests.
  @visibleForTesting
  final WordSearchPuzzle? initialPuzzle;

  const WordSearchScreen({
    super.key,
    this.topicName,
    this.difficulty,
    this.initialPuzzle,
  });

  @override
  State<WordSearchScreen> createState() => _WordSearchScreenState();
}

enum _SelectionFlashState { none, matched, missed }

class _WordSearchScreenState extends State<WordSearchScreen> {
  static const int _gridSize = 8;
  static const double _boardInset = 8.0; // 6px padding + 2px border
  static const double _dragSlopPx = 10.0;
  static const List<Color> _highlightPalette = [
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
  ];

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final FlutterTts _tts = FlutterTts();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  bool _isLoading = true;
  bool _isFinished = false;
  WordSearchPuzzle? _puzzle;
  final Map<String, Color> _foundWordColors = {};
  final List<_FoundWordRibbon> _foundRibbons = [];

  GridCell? _dragStart;
  Offset? _pointerDownLocal;
  bool _hasDraggedAway = false;
  GridCell? _tapAnchor;
  List<GridCell> _activeSelection = [];

  GridCell? _hintCell;
  List<GridCell> _flashCells = const [];
  String _flashLabel = '';
  _SelectionFlashState _flashState = _SelectionFlashState.none;
  Timer? _feedbackTimer;

  int _earnedXp = 0;

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    if (widget.initialPuzzle != null) {
      _puzzle = widget.initialPuzzle;
      _isLoading = false;
    } else {
      _startNewBoard();
    }
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  Future<void> _startNewBoard() async {
    _feedbackTimer?.cancel();
    setState(() {
      _isLoading = true;
      _isFinished = false;
      _foundWordColors.clear();
      _foundRibbons.clear();
      _dragStart = null;
      _pointerDownLocal = null;
      _hasDraggedAway = false;
      _tapAnchor = null;
      _activeSelection = [];
      _hintCell = null;
      _flashCells = const [];
      _flashLabel = '';
      _flashState = _SelectionFlashState.none;
      _earnedXp = 0;
    });

    var pool = await _wordService.getWordPool(
      topicName: widget.topicName,
      difficulty: widget.difficulty,
    );
    if (pool.length < 8) {
      pool = await _wordService.getWordPool();
    }

    final puzzle = WordSearchGenerator.generate(
      pool,
      size: _gridSize,
      maxWords: 5,
      random: _random,
    );
    if (!mounted) return;
    setState(() {
      _puzzle = puzzle;
      _isLoading = false;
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
    return SoundEffectsService.instance.playFeedback(
      correct: correct,
      lightWrong: true,
    );
  }

  void _triggerSelectionHaptic() {
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _triggerSuccessHaptic() {
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  GridCell? _cellFromLocal(
    Offset localPos,
    double boardExtent, {
    bool clampToEdges = true,
  }) {
    final innerExtent = boardExtent - _boardInset * 2;
    if (innerExtent <= 0) return null;
    final cellExtent = innerExtent / _gridSize;
    var col = ((localPos.dx - _boardInset) / cellExtent).floor();
    var row = ((localPos.dy - _boardInset) / cellExtent).floor();
    if (clampToEdges) {
      col = col.clamp(0, _gridSize - 1);
      row = row.clamp(0, _gridSize - 1);
    } else if (row < 0 || row >= _gridSize || col < 0 || col >= _gridSize) {
      return null;
    }
    return GridCell(row, col);
  }

  Offset _cellCenter(GridCell cell, double boardExtent) {
    final innerExtent = boardExtent - _boardInset * 2;
    final cellExtent = innerExtent / _gridSize;
    return Offset(
      _boardInset + (cell.col + 0.5) * cellExtent,
      _boardInset + (cell.row + 0.5) * cellExtent,
    );
  }

  bool _sameCellList(List<GridCell> a, List<GridCell> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _handleBoardPointerDown(Offset localPos, double boardSide) {
    if (_isFinished || _puzzle == null) return;
    final cell = _cellFromLocal(localPos, boardSide, clampToEdges: true);
    if (cell == null) return;

    _feedbackTimer?.cancel();
    _pointerDownLocal = localPos;
    _dragStart = cell;
    _hasDraggedAway = false;

    // Preserve tap-anchor visual until we know whether this gesture is a drag or 2nd tap.
    if (_tapAnchor == null) {
      _triggerSelectionHaptic();
      setState(() {
        _flashState = _SelectionFlashState.none;
        _flashCells = const [];
        _flashLabel = '';
        _activeSelection = [cell];
      });
    } else {
      setState(() {
        _flashState = _SelectionFlashState.none;
        _flashCells = const [];
        _flashLabel = '';
      });
    }
  }

  void _handleBoardPointerMove(Offset localPos, double boardSide) {
    final start = _dragStart;
    final downPos = _pointerDownLocal;
    if (_isFinished || _puzzle == null || start == null || downPos == null) {
      return;
    }

    final innerExtent = boardSide - _boardInset * 2;
    if (innerExtent <= 0) return;
    final cellExtent = innerExtent / _gridSize;

    final movedDistance = (localPos - downPos).distance;
    final currentCell = _cellFromLocal(localPos, boardSide, clampToEdges: true);
    if (!_hasDraggedAway &&
        movedDistance < _dragSlopPx &&
        currentCell == start) {
      return;
    }

    _hasDraggedAway = true;
    _tapAnchor = null;

    final startCenter = _cellCenter(start, boardSide);
    final dxCells = (localPos.dx - startCenter.dx) / cellExtent;
    final dyCells = (localPos.dy - startCenter.dy) / cellExtent;

    final snapped = WordSearchGenerator.snappedLineCells(
      start: start,
      dxCells: dxCells,
      dyCells: dyCells,
      gridSize: _gridSize,
    );

    if (snapped.isNotEmpty && !_sameCellList(_activeSelection, snapped)) {
      _triggerSelectionHaptic();
      setState(() => _activeSelection = snapped);
    }
  }

  void _handleBoardPointerUp(Offset localPos, double boardSide) {
    final start = _dragStart;
    final dragged = _hasDraggedAway;
    final selection = List<GridCell>.from(_activeSelection);

    _dragStart = null;
    _pointerDownLocal = null;
    _hasDraggedAway = false;

    if (_isFinished || _puzzle == null || start == null) return;

    if (dragged) {
      setState(() => _activeSelection = []);
      if (selection.length >= 2) {
        _checkSelection(selection);
      }
      return;
    }

    // Short tap without dragging -> ergonomic 2-tap Start -> End workflow.
    _handleTapCell(start);
  }

  void _handleBoardPointerCancel() {
    if (_dragStart == null && !_hasDraggedAway) return;
    setState(() {
      _dragStart = null;
      _pointerDownLocal = null;
      _hasDraggedAway = false;
      if (_tapAnchor == null) {
        _activeSelection = [];
      } else {
        _activeSelection = [_tapAnchor!];
      }
    });
  }

  void _handleTapCell(GridCell cell) {
    if (_isFinished || _puzzle == null) return;

    // 1st tap: set anchor cell
    if (_tapAnchor == null) {
      setState(() {
        _tapAnchor = cell;
        _activeSelection = [cell];
      });
      return;
    }

    // Tapping the same anchor cell again cancels it
    if (_tapAnchor == cell) {
      _triggerSelectionHaptic();
      setState(() {
        _tapAnchor = null;
        _activeSelection = [];
      });
      return;
    }

    // 2nd tap on aligned cell -> evaluate line immediately
    final line = WordSearchGenerator.straightLineCells(_tapAnchor!, cell);
    if (line.length >= 2) {
      setState(() {
        _tapAnchor = null;
        _activeSelection = [];
      });
      _checkSelection(line);
      return;
    }

    // 2nd tap on a non-aligned cell -> smoothly relocate anchor to the new cell
    _triggerSelectionHaptic();
    setState(() {
      _tapAnchor = cell;
      _activeSelection = [cell];
    });
  }

  void _clearTapAnchor() {
    if (_tapAnchor == null && _activeSelection.isEmpty) return;
    setState(() {
      _tapAnchor = null;
      _activeSelection = [];
    });
  }

  void _triggerHintForWord([PlacedSearchWord? specific]) {
    final puzzle = _puzzle;
    if (_isFinished || puzzle == null) return;

    PlacedSearchWord? target = specific;
    if (target == null || _foundWordColors.containsKey(target.normalized)) {
      for (final pw in puzzle.placedWords) {
        if (!_foundWordColors.containsKey(pw.normalized)) {
          target = pw;
          break;
        }
      }
    }
    if (target == null || target.cells.isEmpty) return;

    _triggerSelectionHaptic();
    setState(() {
      _hintCell = target!.cells.first;
    });
  }

  void _showSelectionFlash(
    List<GridCell> cells,
    String label,
    _SelectionFlashState state,
  ) {
    _feedbackTimer?.cancel();
    setState(() {
      _flashCells = cells;
      _flashLabel = label;
      _flashState = state;
    });
    _feedbackTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _flashCells = const [];
        _flashLabel = '';
        _flashState = _SelectionFlashState.none;
      });
    });
  }

  Future<void> _checkSelection(List<GridCell> cells) async {
    final puzzle = _puzzle;
    if (_isFinished || puzzle == null || cells.length < 2) return;

    final forward = cells.map((c) => puzzle.grid[c.row][c.col]).join();
    final backward = forward.split('').reversed.join();

    PlacedSearchWord? matched;
    for (final pw in puzzle.placedWords) {
      if (_foundWordColors.containsKey(pw.normalized)) continue;
      if (pw.normalized == forward || pw.normalized == backward) {
        matched = pw;
        break;
      }
    }

    if (matched != null) {
      final color =
          _highlightPalette[_foundWordColors.length % _highlightPalette.length];
      final completedBoard =
          _foundWordColors.length + 1 >= puzzle.placedWords.length;

      // Mark found/finished synchronously before async stats writes to block double-XP races.
      setState(() {
        _foundWordColors[matched!.normalized] = color;
        _foundRibbons.add(
          _FoundWordRibbon(
            start: cells.first,
            end: cells.last,
            color: color,
          ),
        );
        if (_hintCell != null && matched.cells.contains(_hintCell)) {
          _hintCell = null;
        }
        if (completedBoard) {
          _isFinished = true;
        }
      });

      if (!completedBoard) {
        _showSelectionFlash(
          cells,
          '✓ ${matched.wordModel.word}',
          _SelectionFlashState.matched,
        );
      }

      _triggerSuccessHaptic();
      _playFeedback(true);
      _speakWord(matched.wordModel.word);
      final xp = await PlayerStatsService.instance.recordCorrectWord(
        matched.wordModel.word,
        difficulty: matched.wordModel.difficulty,
      );
      if (!mounted) return;
      setState(() {
        _earnedXp += xp;
      });

      if (completedBoard) {
        await PlayerStatsService.instance.recordRoundCompleted();
        if (!mounted) return;
        setState(() {
          _earnedXp += 30;
        });
        _leftConfetti.play();
        _rightConfetti.play();
      }
    } else {
      _showSelectionFlash(cells, forward, _SelectionFlashState.missed);
      _playFeedback(false);
    }
  }

  String _selectionLetters(WordSearchPuzzle puzzle, List<GridCell> cells) {
    return cells.map((c) => puzzle.grid[c.row][c.col]).join(' ');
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
            title: Text(Strings.modeWordSearchTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.wordSearch,
                    ),
              ),
              IconButton(
                tooltip: Strings.playAgain,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _startNewBoard,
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
                        emoji: '🔍',
                        title: Strings.modeWordSearchTitle,
                      )
                      : _isFinished
                      ? KeyedSubtree(
                        key: const ValueKey('summary'),
                        child: _buildSummary(theme),
                      )
                      : KeyedSubtree(
                        key: const ValueKey('play'),
                        child: _buildPlayLayout(theme, ui),
                      ),
            ),
          ),
        ),
        FireworksEffect(
          leftController: _leftConfetti,
          rightController: _rightConfetti,
        ),
      ],
    );
  }

  Widget _buildPlayLayout(ThemeColors theme, ResponsiveUi ui) {
    final puzzle = _puzzle!;
    final isShortViewport = ui.height < 560;
    final boardSide = min(
      ui.width - ui.horizontalPadding * 2,
      min(ui.height * (isShortViewport ? 0.56 : 0.49), 424.0),
    ).clamp(268.0, 424.0);

    final hud = _buildHud(theme, puzzle);
    final previewBar = _buildSelectionPreviewBar(theme, puzzle, boardSide);
    final gridWidget = _buildInteractiveGrid(theme, puzzle, boardSide);
    final cluesWrap = _buildCluesWrap(theme, puzzle, boardSide);

    if (isShortViewport) {
      // Short landscape fallback: full page scrolls outside the board while
      // _BoardDragGestureRecognizer still claims every touch inside the board.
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
                    14,
                  ),
                  children: [
                    hud,
                    const SizedBox(height: 8),
                    previewBar,
                    const SizedBox(height: 6),
                    Center(child: gridWidget),
                    const SizedBox(height: 12),
                    cluesWrap,
                  ],
                ),
              ),
            ),
          ),
          const AdBannerPlaceholder(),
        ],
      );
    }

    // Standard portrait/tablet/desktop layout:
    // Board stays completely stationary (zero accidental scrolling while swiping),
    // while the 5 visual clues scroll independently below if needed.
    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ui.contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: ui.horizontalPadding),
                child: Column(
                  children: [
                    const SizedBox(height: 2),
                    hud,
                    const SizedBox(height: 8),
                    previewBar,
                    const SizedBox(height: 6),
                    Center(child: gridWidget),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: cluesWrap,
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

  Widget _buildHud(ThemeColors theme, WordSearchPuzzle puzzle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: LiquidGlassSurface.decoration(
        context,
        theme,
        borderRadius: 16,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              '🔍 ${Strings.wordsFoundLabel}: ${_foundWordColors.length}/${puzzle.placedWords.length}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.textColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '✨ +$_earnedXp XP',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: theme.iconColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionPreviewBar(
    ThemeColors theme,
    WordSearchPuzzle puzzle,
    double boardSide,
  ) {
    final hasActive = _activeSelection.isNotEmpty;
    final isMatchedFlash = _flashState == _SelectionFlashState.matched;
    final isMissedFlash = _flashState == _SelectionFlashState.missed;

    Color pillBg;
    Color pillBorder;
    Color textColor;
    String displayText;

    if (hasActive) {
      pillBg = Colors.blue.shade600;
      pillBorder = Colors.blue.shade300;
      textColor = Colors.white;
      displayText = _selectionLetters(puzzle, _activeSelection);
    } else if (isMatchedFlash) {
      pillBg = const Color(0xFF10B981);
      pillBorder = const Color(0xFF6EE7B7);
      textColor = Colors.white;
      displayText = _flashLabel;
    } else if (isMissedFlash) {
      pillBg = const Color(0xFFEF4444).withValues(alpha: 0.9);
      pillBorder = const Color(0xFFFCA5A5);
      textColor = Colors.white;
      displayText = '✕ $_flashLabel';
    } else {
      pillBg = theme.cardColor.withValues(alpha: 0.85);
      pillBorder = theme.borderColor.withValues(alpha: 0.35);
      textColor = theme.textColor.withValues(alpha: 0.78);
      displayText = Strings.wordSearchHint;
    }

    final isHighlightedPill = hasActive || isMatchedFlash || isMissedFlash;

    return SizedBox(
      width: boardSide,
      height: 38,
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              key: WordSearchScreen.selectionPreviewKey,
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              height: 36,
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: pillBorder, width: 1.2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      displayText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isHighlightedPill ? 15 : 11.5,
                        fontWeight:
                            isHighlightedPill
                                ? FontWeight.w800
                                : FontWeight.w600,
                        letterSpacing: hasActive ? 1.8 : 0.2,
                        color: textColor,
                      ),
                    ),
                  ),
                  if (_tapAnchor != null && !_hasDraggedAway) ...[
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _clearTapAnchor,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: Strings.revealLetter,
            child: Material(
              color: Colors.amber.shade600,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                key: WordSearchScreen.hintButtonKey,
                borderRadius: BorderRadius.circular(18),
                onTap: () => _triggerHintForWord(),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        Strings.hints,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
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
    );
  }

  Widget _buildInteractiveGrid(
    ThemeColors theme,
    WordSearchPuzzle puzzle,
    double boardSide,
  ) {
    final activeSet = _activeSelection.toSet();
    final flashSet = _flashCells.toSet();
    final activeCapsuleColor =
        _flashState == _SelectionFlashState.missed && _activeSelection.isEmpty
            ? const Color(0xFFEF4444)
            : _flashState == _SelectionFlashState.matched &&
                _activeSelection.isEmpty
            ? const Color(0xFF10B981)
            : Colors.blue.shade600;
    final capsuleCells =
        _activeSelection.isNotEmpty ? _activeSelection : _flashCells;

    return Semantics(
      label: Strings.modeWordSearchTitle,
      hint: Strings.wordSearchHint,
      child: RepaintBoundary(
        child: MouseRegion(
          cursor:
              _dragStart != null
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.grab,
          child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <Type, GestureRecognizerFactory>{
            _BoardDragGestureRecognizer: GestureRecognizerFactoryWithHandlers<
              _BoardDragGestureRecognizer
            >(() => _BoardDragGestureRecognizer(), (
              _BoardDragGestureRecognizer instance,
            ) {
              instance.onStart =
                  (localPos) => _handleBoardPointerDown(localPos, boardSide);
              instance.onUpdate =
                  (localPos) => _handleBoardPointerMove(localPos, boardSide);
              instance.onEnd =
                  (localPos) => _handleBoardPointerUp(localPos, boardSide);
              instance.onCancel = _handleBoardPointerCancel;
            }),
          },
          child: Container(
            key: WordSearchScreen.boardKey,
            width: boardSide,
            height: boardSide,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: theme.cardColor.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: theme.borderColor.withValues(alpha: 0.5),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.shadowColor.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Smooth translucent highlighter capsules behind letters
                IgnorePointer(
                  child: CustomPaint(
                    painter: _WordSearchHighlightPainter(
                      gridSize: _gridSize,
                      foundRibbons: List<_FoundWordRibbon>.unmodifiable(
                        _foundRibbons,
                      ),
                      activeCells: capsuleCells,
                      activeColor: activeCapsuleColor,
                      hintCell: _hintCell,
                    ),
                  ),
                ),
                // Crisp 8x8 letters
                Column(
                  children: List.generate(_gridSize, (r) {
                    return Expanded(
                      child: Row(
                        children: List.generate(_gridSize, (c) {
                          final cell = GridCell(r, c);
                          final isHighlighted =
                              activeSet.contains(cell) ||
                              (flashSet.contains(cell) &&
                                  _activeSelection.isEmpty);
                          final isAnchor = _tapAnchor == cell;

                          return Expanded(
                            child: Center(
                              child: AnimatedScale(
                                duration: const Duration(milliseconds: 90),
                                scale: isHighlighted || isAnchor ? 1.14 : 1.0,
                                child: Text(
                                  puzzle.grid[r][c],
                                  style: TextStyle(
                                    fontSize: boardSide / 18.5,
                                    fontWeight: FontWeight.w900,
                                    color:
                                        isHighlighted
                                            ? Colors.white
                                            : theme.textColor,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildCluesWrap(
    ThemeColors theme,
    WordSearchPuzzle puzzle,
    double boardSide,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children:
          puzzle.placedWords.map((pw) {
            final foundColor = _foundWordColors[pw.normalized];
            final isFound = foundColor != null;
            final isHinted =
                !isFound &&
                _hintCell != null &&
                pw.cells.isNotEmpty &&
                pw.cells.first == _hintCell;

            return ConstrainedBox(
              constraints: BoxConstraints(maxWidth: boardSide),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap:
                      isFound
                          ? () => _speakWord(pw.wordModel.word)
                          : () => _triggerHintForWord(pw),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isFound
                              ? foundColor.withValues(alpha: 0.16)
                              : isHinted
                              ? Colors.amber.withValues(alpha: 0.16)
                              : theme.cardColor.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color:
                            isFound
                                ? foundColor
                                : isHinted
                                ? Colors.amber.shade700
                                : theme.borderColor.withValues(alpha: 0.4),
                        width: isFound || isHinted ? 2 : 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WordVisualCard(
                          word: pw.wordModel.word,
                          meaning: pw.wordModel.meaning,
                          size: WordVisualSize.compact,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isFound
                                    ? '${pw.wordModel.word} ✓'
                                    : isHinted
                                    ? '${pw.normalized[0]}••• (${pw.normalized.length})'
                                    : '${pw.normalized.length} letters',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color:
                                      isFound
                                          ? foundColor
                                          : isHinted
                                          ? Colors.amber.shade800
                                          : theme.iconColor,
                                ),
                              ),
                              Text(
                                pw.wordModel.meaning,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: theme.textColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          isFound
                              ? Icons.volume_up_rounded
                              : Icons.lightbulb_outline_rounded,
                          size: 16,
                          color:
                              isFound
                                  ? foundColor
                                  : isHinted
                                  ? Colors.amber.shade800
                                  : theme.textColor.withValues(alpha: 0.45),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget _buildSummary(ThemeColors theme) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: LiquidGlassSurface.decoration(
            context,
            theme,
            borderRadius: 24,
            borderColor: Colors.blue.shade500,
            borderWidth: 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🔍🏆', style: TextStyle(fontSize: 50)),
              const SizedBox(height: 8),
              Text(
                Strings.wordSearchComplete,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: theme.textColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '✨ +$_earnedXp XP',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: theme.iconColor,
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
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _startNewBoard,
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

class _FoundWordRibbon {
  final GridCell start;
  final GridCell end;
  final Color color;

  const _FoundWordRibbon({
    required this.start,
    required this.end,
    required this.color,
  });
}

/// Paints layered translucent highlighter capsules for found words, the live
/// active drag selection, and the amber hint halo without rebuilding 64 tiles.
class _WordSearchHighlightPainter extends CustomPainter {
  final int gridSize;
  final List<_FoundWordRibbon> foundRibbons;
  final List<GridCell> activeCells;
  final Color activeColor;
  final GridCell? hintCell;

  const _WordSearchHighlightPainter({
    required this.gridSize,
    required this.foundRibbons,
    required this.activeCells,
    required this.activeColor,
    required this.hintCell,
  });

  Offset _centerOf(GridCell cell, double cellExtent) {
    return Offset(
      (cell.col + 0.5) * cellExtent,
      (cell.row + 0.5) * cellExtent,
    );
  }

  void _drawCapsule(
    Canvas canvas,
    Offset start,
    Offset end,
    double strokeWidth,
    Color fillColor,
    Color borderColor,
  ) {
    if ((start - end).distance < 0.5) {
      final radius = strokeWidth / 2;
      canvas.drawCircle(start, radius, Paint()..color = fillColor);
      canvas.drawCircle(
        start,
        radius,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      return;
    }

    final borderPaint =
        Paint()
          ..color = borderColor
          ..strokeWidth = strokeWidth + 2.4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
    canvas.drawLine(start, end, borderPaint);

    final fillPaint =
        Paint()
          ..color = fillColor
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
    canvas.drawLine(start, end, fillPaint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || gridSize <= 0) return;
    final cellExtent = size.width / gridSize;
    final capsuleWidth = cellExtent * 0.74;

    // 1. Found word ribbons (layered so intersections stay visible)
    for (final ribbon in foundRibbons) {
      _drawCapsule(
        canvas,
        _centerOf(ribbon.start, cellExtent),
        _centerOf(ribbon.end, cellExtent),
        capsuleWidth,
        ribbon.color.withValues(alpha: 0.28),
        ribbon.color.withValues(alpha: 0.72),
      );
    }

    // 2. Hinted starting cell halo
    if (hintCell != null) {
      final c = _centerOf(hintCell!, cellExtent);
      final r = cellExtent * 0.42;
      canvas.drawCircle(
        c,
        r,
        Paint()..color = Colors.amber.withValues(alpha: 0.30),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = Colors.amber.shade700
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // 3. Live drag / flash selection capsule
    if (activeCells.isNotEmpty) {
      _drawCapsule(
        canvas,
        _centerOf(activeCells.first, cellExtent),
        _centerOf(activeCells.last, cellExtent),
        capsuleWidth,
        activeColor.withValues(alpha: 0.84),
        activeColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WordSearchHighlightPainter oldDelegate) {
    return oldDelegate.foundRibbons.length != foundRibbons.length ||
        oldDelegate.activeCells != activeCells ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.hintCell != hintCell;
  }
}

/// Eager single-pointer gesture recognizer that claims the arena immediately on
/// pointer-down so parent scrollables can never steal vertical/diagonal swipes.
class _BoardDragGestureRecognizer extends OneSequenceGestureRecognizer {
  ValueChanged<Offset>? onStart;
  ValueChanged<Offset>? onUpdate;
  ValueChanged<Offset>? onEnd;
  VoidCallback? onCancel;

  int? _activePointer;

  @override
  String get debugDescription => 'word_search_board_drag';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
    onStart?.call(event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    if (event is PointerMoveEvent) {
      onUpdate?.call(event.localPosition);
    } else if (event is PointerUpEvent) {
      stopTrackingPointer(event.pointer);
      _activePointer = null;
      onEnd?.call(event.localPosition);
    } else if (event is PointerCancelEvent) {
      stopTrackingPointer(event.pointer);
      _activePointer = null;
      onCancel?.call();
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _activePointer = null;
  }
}
