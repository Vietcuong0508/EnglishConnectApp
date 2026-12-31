import 'package:flutter/material.dart';

/// CEFR-aligned vocabulary difficulty levels.
enum WordDifficulty {
  easy, // A1 - A2 (Beginner)
  medium, // B1 - B2 (Intermediate)
  hard, // C1 / IELTS (Advanced)
}

extension WordDifficultyExt on WordDifficulty {
  String get key {
    switch (this) {
      case WordDifficulty.easy:
        return 'easy';
      case WordDifficulty.medium:
        return 'medium';
      case WordDifficulty.hard:
        return 'hard';
    }
  }

  String get cefrLabel {
    switch (this) {
      case WordDifficulty.easy:
        return 'A1-A2';
      case WordDifficulty.medium:
        return 'B1-B2';
      case WordDifficulty.hard:
        return 'C1';
    }
  }

  String get localizationKey {
    switch (this) {
      case WordDifficulty.easy:
        return 'difficulty_easy';
      case WordDifficulty.medium:
        return 'difficulty_medium';
      case WordDifficulty.hard:
        return 'difficulty_hard';
    }
  }

  Color get color {
    switch (this) {
      case WordDifficulty.easy:
        return const Color(0xFF2E7D32);
      case WordDifficulty.medium:
        return const Color(0xFFEF6C00);
      case WordDifficulty.hard:
        return const Color(0xFFC62828);
    }
  }

  double get xpMultiplier {
    switch (this) {
      case WordDifficulty.easy:
        return 1.0;
      case WordDifficulty.medium:
        return 1.25;
      case WordDifficulty.hard:
        return 1.5;
    }
  }

  static WordDifficulty fromKey(String? raw, {String? fallbackWord}) {
    switch (raw?.trim().toLowerCase()) {
      case 'easy':
      case 'a1':
      case 'a2':
        return WordDifficulty.easy;
      case 'medium':
      case 'b1':
      case 'b2':
        return WordDifficulty.medium;
      case 'hard':
      case 'c1':
      case 'c2':
        return WordDifficulty.hard;
      default:
        // Smart heuristic for legacy/custom words without explicit difficulty.
        final len = (fallbackWord ?? '').replaceAll(RegExp(r'[^a-zA-Z]'), '').length;
        if (len > 0 && len <= 4) return WordDifficulty.easy;
        if (len >= 8) return WordDifficulty.hard;
        return WordDifficulty.medium;
    }
  }
}
