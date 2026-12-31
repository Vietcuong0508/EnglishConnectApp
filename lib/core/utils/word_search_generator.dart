import 'dart:math';

import 'package:english_connect/models/model.dart';

/// Progressive challenge tiers for Word Search mode.
enum WordSearchLevel {
  easy(
    gridSize: 8,
    wordCount: 5,
    allowReverse: false,
    preferHardDirections: false,
    decoyRatio: 0.25,
    maxHints: 2,
    hideLetterCount: false,
    completionBonusXp: 25,
  ),
  medium(
    gridSize: 9,
    wordCount: 6,
    allowReverse: true,
    preferHardDirections: false,
    decoyRatio: 0.52,
    maxHints: 2,
    hideLetterCount: false,
    completionBonusXp: 45,
  ),
  hard(
    gridSize: 10,
    wordCount: 7,
    allowReverse: true,
    preferHardDirections: true,
    decoyRatio: 0.72,
    maxHints: 1,
    hideLetterCount: true,
    completionBonusXp: 70,
  );

  final int gridSize;
  final int wordCount;
  final bool allowReverse;
  final bool preferHardDirections;
  final double decoyRatio;
  final int maxHints;
  final bool hideLetterCount;
  final int completionBonusXp;

  const WordSearchLevel({
    required this.gridSize,
    required this.wordCount,
    required this.allowReverse,
    required this.preferHardDirections,
    required this.decoyRatio,
    required this.maxHints,
    required this.hideLetterCount,
    required this.completionBonusXp,
  });

  String get gridBadge => '${gridSize}x$gridSize';
}

class GridCell {
  final int row;
  final int col;
  const GridCell(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      other is GridCell && other.row == row && other.col == col;

  @override
  int get hashCode => row * 31 + col;
}

class PlacedSearchWord {
  final WordModel wordModel;
  final String normalized;
  final List<GridCell> cells;

  const PlacedSearchWord({
    required this.wordModel,
    required this.normalized,
    required this.cells,
  });
}

/// Orientation axis bucket used to guarantee horizontal, vertical & diagonal diversity.
enum WordSearchAxis { horizontal, vertical, diagonalDown, diagonalUp }

class WordSearchPuzzle {
  final int size;
  final List<List<String>> grid;
  final List<PlacedSearchWord> placedWords;

  const WordSearchPuzzle({
    required this.size,
    required this.grid,
    required this.placedWords,
  });

  /// Number of distinct grid cells shared (overlapped) by 2 or more words.
  int get intersectionCount {
    final counts = <GridCell, int>{};
    for (final pw in placedWords) {
      for (final cell in pw.cells) {
        counts[cell] = (counts[cell] ?? 0) + 1;
      }
    }
    return counts.values.where((c) => c >= 2).length;
  }

  /// Set of distinct orientation axes present across all placed words.
  Set<WordSearchAxis> get orientationAxes {
    final axes = <WordSearchAxis>{};
    for (final pw in placedWords) {
      if (pw.cells.length < 2) continue;
      final dr = (pw.cells[1].row - pw.cells[0].row).sign;
      final dc = (pw.cells[1].col - pw.cells[0].col).sign;
      axes.add(WordSearchGenerator.axisForDelta(dr, dc));
    }
    return axes;
  }
}

/// Generates a guaranteed-solvable Word Search grid (8x8 to 10x10) with
/// balanced horizontal/vertical/diagonal diversity, active cross-axis letter
/// intersections (overlapping words), 8-direction reversed placements, and
/// false-start decoy fillers so hidden words genuinely camouflage in the grid.
class WordSearchGenerator {
  static const List<List<int>> _forwardDirections = [
    [0, 1], // right
    [1, 0], // down
    [1, 1], // down-right
    [-1, 1], // up-right
  ];

  static const List<List<int>> _allEightDirections = [
    [1, 1], // down-right
    [-1, 1], // up-right
    [-1, -1], // up-left (reversed)
    [1, -1], // down-left (reversed)
    [0, -1], // left (reversed)
    [-1, 0], // up (reversed)
    [0, 1], // right
    [1, 0], // down
  ];

  static WordSearchAxis axisForDelta(int dr, int dc) {
    if (dr == 0) return WordSearchAxis.horizontal;
    if (dc == 0) return WordSearchAxis.vertical;
    return (dr * dc > 0)
        ? WordSearchAxis.diagonalDown
        : WordSearchAxis.diagonalUp;
  }

  static bool _isDiagonal(int dr, int dc) => dr != 0 && dc != 0;
  static bool _isReversed(int dr, int dc) => dc < 0 || (dc == 0 && dr < 0);

  static WordSearchPuzzle generate(
    List<WordModel> pool, {
    int size = 8,
    int maxWords = 5,
    bool allowReverse = false,
    bool preferHardDirections = false,
    double decoyRatio = 0.0,
    Random? random,
  }) {
    final rng = random ?? Random();
    final grid = List.generate(size, (_) => List<String>.filled(size, ''));

    // Pick eligible words that fit inside the grid (3..size letters).
    final allCandidates =
        pool.where((w) {
          final clean = _cleanWord(w.word);
          return clean.length >= 3 && clean.length <= size;
        }).toList()..shuffle(rng);

    // Balance word lengths so diagonals & cross-axis overlaps have ample room:
    // keep at most 1-2 full-span words (length >= size - 1) and fill the rest
    // with agile 4..(size - 2) words that intersect cleanly on every axis.
    final agile = <WordModel>[];
    final longWords = <WordModel>[];
    for (final w in allCandidates) {
      final len = _cleanWord(w.word).length;
      if (len >= size - 1) {
        longWords.add(w);
      } else {
        agile.add(w);
      }
    }

    final maxLongInPrimary = maxWords >= 6 ? 2 : 1;
    final primary = <WordModel>[
      ...longWords.take(maxLongInPrimary),
      ...agile.take(max(maxWords * 3, 18)),
    ];
    // Sort primary window with longest-first ONLY among the first 2 anchor words
    // so intersections build out naturally, while keeping remaining words mixed.
    primary.sort(
      (a, b) => _cleanWord(b.word).length.compareTo(_cleanWord(a.word).length),
    );
    final candidates = <WordModel>[
      ...primary,
      ...agile.skip(max(maxWords * 3, 18)),
      ...longWords.skip(maxLongInPrimary),
    ];

    final placed = <PlacedSearchWord>[];
    final usedNormalized = <String>{};
    final axisCounts = <WordSearchAxis, int>{
      for (final a in WordSearchAxis.values) a: 0,
    };
    final cellAxes = <GridCell, Set<WordSearchAxis>>{};

    for (final candidate in candidates) {
      if (placed.length >= maxWords) break;
      final word = _cleanWord(candidate.word);
      if (!usedNormalized.add(word)) continue;

      final placement = _findBestPlacement(
        grid,
        word,
        size,
        rng,
        allowReverse: allowReverse,
        preferHardDirections: preferHardDirections,
        placedCount: placed.length,
        axisCounts: axisCounts,
        cellAxes: cellAxes,
      );
      if (placement != null) {
        final dr = (placement[1].row - placement[0].row).sign;
        final dc = (placement[1].col - placement[0].col).sign;
        final axis = axisForDelta(dr, dc);
        axisCounts[axis] = (axisCounts[axis] ?? 0) + 1;
        for (int i = 0; i < word.length; i++) {
          final cell = placement[i];
          grid[cell.row][cell.col] = word[i];
          cellAxes.putIfAbsent(cell, () => <WordSearchAxis>{}).add(axis);
        }
        placed.add(
          PlacedSearchWord(
            wordModel: candidate,
            normalized: word,
            cells: placement,
          ),
        );
      }
    }

    _fillRemainingCells(
      grid,
      size,
      placed,
      decoyRatio.clamp(0.0, 1.0),
      rng,
    );

    return WordSearchPuzzle(size: size, grid: grid, placedWords: placed);
  }

  static void _fillRemainingCells(
    List<List<String>> grid,
    int size,
    List<PlacedSearchWord> placed,
    double decoyRatio,
    Random rng,
  ) {
    const fillerPool = 'EEEEAAAARRRRIIIIOOOOTTTTNNNNSSSSLLLLCCCCUDPMHGBFYWKV';

    // 1. Plant false-start 2-letter decoys (e.g. "CA", "TI") in empty cells so
    //    scanning only for a word's first letter creates genuine misdirection.
    if (decoyRatio > 0 && placed.isNotEmpty) {
      final decoyPairsTarget = (size * size * decoyRatio * 0.14).round();
      final dirs = _allEightDirections;
      for (int i = 0; i < decoyPairsTarget; i++) {
        final pw = placed[rng.nextInt(placed.length)];
        if (pw.normalized.length < 2) continue;
        final r0 = rng.nextInt(size);
        final c0 = rng.nextInt(size);
        if (grid[r0][c0].isNotEmpty) continue;
        final dir = dirs[rng.nextInt(dirs.length)];
        final r1 = r0 + dir[0];
        final c1 = c0 + dir[1];
        if (r1 < 0 || r1 >= size || c1 < 0 || c1 >= size) continue;
        if (grid[r1][c1].isNotEmpty) continue;
        grid[r0][c0] = pw.normalized[0];
        grid[r1][c1] = pw.normalized[1];
      }
    }

    // Build weighted decoy alphabet from placed words (emphasizing starting letters).
    final decoyLetters = StringBuffer();
    for (final pw in placed) {
      if (pw.normalized.isEmpty) continue;
      decoyLetters.write(pw.normalized[0]);
      decoyLetters.write(pw.normalized[0]);
      decoyLetters.write(pw.normalized);
    }
    final decoyPool = decoyLetters.toString();

    // 2. Fill remaining empty cells with decoy-weighted + natural English letters.
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        if (grid[r][c].isEmpty) {
          if (decoyPool.isNotEmpty && rng.nextDouble() < decoyRatio) {
            grid[r][c] = decoyPool[rng.nextInt(decoyPool.length)];
          } else {
            grid[r][c] = fillerPool[rng.nextInt(fillerPool.length)];
          }
        }
      }
    }
  }

  static String _cleanWord(String raw) {
    return raw.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
  }

  static List<GridCell>? _cellsIfFits(
    List<List<String>> grid,
    String word,
    int size,
    int startR,
    int startC,
    int dr,
    int dc,
  ) {
    final endR = startR + dr * (word.length - 1);
    final endC = startC + dc * (word.length - 1);
    if (endR < 0 || endR >= size || endC < 0 || endC >= size) return null;

    final cells = <GridCell>[];
    for (int i = 0; i < word.length; i++) {
      final r = startR + dr * i;
      final c = startC + dc * i;
      final existing = grid[r][c];
      if (existing.isNotEmpty && existing != word[i]) {
        return null;
      }
      cells.add(GridCell(r, c));
    }
    return cells;
  }

  /// Exhaustively evaluates all valid placements across the grid and scores
  /// them for:
  /// 1) Cross-axis letter intersections ("đè chữ"), rejecting parallel overlaps.
  /// 2) Orientation diversity across horizontal, vertical, and both diagonals.
  /// 3) Diagonal & reversed challenge weighting + randomized top-k selection.
  static List<GridCell>? _findBestPlacement(
    List<List<String>> grid,
    String word,
    int size,
    Random rng, {
    required bool allowReverse,
    required bool preferHardDirections,
    required int placedCount,
    required Map<WordSearchAxis, int> axisCounts,
    required Map<GridCell, Set<WordSearchAxis>> cellAxes,
  }) {
    final dirs = allowReverse ? _allEightDirections : _forwardDirections;
    final minAxisCount = axisCounts.values.reduce(min);
    final center = (size - 1) / 2.0;

    final scored = <({double score, List<GridCell> cells})>[];

    for (final dir in dirs) {
      final dr = dir[0];
      final dc = dir[1];
      final axis = axisForDelta(dr, dc);
      final axisCount = axisCounts[axis] ?? 0;
      final isDiag = _isDiagonal(dr, dc);
      final isRev = _isReversed(dr, dc);

      // Base orientation score: strongly reward unused/under-represented axes
      // and penalize repeating the same axis (prevents all-horizontal boards).
      double dirBase = 0;
      if (axisCount == 0) {
        dirBase += 78;
      } else if (axisCount == minAxisCount) {
        dirBase += 28;
      } else {
        dirBase -= 48.0 * (axisCount - minAxisCount);
      }

      if (isDiag) {
        dirBase += preferHardDirections ? 40 : (allowReverse ? 26 : 16);
      }
      if (allowReverse && isRev) {
        dirBase += preferHardDirections ? 34 : 20;
      }

      for (int r = 0; r < size; r++) {
        for (int c = 0; c < size; c++) {
          final cells = _cellsIfFits(grid, word, size, r, c, dr, dc);
          if (cells == null) continue;

          int crossOverlaps = 0;
          int sameAxisOverlaps = 0;
          for (final cell in cells) {
            final axesHere = cellAxes[cell];
            if (axesHere != null && axesHere.isNotEmpty) {
              if (axesHere.contains(axis)) {
                sameAxisOverlaps++;
              } else {
                crossOverlaps++;
              }
            }
          }

          // Never allow a word to run on top of an existing word along the same axis.
          if (sameAxisOverlaps > 0) continue;

          double score = dirBase;

          // Strong reward for crossing existing words ("đè chữ") once at least
          // one anchor word is on the board.
          if (placedCount > 0 && crossOverlaps > 0) {
            final firstBonus = preferHardDirections ? 105.0 : 85.0;
            final extraBonus = preferHardDirections ? 60.0 : 48.0;
            score += firstBonus + (crossOverlaps - 1) * extraBonus;
          }

          // First word prefers passing near the center so subsequent words can
          // easily intersect it from every direction.
          if (placedCount == 0) {
            final mid = cells[cells.length ~/ 2];
            final distFromCenter =
                (mid.row - center).abs() + (mid.col - center).abs();
            score += max(0, 18.0 - distFromCenter * 3.0);
          }

          // Add light random jitter so every generated board feels genuinely fresh.
          score += rng.nextDouble() * 20.0;
          scored.add((score: score, cells: cells));
        }
      }
    }

    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.score.compareTo(a.score));

    // Randomly pick from the top tier (within 14 points of the best) so the
    // board stays unpredictable without sacrificing crossing/axis quality.
    final topScore = scored.first.score;
    final topTier =
        scored.where((e) => e.score >= topScore - 14.0).take(5).toList();
    return topTier[rng.nextInt(topTier.length)].cells;
  }

  /// Returns all straight-line cells (horizontal, vertical, or 45° diagonal)
  /// between [start] and [end], or an empty list if not aligned.
  static List<GridCell> straightLineCells(GridCell start, GridCell end) {
    final dr = end.row - start.row;
    final dc = end.col - start.col;
    if (dr == 0 && dc == 0) return [start];

    final absR = dr.abs();
    final absC = dc.abs();
    if (dr != 0 && dc != 0 && absR != absC) return const [];

    final steps = max(absR, absC);
    final stepR = dr == 0 ? 0 : (dr > 0 ? 1 : -1);
    final stepC = dc == 0 ? 0 : (dc > 0 ? 1 : -1);

    return List<GridCell>.generate(
      steps + 1,
      (i) => GridCell(start.row + stepR * i, start.col + stepC * i),
    );
  }

  /// Projects a continuous drag vector ([dxCells], [dyCells]) in cell units
  /// from [start] onto the nearest of the 8 compass rays (0°, 45°, 90°, ...),
  /// clamping cleanly to `[0, gridSize - 1]` so slightly off-axis or past-edge
  /// swipes still select the intended word effortlessly.
  static List<GridCell> snappedLineCells({
    required GridCell start,
    required double dxCells,
    required double dyCells,
    required int gridSize,
  }) {
    if (gridSize <= 0) return const [];
    final distance = sqrt(dxCells * dxCells + dyCells * dyCells);
    if (distance < 0.35) return [start];

    const compassDirs = <List<int>>[
      [0, 1], // 0°   right
      [1, 1], // 45°  down-right
      [1, 0], // 90°  down
      [1, -1], // 135° down-left
      [0, -1], // 180° left
      [-1, -1], // 225° up-left
      [-1, 0], // 270° up
      [-1, 1], // 315° up-right
    ];

    final angle = atan2(dyCells, dxCells);
    final rawSector = (angle / (pi / 4)).round();
    final sector = ((rawSector % 8) + 8) % 8;
    final dir = compassDirs[sector];
    final dr = dir[0];
    final dc = dir[1];

    // Scalar projection in discrete grid steps along (dr, dc).
    final projectedSteps =
        ((dxCells * dc + dyCells * dr) / (dc * dc + dr * dr)).round();
    if (projectedSteps <= 0) return [start];

    final cells = <GridCell>[start];
    for (int step = 1; step <= projectedSteps; step++) {
      final r = start.row + dr * step;
      final c = start.col + dc * step;
      if (r < 0 || r >= gridSize || c < 0 || c >= gridSize) break;
      cells.add(GridCell(r, c));
    }
    return cells;
  }
}
