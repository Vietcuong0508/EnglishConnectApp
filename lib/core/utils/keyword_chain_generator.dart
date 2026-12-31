import 'dart:math';

import 'package:english_connect/models/model.dart';

/// Progressive difficulty tiers for Keyword Chain ("Chuỗi Từ Khóa") mode.
enum KeywordChainLevel {
  easy(
    minKeywordLength: 5,
    maxKeywordLength: 5,
    maxHints: 3,
    completionBonusXp: 35,
    earlySolveBonusXp: 25,
    badgeLabel: '5 chữ',
    badgeLabelEn: '5-Key',
  ),
  medium(
    minKeywordLength: 6,
    maxKeywordLength: 6,
    maxHints: 2,
    completionBonusXp: 55,
    earlySolveBonusXp: 40,
    badgeLabel: '6 chữ',
    badgeLabelEn: '6-Key',
  ),
  hard(
    minKeywordLength: 7,
    maxKeywordLength: 8,
    maxHints: 1,
    completionBonusXp: 85,
    earlySolveBonusXp: 60,
    badgeLabel: '7-8 chữ',
    badgeLabelEn: '7-8 Key',
  );

  final int minKeywordLength;
  final int maxKeywordLength;
  final int maxHints;
  final int completionBonusXp;
  final int earlySolveBonusXp;
  final String badgeLabel;
  final String badgeLabelEn;

  const KeywordChainLevel({
    required this.minKeywordLength,
    required this.maxKeywordLength,
    required this.maxHints,
    required this.completionBonusXp,
    required this.earlySolveBonusXp,
    required this.badgeLabel,
    required this.badgeLabelEn,
  });
}

/// One horizontal clue row inside a [KeywordChainPuzzle].
///
/// The letter at [anchorIndex] inside [normalized] aligns vertically on the
/// puzzle's golden [KeywordChainPuzzle.keywordColumn], spelling the hidden
/// vertical keyword from top to bottom.
class KeywordChainRow {
  final int rowIndex;
  final WordModel wordModel;
  final String normalized;
  final int anchorIndex;
  final String keywordLetter;

  const KeywordChainRow({
    required this.rowIndex,
    required this.wordModel,
    required this.normalized,
    required this.anchorIndex,
    required this.keywordLetter,
  });
}

/// Complete, guaranteed-solvable Keyword Chain puzzle ("Chuỗi Từ Khóa").
class KeywordChainPuzzle {
  final WordModel keywordModel;
  final String keyword;
  final List<KeywordChainRow> rows;
  final int keywordColumn;
  final int totalColumns;

  const KeywordChainPuzzle({
    required this.keywordModel,
    required this.keyword,
    required this.rows,
    required this.keywordColumn,
    required this.totalColumns,
  });

  /// 0-based grid column where [rows[rowIndex]] begins.
  int rowStartCol(int rowIndex) => keywordColumn - rows[rowIndex].anchorIndex;

  /// Verifies that every horizontal row's anchor letter spells [keyword].
  bool get isValid {
    if (keyword.isEmpty || rows.length != keyword.length) return false;
    final buf = StringBuffer();
    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row.anchorIndex < 0 || row.anchorIndex >= row.normalized.length) {
        return false;
      }
      final ch = row.normalized[row.anchorIndex];
      if (ch != keyword[i] || ch != row.keywordLetter) return false;
      buf.write(ch);
    }
    return buf.toString() == keyword;
  }
}

/// Builds a staggered horizontal multi-word crossword chain whose vertical
/// golden column reveals a hidden English keyword.
class KeywordChainGenerator {
  static String cleanWord(String raw) {
    return raw.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
  }

  /// Generates a [KeywordChainPuzzle] from [primaryPool], optionally using
  /// [fallbackPool] to ensure every letter of the secret keyword finds a rich,
  /// non-repeating horizontal clue word while keeping total width compact.
  static KeywordChainPuzzle? generate(
    List<WordModel> primaryPool, {
    List<WordModel>? fallbackPool,
    KeywordChainLevel level = KeywordChainLevel.medium,
    Random? random,
  }) {
    final rng = random ?? Random();

    // Deduplicate pools by normalized A-Z spelling while keeping original models.
    final primaryDedup = _dedupeWords(primaryPool);
    final allClueWords = _dedupeWords([
      ...primaryPool,
      if (fallbackPool != null) ...fallbackPool,
    ]);

    if (allClueWords.length < 4) return null;

    // Candidate secret keywords matching the level's length bounds.
    List<({WordModel model, String norm})> keywordCandidates =
        primaryDedup
            .where(
              (e) =>
                  e.norm.length >= level.minKeywordLength &&
                  e.norm.length <= level.maxKeywordLength,
            )
            .toList();

    if (keywordCandidates.isEmpty) {
      keywordCandidates =
          allClueWords
              .where(
                (e) =>
                    e.norm.length >= level.minKeywordLength &&
                    e.norm.length <= level.maxKeywordLength,
              )
              .toList();
    }

    // Last-resort relaxation for very small custom pools.
    if (keywordCandidates.isEmpty) {
      keywordCandidates =
          allClueWords
              .where((e) => e.norm.length >= 4 && e.norm.length <= 9)
              .toList();
    }
    if (keywordCandidates.isEmpty) return null;

    keywordCandidates.shuffle(rng);

    // Filter horizontal clue words to compact 3..9 letter words so total grid
    // width stays legible on 360px phones (fallback to <= 11 if pool is tiny).
    var cluePool =
        allClueWords
            .where((e) => e.norm.length >= 3 && e.norm.length <= 9)
            .toList();
    if (cluePool.length < level.maxKeywordLength + 3) {
      cluePool =
          allClueWords
              .where((e) => e.norm.length >= 3 && e.norm.length <= 11)
              .toList();
    }

    // Try up to 24 candidate keywords and pick the most compact, well-staggered puzzle.
    KeywordChainPuzzle? bestPuzzle;
    int bestWidthScore = 1 << 30;

    final tryCount = min(keywordCandidates.length, 24);
    for (int kIdx = 0; kIdx < tryCount; kIdx++) {
      final kw = keywordCandidates[kIdx];
      final attempt = _buildChainForKeyword(kw.model, kw.norm, cluePool, rng);
      if (attempt == null) continue;

      // Prefer compact width (<= 11 columns) and balanced left/right staggering.
      final leftSpan = attempt.keywordColumn;
      final rightSpan = attempt.totalColumns - 1 - attempt.keywordColumn;
      final balancePenalty = (leftSpan - rightSpan).abs();
      final score = attempt.totalColumns * 10 + balancePenalty * 2;
      if (score < bestWidthScore) {
        bestWidthScore = score;
        bestPuzzle = attempt;
        if (attempt.totalColumns <= 10 && balancePenalty <= 2) {
          break;
        }
      }
    }

    return bestPuzzle;
  }

  static List<({WordModel model, String norm})> _dedupeWords(
    List<WordModel> raw,
  ) {
    final seen = <String>{};
    final out = <({WordModel model, String norm})>[];
    for (final w in raw) {
      final norm = cleanWord(w.word);
      if (norm.length < 3) continue;
      if (seen.add(norm)) {
        out.add((model: w, norm: norm));
      }
    }
    return out;
  }

  static KeywordChainPuzzle? _buildChainForKeyword(
    WordModel keywordModel,
    String keyword,
    List<({WordModel model, String norm})> cluePool,
    Random rng,
  ) {
    final used = <String>{keyword};
    final rows = <KeywordChainRow>[];
    int maxLeft = 0;
    int maxRight = 0;
    int? lastAnchor;

    for (int i = 0; i < keyword.length; i++) {
      final targetChar = keyword[i];
      final options = <({WordModel model, String norm, int anchor, double score})>[];

      for (final entry in cluePool) {
        if (used.contains(entry.norm)) continue;
        // Collect all indices where targetChar appears in this word.
        for (int pos = 0; pos < entry.norm.length; pos++) {
          if (entry.norm[pos] != targetChar) continue;
          final left = pos;
          final right = entry.norm.length - 1 - pos;
          final newWidth = max(maxLeft, left) + 1 + max(maxRight, right);

          // Score lower is better: keep grid width compact (ideal <= 10),
          // prefer 4-7 letter words, and vary anchor position so rows look
          // organically staggered like a classic crossword chain.
          double score = newWidth * 8.0;
          if (entry.norm.length < 4 || entry.norm.length > 8) {
            score += 6.0;
          }
          if (pos == 0 || pos == entry.norm.length - 1) {
            score += 4.5; // slight preference for interior crossings
          }
          if (lastAnchor != null && pos == lastAnchor) {
            score += 3.5; // encourage visually staggered columns
          }
          score += rng.nextDouble() * 5.0;

          options.add((
            model: entry.model,
            norm: entry.norm,
            anchor: pos,
            score: score,
          ));
        }
      }

      if (options.isEmpty) return null;
      options.sort((a, b) => a.score.compareTo(b.score));
      final topN = min(options.length, 4);
      final chosen = options[rng.nextInt(topN)];

      used.add(chosen.norm);
      maxLeft = max(maxLeft, chosen.anchor);
      maxRight = max(maxRight, chosen.norm.length - 1 - chosen.anchor);
      lastAnchor = chosen.anchor;

      rows.add(
        KeywordChainRow(
          rowIndex: i,
          wordModel: chosen.model,
          normalized: chosen.norm,
          anchorIndex: chosen.anchor,
          keywordLetter: targetChar,
        ),
      );
    }

    final totalCols = maxLeft + 1 + maxRight;
    final puzzle = KeywordChainPuzzle(
      keywordModel: keywordModel,
      keyword: keyword,
      rows: rows,
      keywordColumn: maxLeft,
      totalColumns: totalCols,
    );
    return puzzle.isValid ? puzzle : null;
  }
}
