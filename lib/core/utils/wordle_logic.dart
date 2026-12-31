import 'package:english_connect/models/model.dart';

enum LetterMatchState { empty, absent, present, correct }

/// Evaluates a Wordle-style guess against [target] using standard two-pass
/// duplicate-letter accounting (exact matches first, then remaining yellow matches).
List<LetterMatchState> evaluateWordleGuess(String guess, String target) {
  final g = guess.trim().toLowerCase();
  final t = target.trim().toLowerCase();
  if (g.length != t.length || g.isEmpty) {
    return List.filled(t.length, LetterMatchState.empty);
  }

  final result = List<LetterMatchState>.filled(
    t.length,
    LetterMatchState.absent,
  );
  final remainingCounts = <String, int>{};

  // Pass 1: mark exact matches and count unmatched target letters.
  for (int i = 0; i < t.length; i++) {
    if (g[i] == t[i]) {
      result[i] = LetterMatchState.correct;
    } else {
      remainingCounts[t[i]] = (remainingCounts[t[i]] ?? 0) + 1;
    }
  }

  // Pass 2: mark present-but-misplaced letters up to remaining count.
  for (int i = 0; i < t.length; i++) {
    if (result[i] == LetterMatchState.correct) continue;
    final count = remainingCounts[g[i]] ?? 0;
    if (count > 0) {
      result[i] = LetterMatchState.present;
      remainingCounts[g[i]] = count - 1;
    }
  }

  return result;
}

/// Normalizes a word to pure A-Z lowercase letters suitable for Wordle guessing.
String normalizeAlphaWord(String word) {
  return word.replaceAll(RegExp(r'[^a-zA-Z]'), '').toLowerCase();
}

/// Picks a deterministic daily challenge word for [date] from eligible 4–7 letter words.
WordModel? selectDailyWord(DateTime date, List<WordModel> pool) {
  final eligible =
      pool.where((w) {
        final clean = normalizeAlphaWord(w.word);
        return clean.length >= 4 && clean.length <= 7;
      }).toList();
  if (eligible.isEmpty) return null;

  final daySeed = date.year * 10000 + date.month * 100 + date.day;
  // Keep intermediate product well below JS Number.MAX_SAFE_INTEGER (2^53 - 1)
  // so Flutter Web and native Android/iOS pick the exact same Daily Wordle word.
  final hash = (daySeed * 48271) % 2147483647;
  return eligible[hash.abs() % eligible.length];
}

String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
