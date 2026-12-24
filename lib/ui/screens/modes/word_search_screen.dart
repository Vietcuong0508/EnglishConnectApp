import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:english_connect/ui/widgets/ad_banner_placeholder.dart';
import 'package:english_connect/ui/widgets/firework_effect.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:english_connect/ui/widgets/word_visual_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

/// Top-charting Store Word Search puzzle:
/// Interactive 8x8 letter grid (drag OR tap start/end) with 5 visual + Vietnamese clues.
class WordSearchScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;

  const WordSearchScreen({super.key, this.topicName, this.difficulty});

  @override
  State<WordSearchScreen> createState() => _WordSearchScreenState();
}

class _WordSearchScreenState extends State<WordSearchScreen> {
  static const int _gridSize = 8;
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
  final GlobalKey _gridKey = GlobalKey();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  bool _isLoading = true;
  bool _isFinished = false;
  WordSearchPuzzle? _puzzle;
  final Map<String, Color> _foundWordColors = {};
  final Map<GridCell, Color> _foundCellColors = {};

  GridCell? _dragStart;
  List<GridCell> _activeSelection = [];
  int _earnedXp = 0;

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _startNewBoard();
  }

  @override
  void dispose() {
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  Future<void> _startNewBoard() async {
    setState(() {
      _isLoading = true;
      _isFinished = false;
      _foundWordColors.clear();
      _foundCellColors.clear();
      _dragStart = null;
      _activeSelection = [];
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

  GridCell? _cellFromLocal(Offset localPos, double boardExtent) {
    // Container has 6px padding + 2px border on every side (8px total inset).
    const inset = 8.0;
    final innerExtent = boardExtent - inset * 2;
    if (innerExtent <= 0) return null;
    final cellExtent = innerExtent / _gridSize;
    final col = ((localPos.dx - inset) / cellExtent).floor();
    final row = ((localPos.dy - inset) / cellExtent).floor();
    if (row < 0 || row >= _gridSize || col < 0 || col >= _gridSize) return null;
    return GridCell(row, col);
  }

  void _onTapCell(GridCell cell) {
    if (_isFinished || _puzzle == null) return;
    if (_dragStart == null) {
      setState(() {
        _dragStart = cell;
        _activeSelection = [cell];
      });
      return;
    }

    if (_dragStart == cell) {
      setState(() {
        _dragStart = null;
        _activeSelection = [];
      });
      return;
    }

    final line = WordSearchGenerator.straightLineCells(_dragStart!, cell);
    if (line.isNotEmpty) {
      _checkSelection(line);
    }
    setState(() {
      _dragStart = null;
      _activeSelection = [];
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
        for (final c in cells) {
          _foundCellColors[c] = color;
        }
        if (completedBoard) {
          _isFinished = true;
        }
      });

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
      _playFeedback(false);
    }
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
                        child: _buildBoard(theme, ui),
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

  Widget _buildBoard(ThemeColors theme, ResponsiveUi ui) {
    final puzzle = _puzzle!;
    final boardSide = min(
      ui.width - ui.horizontalPadding * 2,
      min(ui.height * 0.48, 420.0),
    ).clamp(260.0, 420.0);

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
                  // HUD
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 16),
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
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Interactive 8x8 Grid (RepaintBoundary + deduplicated pan updates)
                  Center(
                    child: RepaintBoundary(
                      child: GestureDetector(
                        onPanStart: (details) {
                          final cell = _cellFromLocal(
                            details.localPosition,
                            boardSide,
                          );
                          if (cell != null) {
                            setState(() {
                              _dragStart = cell;
                              _activeSelection = [cell];
                            });
                          }
                        },
                        onPanUpdate: (details) {
                          if (_dragStart == null) return;
                          final cell = _cellFromLocal(
                            details.localPosition,
                            boardSide,
                          );
                          if (cell == null) return;
                          if (_activeSelection.isNotEmpty &&
                              _activeSelection.last == cell) {
                            return;
                          }
                          final line = WordSearchGenerator.straightLineCells(
                            _dragStart!,
                            cell,
                          );
                          if (line.isNotEmpty) {
                            setState(() => _activeSelection = line);
                          }
                        },
                        onPanEnd: (_) {
                          final sel = List<GridCell>.from(_activeSelection);
                          setState(() {
                            _dragStart = null;
                            _activeSelection = [];
                          });
                          if (sel.length >= 2) {
                            _checkSelection(sel);
                          }
                        },
                        onPanCancel: () {
                          setState(() {
                            _dragStart = null;
                            _activeSelection = [];
                          });
                        },
                        child: Container(
                          key: _gridKey,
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
                                color: theme.shadowColor.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: List.generate(_gridSize, (r) {
                              return Expanded(
                                child: Row(
                                  children: List.generate(_gridSize, (c) {
                                    final cell = GridCell(r, c);
                                    final inActive = _activeSelection.contains(
                                      cell,
                                    );
                                    final foundColor = _foundCellColors[cell];
                                    final bg =
                                        inActive
                                            ? Colors.blue.shade600
                                            : (foundColor != null
                                                ? foundColor.withValues(
                                                  alpha: 0.28,
                                                )
                                                : Colors.transparent);

                                    return Expanded(
                                      child: GestureDetector(
                                        onTap: () => _onTapCell(cell),
                                        child: Container(
                                          margin: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: bg,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border:
                                                foundColor != null && !inActive
                                                    ? Border.all(
                                                      color: foundColor,
                                                      width: 1.4,
                                                    )
                                                    : null,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            puzzle.grid[r][c],
                                            style: TextStyle(
                                              fontSize: boardSide / 19,
                                              fontWeight: FontWeight.w900,
                                              color:
                                                  inActive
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
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    Strings.wordSearchHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textColor.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 5 Visual Clue Cards
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children:
                        puzzle.placedWords.map((pw) {
                          final foundColor = _foundWordColors[pw.normalized];
                          final isFound = foundColor != null;
                          return ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: boardSide),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isFound
                                        ? foundColor.withValues(alpha: 0.16)
                                        : theme.cardColor.withValues(
                                          alpha: 0.94,
                                        ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color:
                                      isFound
                                          ? foundColor
                                          : theme.borderColor.withValues(
                                            alpha: 0.4,
                                          ),
                                  width: isFound ? 2 : 1.2,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isFound
                                              ? '${pw.wordModel.word} ✓'
                                              : '${pw.normalized.length} letters',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color:
                                                isFound
                                                    ? foundColor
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
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                  ),
                ],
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
          decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24, borderColor: Colors.blue.shade500, borderWidth: 2),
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
                  color: Colors.blue.shade700,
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
