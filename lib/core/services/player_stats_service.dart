import 'package:english_connect/core/enums/word_difficulty.dart';
import 'package:english_connect/core/utils/wordle_logic.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AchievementItem {
  final String id;
  final String titleKey;
  final String descriptionKey;
  final String emoji;
  final bool unlocked;
  final double progress;

  const AchievementItem({
    required this.id,
    required this.titleKey,
    required this.descriptionKey,
    required this.emoji,
    required this.unlocked,
    required this.progress,
  });
}

/// Persisted player progression, XP, streaks, mode records, mastered vocabulary, and achievements.
class PlayerStatsService extends ChangeNotifier {
  static final PlayerStatsService instance = PlayerStatsService._internal();
  PlayerStatsService._internal();

  static const String _nameKey = 'player_name';
  static const String _avatarKey = 'player_avatar_index';
  static const String _xpKey = 'player_total_xp';
  static const String _solvedKey = 'player_words_solved';
  static const String _attemptsKey = 'player_total_attempts';
  static const String _correctKey = 'player_correct_attempts';
  static const String _streakKey = 'player_current_streak';
  static const String _bestStreakKey = 'player_best_streak';
  static const String _masteredKey = 'player_mastered_words';
  static const String _gamesCompletedKey = 'player_games_completed';
  static const String _customTopicsKey = 'player_custom_topics_created';
  static const String _customWordsKey = 'player_custom_words_created';
  static const String _bestBlitzScoreKey = 'player_best_blitz_score';
  static const String _dailyCompletedDateKey = 'player_daily_completed_date';
  static const String _dailyStreakKey = 'player_daily_streak';

  static const int maxPlayerNameLength = 24;
  static const int xpPerLevel = 100;

  static const List<String> availableAvatars = [
    '🦊',
    '🦉',
    '🐼',
    '🦁',
    '🐨',
    '🦄',
    '🐸',
    '🚀',
  ];

  String _playerName = 'Player';
  int _avatarIndex = 0;
  int _totalXp = 0;
  int _wordsSolved = 0;
  int _totalAttempts = 0;
  int _correctAttempts = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;
  int _gamesCompleted = 0;
  int _customTopicsCreated = 0;
  int _customWordsCreated = 0;
  int _bestBlitzScore = 0;
  String _dailyCompletedDate = '';
  int _dailyStreak = 0;
  Set<String> _masteredWords = {};

  String get playerName => _playerName;
  int get avatarIndex => _avatarIndex;
  String get avatarEmoji =>
      availableAvatars[_avatarIndex.clamp(0, availableAvatars.length - 1)];
  int get totalXp => _totalXp;
  int get wordsSolved => _wordsSolved;
  int get totalAttempts => _totalAttempts;
  int get correctAttempts => _correctAttempts;
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;
  int get gamesCompleted => _gamesCompleted;
  int get customTopicsCreated => _customTopicsCreated;
  int get customWordsCreated => _customWordsCreated;
  int get bestBlitzScore => _bestBlitzScore;
  int get dailyStreak => _dailyStreak;
  bool get isDailyCompletedToday =>
      _dailyCompletedDate == formatDateKey(DateTime.now());
  Set<String> get masteredWords => Set<String>.unmodifiable(_masteredWords);

  int get level => (_totalXp ~/ xpPerLevel) + 1;
  int get currentLevelXp => _totalXp % xpPerLevel;
  double get levelProgress => currentLevelXp / xpPerLevel;

  double get accuracy =>
      _totalAttempts == 0 ? 0.0 : (_correctAttempts / _totalAttempts) * 100.0;

  String get rankKey {
    if (level >= 15) return 'rank_legend';
    if (level >= 8) return 'rank_master';
    if (level >= 4) return 'rank_explorer';
    return 'rank_beginner';
  }

  bool isWordMastered(String word) =>
      _masteredWords.contains(word.trim().toLowerCase());

  int countMasteredIn(Iterable<String> words) {
    int count = 0;
    for (final w in words) {
      if (_masteredWords.contains(w.trim().toLowerCase())) {
        count++;
      }
    }
    return count;
  }

  List<AchievementItem> get achievements => [
    AchievementItem(
      id: 'first_word',
      titleKey: 'ach_first_word_title',
      descriptionKey: 'ach_first_word_desc',
      emoji: '🌟',
      unlocked: _wordsSolved >= 1,
      progress: (_wordsSolved / 1).clamp(0.0, 1.0),
    ),
    AchievementItem(
      id: 'streak_5',
      titleKey: 'ach_streak_5_title',
      descriptionKey: 'ach_streak_5_desc',
      emoji: '🔥',
      unlocked: _bestStreak >= 5,
      progress: (_bestStreak / 5).clamp(0.0, 1.0),
    ),
    AchievementItem(
      id: 'ten_words',
      titleKey: 'ach_ten_words_title',
      descriptionKey: 'ach_ten_words_desc',
      emoji: '📚',
      unlocked: _masteredWords.length >= 10,
      progress: (_masteredWords.length / 10).clamp(0.0, 1.0),
    ),
    AchievementItem(
      id: 'first_round',
      titleKey: 'ach_first_round_title',
      descriptionKey: 'ach_first_round_desc',
      emoji: '🏆',
      unlocked: _gamesCompleted >= 1,
      progress: (_gamesCompleted / 1).clamp(0.0, 1.0),
    ),
    AchievementItem(
      id: 'blitz_pro',
      titleKey: 'ach_blitz_pro_title',
      descriptionKey: 'ach_blitz_pro_desc',
      emoji: '⚡',
      unlocked: _bestBlitzScore >= 150,
      progress: (_bestBlitzScore / 150).clamp(0.0, 1.0),
    ),
    AchievementItem(
      id: 'daily_winner',
      titleKey: 'ach_daily_winner_title',
      descriptionKey: 'ach_daily_winner_desc',
      emoji: '🧩',
      unlocked: _dailyStreak >= 1,
      progress: (_dailyStreak / 1).clamp(0.0, 1.0),
    ),
    AchievementItem(
      id: 'topic_creator',
      titleKey: 'ach_creator_title',
      descriptionKey: 'ach_creator_desc',
      emoji: '✨',
      unlocked: _customTopicsCreated >= 1,
      progress: (_customTopicsCreated / 1).clamp(0.0, 1.0),
    ),
    AchievementItem(
      id: 'vocab_50',
      titleKey: 'ach_vocab_50_title',
      descriptionKey: 'ach_vocab_50_desc',
      emoji: '👑',
      unlocked: _masteredWords.length >= 50,
      progress: (_masteredWords.length / 50).clamp(0.0, 1.0),
    ),
  ];

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _playerName = prefs.getString(_nameKey) ?? 'Player';
      _avatarIndex = (prefs.getInt(_avatarKey) ?? 0).clamp(
        0,
        availableAvatars.length - 1,
      );
      _totalXp = prefs.getInt(_xpKey) ?? 0;
      _wordsSolved = prefs.getInt(_solvedKey) ?? 0;
      _totalAttempts = prefs.getInt(_attemptsKey) ?? 0;
      _correctAttempts = prefs.getInt(_correctKey) ?? 0;
      _currentStreak = prefs.getInt(_streakKey) ?? 0;
      _bestStreak = prefs.getInt(_bestStreakKey) ?? 0;
      _gamesCompleted = prefs.getInt(_gamesCompletedKey) ?? 0;
      _customTopicsCreated = prefs.getInt(_customTopicsKey) ?? 0;
      _customWordsCreated = prefs.getInt(_customWordsKey) ?? 0;
      _bestBlitzScore = prefs.getInt(_bestBlitzScoreKey) ?? 0;
      _dailyCompletedDate = prefs.getString(_dailyCompletedDateKey) ?? '';
      _dailyStreak = prefs.getInt(_dailyStreakKey) ?? 0;
      _masteredWords = (prefs.getStringList(_masteredKey) ?? const []).toSet();
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load player stats: $e');
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setString(_nameKey, _playerName),
        prefs.setInt(_avatarKey, _avatarIndex),
        prefs.setInt(_xpKey, _totalXp),
        prefs.setInt(_solvedKey, _wordsSolved),
        prefs.setInt(_attemptsKey, _totalAttempts),
        prefs.setInt(_correctKey, _correctAttempts),
        prefs.setInt(_streakKey, _currentStreak),
        prefs.setInt(_bestStreakKey, _bestStreak),
        prefs.setInt(_gamesCompletedKey, _gamesCompleted),
        prefs.setInt(_customTopicsKey, _customTopicsCreated),
        prefs.setInt(_customWordsKey, _customWordsCreated),
        prefs.setInt(_bestBlitzScoreKey, _bestBlitzScore),
        prefs.setString(_dailyCompletedDateKey, _dailyCompletedDate),
        prefs.setInt(_dailyStreakKey, _dailyStreak),
        prefs.setStringList(_masteredKey, _masteredWords.toList()),
      ]);
    } catch (e) {
      debugPrint('Failed to persist player stats: $e');
    }
  }

  Future<void> updateProfile({String? name, int? avatarIndex}) async {
    if (name != null) {
      final cleaned = name.trim();
      if (cleaned.isNotEmpty && cleaned.length <= maxPlayerNameLength) {
        _playerName = cleaned;
      }
    }
    if (avatarIndex != null &&
        avatarIndex >= 0 &&
        avatarIndex < availableAvatars.length) {
      _avatarIndex = avatarIndex;
    }
    notifyListeners();
    await _persist();
  }

  /// Records a correct answer and returns XP earned for this word (scaled by difficulty).
  Future<int> recordCorrectWord(
    String word, {
    bool usedHint = false,
    WordDifficulty difficulty = WordDifficulty.easy,
  }) async {
    _totalAttempts++;
    _correctAttempts++;
    _wordsSolved++;
    _currentStreak++;
    if (_currentStreak > _bestStreak) {
      _bestStreak = _currentStreak;
    }

    final normalized = word.trim().toLowerCase();
    final isNewMastery = normalized.isNotEmpty && _masteredWords.add(normalized);

    final int baseXp = usedHint ? 10 : 20;
    final int streakBonus = (_currentStreak.clamp(0, 10) - 1) * 2;
    final int newWordBonus = isNewMastery ? 5 : 0;
    final int rawXp =
        baseXp + (streakBonus > 0 ? streakBonus : 0) + newWordBonus;
    final int earnedXp = (rawXp * difficulty.xpMultiplier).round();
    _totalXp += earnedXp;

    notifyListeners();
    await _persist();
    return earnedXp;
  }

  Future<void> recordWrongAttempt() async {
    _totalAttempts++;
    _currentStreak = 0;
    notifyListeners();
    await _persist();
  }

  Future<void> recordRoundCompleted() async {
    _gamesCompleted++;
    _totalXp += 30;
    notifyListeners();
    await _persist();
  }

  Future<bool> recordBlitzFinished(int score) async {
    _gamesCompleted++;
    final isNewRecord = score > _bestBlitzScore;
    if (isNewRecord) {
      _bestBlitzScore = score;
    }
    _totalXp += (score ~/ 5).clamp(10, 80);
    notifyListeners();
    await _persist();
    return isNewRecord;
  }

  Future<int> recordDailyChallengeCompleted(String word) async {
    final today = formatDateKey(DateTime.now());
    final yesterday = formatDateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    int bonusXp = 35;

    if (_dailyCompletedDate != today) {
      if (_dailyCompletedDate == yesterday) {
        _dailyStreak++;
      } else {
        _dailyStreak = 1;
      }
      _dailyCompletedDate = today;
      _gamesCompleted++;
      _totalXp += bonusXp;
    } else {
      bonusXp = 15;
      _totalXp += bonusXp;
    }

    final normalized = word.trim().toLowerCase();
    if (normalized.isNotEmpty) {
      _masteredWords.add(normalized);
    }

    notifyListeners();
    await _persist();
    return bonusXp;
  }

  Future<void> recordCustomTopicCreated() async {
    _customTopicsCreated++;
    _totalXp += 15;
    notifyListeners();
    await _persist();
  }

  Future<void> recordCustomWordCreated() async {
    _customWordsCreated++;
    _totalXp += 5;
    notifyListeners();
    await _persist();
  }

  Future<void> resetStats() async {
    _totalXp = 0;
    _wordsSolved = 0;
    _totalAttempts = 0;
    _correctAttempts = 0;
    _currentStreak = 0;
    _bestStreak = 0;
    _gamesCompleted = 0;
    _customTopicsCreated = 0;
    _customWordsCreated = 0;
    _bestBlitzScore = 0;
    _dailyCompletedDate = '';
    _dailyStreak = 0;
    _masteredWords.clear();
    notifyListeners();
    await _persist();
  }
}
