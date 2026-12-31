import 'package:english_connect/core/core.dart';
import 'package:english_connect/core/data/built_in_vocabulary.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';

final class TopicViewModel extends BaseViewModel {
  static const int maxTopicNameLength = 60;
  static const int maxTopicDescLength = 200;
  static const int maxWordLength = 30;
  static const int maxPronunciationLength = 60;
  static const int maxMeaningLength = 200;

  List<TopicModel> defaultTopics = [];
  List<TopicModel> localTopics = [];

  List<TopicModel> _cachedTopics = const [];
  Set<String> _localTopicIds = const {};

  bool isTranslating = false;
  String translatedText = "";

  List<TopicModel> get topics => _cachedTopics;

  bool isLocalTopic(String id) => _localTopicIds.contains(id);

  TopicModel? selectedTopic;
  bool isLoading = true;

  String topicName = '';
  String topicDescription = '';

  void _rebuildTopicCache() {
    final Map<String, TopicModel> topicMap = {};
    for (final topic in defaultTopics) {
      topicMap[topic.name.trim().toLowerCase()] = topic;
    }
    for (final topic in localTopics) {
      topicMap[topic.name.trim().toLowerCase()] = topic;
    }
    _cachedTopics = List<TopicModel>.unmodifiable(topicMap.values);
    _localTopicIds = localTopics.map((t) => t.id).toSet();
  }

  /// Returns all words belonging to either a built-in or user-created topic,
  /// optionally filtered by [difficulty].
  List<WordModel> getWordsForTopic(
    TopicModel topic, {
    WordDifficulty? difficulty,
  }) {
    List<WordModel> list;
    if (isLocalTopic(topic.id)) {
      list =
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
          const [];
    } else {
      final normalized = topic.name.trim().toLowerCase();
      list = BuiltInVocabulary.wordsByTopic[normalized] ?? const [];
    }
    if (difficulty == null) return list;
    return list.where((w) => w.difficulty == difficulty).toList();
  }

  void setTopicName(String value) {
    if (topicName == value) return;
    topicName = value;
    notifyListeners();
  }

  void setDescription(String value) {
    if (topicDescription == value) return;
    topicDescription = value;
    notifyListeners();
  }

  bool isValid() {
    final name = topicName.trim();
    final desc = topicDescription.trim();
    return name.isNotEmpty &&
        name.length <= maxTopicNameLength &&
        desc.isNotEmpty &&
        desc.length <= maxTopicDescLength;
  }

  Future<void> loadTopics() async {
    isLoading = true;
    notifyListeners();

    try {
      defaultTopics = BuiltInVocabulary.getDefaultTopics();
      localTopics = await LocalTopicStorage.loadTopics();
    } catch (e) {
      debugPrint('Lỗi khi load topics: $e');
    }

    _rebuildTopicCache();
    isLoading = false;
    notifyListeners();
  }

  Future<TopicModel> addTopic(String name, String description) async {
    final cleanName = name.trim();
    final cleanDesc = description.trim();
    if (cleanName.isEmpty ||
        cleanName.length > maxTopicNameLength ||
        cleanDesc.isEmpty ||
        cleanDesc.length > maxTopicDescLength) {
      throw ArgumentError('Invalid topic name or description');
    }

    final normalizedNew = cleanName.toLowerCase();
    final collidesBuiltIn = BuiltInVocabulary.wordsByTopic.containsKey(
      normalizedNew,
    );
    final updatedLocalTopics = await LocalTopicStorage.loadTopics();
    final collidesLocal = updatedLocalTopics.any(
      (t) => t.name.trim().toLowerCase() == normalizedNew,
    );
    if (collidesBuiltIn || collidesLocal) {
      throw ArgumentError('Topic name already exists: $cleanName');
    }

    final newTopic = TopicModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: cleanName,
      description: cleanDesc,
      imageUrl: null,
      listWord: [],
    );

    updatedLocalTopics.add(newTopic);
    localTopics = updatedLocalTopics;
    _rebuildTopicCache();

    await saveTopicsToFile();
    await PlayerStatsService.instance.recordCustomTopicCreated();
    notifyListeners();
    return newTopic;
  }

  Future<void> addWordToTopic({
    required String topicId,
    required String word,
    required String pronunciation,
    required String meaning,
    WordDifficulty difficulty = WordDifficulty.medium,
  }) async {
    final cleanWord = word.trim();
    final cleanPronunciation = pronunciation.trim();
    final cleanMeaning = meaning.trim();

    if (cleanWord.isEmpty ||
        cleanWord.length > maxWordLength ||
        cleanPronunciation.length > maxPronunciationLength ||
        cleanMeaning.isEmpty ||
        cleanMeaning.length > maxMeaningLength) {
      throw ArgumentError('Invalid word payload');
    }

    final index = localTopics.indexWhere((t) => t.id == topicId);
    if (index == -1) {
      debugPrint('Topic not found in localTopics, cannot add word.');
      throw Exception('Topic not found');
    }

    localTopics[index].listWord ??= [];
    localTopics[index].listWord!.add(
      UserWordModel(
        id: DateTime.now().millisecondsSinceEpoch,
        word: cleanWord,
        pronunciation: cleanPronunciation,
        meaning: cleanMeaning,
        difficulty: difficulty,
      ),
    );

    _rebuildTopicCache();
    await saveTopicsToFile();
    await PlayerStatsService.instance.recordCustomWordCreated();
    notifyListeners();
  }

  Future<void> deleteWordFromTopic({
    required String topicId,
    required int wordId,
  }) async {
    final index = localTopics.indexWhere((t) => t.id == topicId);
    if (index == -1) return;

    localTopics[index].listWord?.removeWhere((w) => w.id == wordId);
    _rebuildTopicCache();
    await saveTopicsToFile();
    notifyListeners();
  }

  Future<void> saveTopicsToFile() async {
    await LocalTopicStorage.saveTopics(localTopics);
  }

  Future<void> deleteTopic(String id) async {
    localTopics.removeWhere((topic) => topic.id == id);
    _rebuildTopicCache();
    await saveTopicsToFile();
    notifyListeners();
  }

  Future<String?> fetchTranslation(String text) {
    return WordLookupService.instance.fetchTranslation(text);
  }

  Future<String?> fetchPronunciation(String word) {
    return WordLookupService.instance.fetchPronunciation(word);
  }
}
