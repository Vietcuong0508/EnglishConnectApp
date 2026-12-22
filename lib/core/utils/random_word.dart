import 'dart:math';
import 'package:english_connect/core/data/built_in_vocabulary.dart';
import 'package:english_connect/models/model.dart';

class RandomWordService {
  /// Explicit allowlist of bundled topic names.
  /// Prevents path traversal when resolving topic names.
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
}
