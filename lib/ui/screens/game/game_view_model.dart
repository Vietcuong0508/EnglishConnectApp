import 'package:audioplayers/audioplayers.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

final class GameViewModel extends BaseViewModel {
  final FlutterTts tts = FlutterTts();
  final AudioPlayer audioPlayer = AudioPlayer();
  final RandomWordService _randomService = RandomWordService();

  bool _ttsConfigured = false;
  bool isLoading = true;
  List<WordModel> words = [];
  int currentLevel = 0;

  WordModel? get currentWord =>
      words.isNotEmpty && currentLevel < words.length
          ? words[currentLevel]
          : null;

  List<String> letters = [];
  final List<Offset> points = [];
  final List<int> selectedIndexes = [];
  final Map<int, GlobalKey> keyMap = {};

  /// Hàm khởi tạo chính cho màn chơi
  Future<void> initGame(String? topicName) async {
    isLoading = true;
    resetGameData();
    notifyListeners();

    await _loadWords(topicName);

    initializeLevel();
    isLoading = false;
    notifyListeners();
  }

  void resetGameData() {
    words.clear();
    currentLevel = 0;
    letters.clear();
    selectedIndexes.clear();
    points.clear();
    keyMap.clear();
  }

  Future<void> _loadWords(String? topicName) async {
    List<WordModel> loadedWords = [];

    try {
      if (topicName != null && topicName.trim().isNotEmpty) {
        loadedWords = await _loadFromTopic(topicName);
      } else {
        loadedWords = await _randomService.getMixedWords();
      }

      if (loadedWords.isEmpty) return;

      loadedWords.shuffle();
      words = loadedWords.take(15).toList();
    } catch (e) {
      debugPrint('Lỗi load game: $e');
    }
  }

  Future<List<WordModel>> _loadFromTopic(String topicName) async {
    // 1. Check strict allowlist of built-in asset topics (prevents path traversal).
    final builtInWords = await _randomService.getBuiltInTopicWords(topicName);
    if (builtInWords != null) {
      return builtInWords;
    }

    // 2. Fallback to user-created local topics (File on Mobile/Desktop, SharedPreferences on Web).
    try {
      final topics = await LocalTopicStorage.loadTopics();
      final normalizedTarget = topicName.trim().toLowerCase();
      for (final topic in topics) {
        if (topic.name.trim().toLowerCase() == normalizedTarget) {
          return topic.listWord
                  ?.map(
                    (w) => WordModel(
                      id: w.id,
                      word: w.word,
                      pronunciation: w.pronunciation,
                      meaning: w.meaning,
                    ),
                  )
                  .toList() ??
              [];
        }
      }
    } catch (e) {
      debugPrint('Topic not found: $e');
    }
    return [];
  }

  void initializeLevel() {
    if (currentWord == null) return;

    letters = currentWord!.word.split('')..shuffle();
    selectedIndexes.clear();
    points.clear();
    keyMap.clear();

    for (int i = 0; i < letters.length; i++) {
      keyMap[i] = GlobalKey();
    }
  }

  void resetLevel() {
    if (currentWord == null) return;
    letters = currentWord!.word.split('')..shuffle();
    selectedIndexes.clear();
    points.clear();
    notifyListeners();
  }

  void nextLevel() {
    if (currentLevel < words.length - 1) {
      currentLevel++;
      initializeLevel();
      notifyListeners();
    }
  }

  void previousLevel() {
    if (currentLevel > 0) {
      currentLevel--;
      initializeLevel();
      notifyListeners();
    }
  }

  String getSelectedWord() {
    return selectedIndexes
        .where((i) => i >= 0 && i < letters.length)
        .map((i) => letters[i])
        .join();
  }

  bool isCorrectAnswer() {
    return currentWord != null &&
        getSelectedWord().toLowerCase() == currentWord!.word.toLowerCase();
  }

  Future<void> playSoundCorrect() async {
    try {
      await audioPlayer.stop();
      await audioPlayer.play(AssetSource('sounds/correct.mp3'));
    } catch (e) {
      debugPrint('Audio error: $e');
    }
    HapticFeedback.lightImpact();
  }

  Future<void> playSoundWrong() async {
    try {
      await audioPlayer.stop();
      await audioPlayer.play(AssetSource('sounds/wrong.mp3'));
    } catch (e) {
      debugPrint('Audio error: $e');
    }
    HapticFeedback.heavyImpact();
  }

  Future<void> speakWord() async {
    final word = currentWord?.word;
    if (word == null || word.isEmpty) return;
    try {
      if (!_ttsConfigured) {
        await tts.setLanguage('en-US');
        await tts.setPitch(1.0);
        _ttsConfigured = true;
      }
      await tts.speak(word);
    } catch (e) {
      debugPrint('TTS error: $e');
    }
  }

  @override
  void dispose() {
    tts.stop();
    audioPlayer.dispose();
    super.dispose();
  }
}
