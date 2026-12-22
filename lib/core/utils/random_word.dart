import 'dart:math';
import 'package:english_connect/core/data/built_in_vocabulary.dart';
import 'package:english_connect/core/services/local_topic_storage.dart';
import 'package:english_connect/models/model.dart';

class RandomWordService {
  /// Explicit allowlist of bundled topic names.
  static Set<String> get defaultTopicNames =>
      BuiltInVocabulary.wordsByTopic.keys.toSet();

  final Random _random = Random();

  /// Loads words for a built-in topic from compile-time bundled data.
  /// Returns null if [topicName] is not a known bundled topic.
  Future<List<WordModel>?> getBuiltInTopicWords(String topicName) async {
    final normalized = topicName.trim().toLowerCase();
    final words = BuiltInVocabulary.wordsByTopic[normalized];
    if (words == null) return null;
    return List<WordModel>.from(words);
  }

  /// Lấy danh sách từ hỗn hợp từ tất cả các chủ đề mặc định
  Future<List<WordModel>> getMixedWords() async {
    final result = <WordModel>[];
    for (final words in BuiltInVocabulary.wordsByTopic.values) {
      if (words.isNotEmpty) {
        result.add(words[_random.nextInt(words.length)]);
      }
    }

    result.shuffle(_random);
    return result;
  }

  /// Loads a rich deduplicated pool of words for Speed Blitz, Listening Quiz, and Wordle.
  /// Includes built-in words and optionally filters by [topicName] (including custom topics).
  Future<List<WordModel>> getWordPool({String? topicName}) async {
    final normalized = topicName?.trim().toLowerCase() ?? '';

    if (normalized.isNotEmpty) {
      final builtIn = await getBuiltInTopicWords(normalized);
      if (builtIn != null && builtIn.isNotEmpty) {
        return builtIn;
      }

      final localTopics = await LocalTopicStorage.loadTopics();
      for (final topic in localTopics) {
        if (topic.name.trim().toLowerCase() == normalized) {
          return topic.listWord
                  ?.map(
                    (w) => WordModel(
                      id: w.id,
                      word: w.word,
                      pronunciation: w.pronunciation,
                      meaning: w.meaning,
                      image: w.image,
                    ),
                  )
                  .toList() ??
              [];
        }
      }
      return [];
    }

    final seen = <String>{};
    final pool = <WordModel>[];
    for (final list in BuiltInVocabulary.wordsByTopic.values) {
      for (final w in list) {
        if (seen.add(w.word.trim().toLowerCase())) {
          pool.add(w);
        }
      }
    }

    final localTopics = await LocalTopicStorage.loadTopics();
    for (final topic in localTopics) {
      for (final w in topic.listWord ?? const <UserWordModel>[]) {
        if (seen.add(w.word.trim().toLowerCase())) {
          pool.add(
            WordModel(
              id: w.id,
              word: w.word,
              pronunciation: w.pronunciation,
              meaning: w.meaning,
              image: w.image,
            ),
          );
        }
      }
    }
    return pool;
  }
}
