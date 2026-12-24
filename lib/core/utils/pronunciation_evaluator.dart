import 'dart:math';

class PronunciationResult {
  final int scorePercent;
  final bool passed;
  final String normalizedSpoken;
  final String bestMatchedToken;

  const PronunciationResult({
    required this.scorePercent,
    required this.passed,
    required this.normalizedSpoken,
    required this.bestMatchedToken,
  });
}

/// Evaluates how accurately a spoken English transcript answers "What is this?"
/// for [targetWord], supporting both single-word answers ("apple") and natural
/// full sentences ("It is an apple", "This is a dog", "That's emerald").
PronunciationResult evaluateSpokenAnswer(
  String transcript,
  String targetWord, {
  int passThreshold = 75,
}) {
  final cleanTarget = _normalize(targetWord);
  final cleanTranscript = _normalize(transcript);

  if (cleanTarget.isEmpty || cleanTranscript.isEmpty) {
    return PronunciationResult(
      scorePercent: 0,
      passed: false,
      normalizedSpoken: cleanTranscript,
      bestMatchedToken: '',
    );
  }

  final tokens = cleanTranscript
      .split(' ')
      .where((t) => t.isNotEmpty)
      .toList();
  final targetTokens = cleanTarget
      .split(' ')
      .where((t) => t.isNotEmpty)
      .toList();

  // Exact full match or exact word/phrase presence inside a natural sentence ("it is an apple" / "it is ice cream")
  if (cleanTranscript == cleanTarget || tokens.contains(cleanTarget)) {
    return PronunciationResult(
      scorePercent: 100,
      passed: true,
      normalizedSpoken: cleanTranscript,
      bestMatchedToken: cleanTarget,
    );
  }

  if (targetTokens.length > 1 && tokens.length >= targetTokens.length) {
    for (int i = 0; i <= tokens.length - targetTokens.length; i++) {
      final ngram = tokens.sublist(i, i + targetTokens.length).join(' ');
      if (ngram == cleanTarget) {
        return PronunciationResult(
          scorePercent: 100,
          passed: true,
          normalizedSpoken: cleanTranscript,
          bestMatchedToken: ngram,
        );
      }
    }
  }

  // Compare target against each spoken token (and full transcript) to get best match
  int bestScore = _similarityPercent(cleanTranscript, cleanTarget);
  String bestToken = cleanTranscript;

  for (final token in tokens) {
    final s = _similarityPercent(token, cleanTarget);
    if (s > bestScore) {
      bestScore = s;
      bestToken = token;
    }
  }

  // Check multi-word n-grams when the target itself contains multiple words (e.g. "ice cream")
  if (targetTokens.length > 1 && tokens.length >= targetTokens.length) {
    for (int i = 0; i <= tokens.length - targetTokens.length; i++) {
      final ngram = tokens.sublist(i, i + targetTokens.length).join(' ');
      final s = _similarityPercent(ngram, cleanTarget);
      if (s > bestScore) {
        bestScore = s;
        bestToken = ngram;
      }
    }
  }

  // Also check adjacent pairs in case STT split a compound word (e.g. "pine apple")
  for (int i = 0; i < tokens.length - 1; i++) {
    final joined = '${tokens[i]}${tokens[i + 1]}';
    final s = _similarityPercent(joined, cleanTarget);
    if (s > bestScore) {
      bestScore = s;
      bestToken = joined;
    }
  }

  return PronunciationResult(
    scorePercent: bestScore,
    passed: bestScore >= passThreshold,
    normalizedSpoken: cleanTranscript,
    bestMatchedToken: bestToken,
  );
}

String _normalize(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z\s]"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

int _similarityPercent(String a, String b) {
  if (a.isEmpty || b.isEmpty) return 0;
  if (a == b) return 100;
  final dist = _levenshtein(a, b);
  final maxLen = max(a.length, b.length);
  return (((maxLen - dist) / maxLen) * 100).round().clamp(0, 100);
}

int _levenshtein(String s, String t) {
  final m = s.length;
  final n = t.length;
  var prev = List<int>.generate(n + 1, (j) => j);
  var curr = List<int>.filled(n + 1, 0);

  for (int i = 1; i <= m; i++) {
    curr[0] = i;
    for (int j = 1; j <= n; j++) {
      final cost = s[i - 1] == t[j - 1] ? 0 : 1;
      curr[j] = min(
        min(curr[j - 1] + 1, prev[j] + 1),
        prev[j - 1] + cost,
      );
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[n];
}
