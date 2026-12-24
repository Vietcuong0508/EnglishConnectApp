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

class WordSearchPuzzle {
  final int size;
  final List<List<String>> grid;
  final List<PlacedSearchWord> placedWords;

  const WordSearchPuzzle({
    required this.size,
    required this.grid,
    required this.placedWords,
  });
}

/// Generates a guaranteed-solvable Word Search grid (8x8 to 10x10) with
/// optional 8-direction reversed placements, letter intersections, and
/// false-start decoy fillers so hidden words genuinely camouflage in the grid.
class WordSearchGenerator {
  static const List<List<int>> _forwardDirections = [
    [0, 1], // right
    [1, 0], // down
    [1, 1], // down-right
    [-1, 1], // up-right
  ];

  static const List<List<int>> _reverseAndDiagonalDirections = [
    [1, 1], // down-right
    [-1, 1], // up-right
    [-1, -1], // up-left (reversed)
    [1, -1], // down-left (reversed)
    [0, -1], // left (reversed)
    [-1, 0], // up (reversed)
    [0, 1], // right
    [1, 0], // down
  ];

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

    // Pick eligible words that fit nicely inside the grid (3..size letters).
    final allCandidates =
        pool.where((w) {
          final clean = _cleanWord(w.word);
          return clean.length >= 3 && clean.length <= size;
        }).toList()..shuffle(rng);

    // Sample a balanced random window first so short/medium words aren't starved
    // by maximum-length words, then sort that window longest-first for clean packing.
    final windowSize = min(allCandidates.length, maxWords * 4);
    final candidates = allCandidates.take(windowSize).toList()
      ..sort(
        (a, b) =>
            _cleanWord(b.word).length.compareTo(_cleanWord(a.word).length),
      );
    if (windowSize < allCandidates.length) {
      candidates.addAll(allCandidates.skip(windowSize));
    }

    final placed = <PlacedSearchWord>[];
    final usedNormalized = <String>{};

    for (final candidate in candidates) {
      if (placed.length >= maxWords) break;
      final word = _cleanWord(candidate.word);
      if (!usedNormalized.add(word)) continue;

      final placement = _tryPlaceWord(
        grid,
        word,
        size,
        rng,
        allowReverse: allowReverse,
        preferHardDirections: preferHardDirections,
        encourageOverlap: placed.isNotEmpty,
      );
      if (placement != null) {
        for (int i = 0; i < word.length; i++) {
          final cell = placement[i];
          grid[cell.row][cell.col] = word[i];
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
      final dirs = _reverseAndDiagonalDirections;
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

  static int _overlapCount(List<List<String>> grid, List<GridCell> cells) {
    var count = 0;
    for (final cell in cells) {
      if (grid[cell.row][cell.col].isNotEmpty) count++;
    }
    return count;
  }

  static List<GridCell>? _tryPlaceWord(
    List<List<String>> grid,
    String word,
    int size,
    Random rng, {
    required bool allowReverse,
    required bool preferHardDirections,
    required bool encourageOverlap,
  }) {
    late final List<List<int>> dirs;
    if (!allowReverse) {
      dirs = List<List<int>>.from(_forwardDirections)..shuffle(rng);
    } else if (preferHardDirections) {
      // Keep reversed & diagonal directions prioritized before plain right/down.
      final hardDirs = List<List<int>>.from(
        _reverseAndDiagonalDirections.take(6),
      )..shuffle(rng);
      final basicDirs = List<List<int>>.from(
        _reverseAndDiagonalDirections.skip(6),
      )..shuffle(rng);
      dirs = [...hardDirs, ...basicDirs];
    } else {
      dirs = List<List<int>>.from(_reverseAndDiagonalDirections)..shuffle(rng);
    }

    List<GridCell>? bestFallback;
    final probeLimit = preferHardDirections ? 80 : 60;
    for (int attempt = 0; attempt < probeLimit; attempt++) {
      final dir =
          preferHardDirections && attempt < 48
              ? dirs[attempt % min(6, dirs.length)]
              : dirs[attempt % dirs.length];
      final cells = _cellsIfFits(
        grid,
        word,
        size,
        rng.nextInt(size),
        rng.nextInt(size),
        dir[0],
        dir[1],
      );
      if (cells != null) {
        if (!encourageOverlap || _overlapCount(grid, cells) > 0) {
          return cells;
        }
        bestFallback ??= cells;
      }
    }
    if (bestFallback != null) return bestFallback;

    // Deterministic fallback scan across all valid starts when random probes miss.
    for (final dir in dirs) {
      for (int r = 0; r < size; r++) {
        for (int c = 0; c < size; c++) {
          final cells = _cellsIfFits(grid, word, size, r, c, dir[0], dir[1]);
          if (cells != null) return cells;
        }
      }
    }
    return null;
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
