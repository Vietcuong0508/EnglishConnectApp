import 'dart:math';
import 'package:english_connect/core/data/built_in_vocabulary.dart';
import 'package:english_connect/core/enums/word_difficulty.dart';
import 'package:english_connect/core/services/local_topic_storage.dart';
import 'package:english_connect/models/model.dart';

class RandomWordService {
  /// Explicit allowlist of bundled topic names.
  static Set<String> get defaultTopicNames =>
      BuiltInVocabulary.wordsByTopic.keys.toSet();

  final Random _random = Random();

  List<WordModel> _filterByDifficulty(
    List<WordModel> words,
    WordDifficulty? difficulty,
  ) {
    if (difficulty == null) return List<WordModel>.from(words);
    final filtered = words.where((w) => w.difficulty == difficulty).toList();
    return filtered;
  }

  /// Loads words for a built-in topic from compile-time bundled data, optionally filtered by difficulty.
  /// Returns null if [topicName] is not a known bundled topic.
  Future<List<WordModel>?> getBuiltInTopicWords(
    String topicName, {
    WordDifficulty? difficulty,
  }) async {
    final normalized = topicName.trim().toLowerCase();
    final words = BuiltInVocabulary.wordsByTopic[normalized];
    if (words == null) return null;
    return _filterByDifficulty(words, difficulty);
  }

  /// Lấy danh sách từ hỗn hợp từ tất cả các chủ đề mặc định (có lọc độ khó nếu chọn)
  Future<List<WordModel>> getMixedWords({WordDifficulty? difficulty}) async {
    final result = <WordModel>[];
    for (final words in BuiltInVocabulary.wordsByTopic.values) {
      final eligible = _filterByDifficulty(words, difficulty);
      if (eligible.isNotEmpty) {
        result.add(eligible[_random.nextInt(eligible.length)]);
      }
    }

    result.shuffle(_random);
    return result;
  }

  /// Loads a rich deduplicated pool of words for Speed Blitz, Listening Quiz, and Wordle.
  /// Includes built-in words and optionally filters by [topicName] and [difficulty].
  Future<List<WordModel>> getWordPool({
    String? topicName,
    WordDifficulty? difficulty,
  }) async {
    final normalized = topicName?.trim().toLowerCase() ?? '';

    if (normalized.isNotEmpty) {
      final builtIn = await getBuiltInTopicWords(
        normalized,
        difficulty: difficulty,
      );
      if (builtIn != null) {
        return builtIn;
      }

      final localTopics = await LocalTopicStorage.loadTopics();
      for (final topic in localTopics) {
        if (topic.name.trim().toLowerCase() == normalized) {
          final words =
              topic.listWord
                  ?.map(
                    (w) => WordModel(
                      id: w.id,
                      word: w.word,
                      pronunciation: w.pronunciation,
                      meaning: w.meaning,
                      image: w.image,
                      difficulty: w.difficulty,
                      example: w.example,
                    ),
                  )
                  .toList() ??
              [];
          return _filterByDifficulty(words, difficulty);
        }
      }
      return [];
    }

    final seen = <String>{};
    final pool = <WordModel>[];
    for (final list in BuiltInVocabulary.wordsByTopic.values) {
      for (final w in _filterByDifficulty(list, difficulty)) {
        if (seen.add(w.word.trim().toLowerCase())) {
          pool.add(w);
        }
      }
    }

    final localTopics = await LocalTopicStorage.loadTopics();
    for (final topic in localTopics) {
      for (final w in topic.listWord ?? const <UserWordModel>[]) {
        if (difficulty != null && w.difficulty != difficulty) continue;
        if (seen.add(w.word.trim().toLowerCase())) {
          pool.add(
            WordModel(
              id: w.id,
              word: w.word,
              pronunciation: w.pronunciation,
              meaning: w.meaning,
              image: w.image,
              difficulty: w.difficulty,
              example: w.example,
            ),
          );
        }
      }
    }
    return pool;
  }
}
