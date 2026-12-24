import 'dart:math';

import 'package:english_connect/models/model.dart';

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

/// Generates a guaranteed-solvable Word Search grid (default 8x8) with
/// horizontal, vertical, and diagonal placements.
class WordSearchGenerator {
  static const List<List<int>> _directions = [
    [0, 1], // right
    [1, 0], // down
    [1, 1], // down-right
    [-1, 1], // up-right
  ];

  static WordSearchPuzzle generate(
    List<WordModel> pool, {
    int size = 8,
    int maxWords = 5,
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
    // by 8-letter words, then sort that window longest-first for clean packing.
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

      final placement = _tryPlaceWord(grid, word, size, rng);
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

    // Fill remaining empty cells with natural English-weighted letters
    const fillerPool = 'EEEEAAAARRRRIIIIOOOOTTTTNNNNSSSSLLLLCCCCUDPMHGBFYWKV';
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        if (grid[r][c].isEmpty) {
          grid[r][c] = fillerPool[rng.nextInt(fillerPool.length)];
        }
      }
    }

    return WordSearchPuzzle(size: size, grid: grid, placedWords: placed);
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

  static List<GridCell>? _tryPlaceWord(
    List<List<String>> grid,
    String word,
    int size,
    Random rng,
  ) {
    final dirs = List<List<int>>.from(_directions)..shuffle(rng);
    for (int attempt = 0; attempt < 60; attempt++) {
      final dir = dirs[attempt % dirs.length];
      final cells = _cellsIfFits(
        grid,
        word,
        size,
        rng.nextInt(size),
        rng.nextInt(size),
        dir[0],
        dir[1],
      );
      if (cells != null) return cells;
    }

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
