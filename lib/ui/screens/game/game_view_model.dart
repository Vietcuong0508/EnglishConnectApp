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

  // Session gameplay state
  int sessionScore = 0;
  int sessionSolvedCount = 0;
  int sessionCurrentStreak = 0;
  int sessionBestStreak = 0;
  bool usedHintOnCurrentWord = false;
  int revealedHintCount = 0;
  final Set<int> _solvedLevels = {};

  WordModel? get currentWord =>
      words.isNotEmpty && currentLevel < words.length
          ? words[currentLevel]
          : null;

  /// Strips spaces and hyphens so multi-word vocabulary entries (e.g. "Land Rover")
  /// produce playable letter circles without blank tiles.
  String get targetPlayableWord =>
      currentWord?.word.replaceAll(RegExp(r'[\s\-]'), '') ?? '';

  bool get isLastLevel => words.isNotEmpty && currentLevel >= words.length - 1;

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
    sessionScore = 0;
    sessionSolvedCount = 0;
    sessionCurrentStreak = 0;
    sessionBestStreak = 0;
    usedHintOnCurrentWord = false;
    revealedHintCount = 0;
    _solvedLevels.clear();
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
    // 1. Check strict allowlist of built-in topics.
    final builtInWords = await _randomService.getBuiltInTopicWords(topicName);
    if (builtInWords != null) {
      return builtInWords;
    }

    // 2. Fallback to user-created local topics.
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

    final playable = targetPlayableWord;
    letters = playable.split('')..shuffle();
    // Avoid trivial identical order when possible for words > 2 chars.
    if (letters.length > 2 &&
        letters.join().toLowerCase() == playable.toLowerCase()) {
      letters = letters.reversed.toList();
    }

    selectedIndexes.clear();
    points.clear();
    keyMap.clear();
    usedHintOnCurrentWord = false;
    revealedHintCount = 0;

    for (int i = 0; i < letters.length; i++) {
      keyMap[i] = GlobalKey();
    }
  }

  void resetLevel() {
    if (currentWord == null) return;
    letters = targetPlayableWord.split('')..shuffle();
    selectedIndexes.clear();
    points.clear();
    revealedHintCount = 0;
    notifyListeners();
  }

  void shuffleLetters() {
    if (letters.length <= 1) return;
    letters.shuffle();
    selectedIndexes.clear();
    points.clear();
    notifyListeners();
  }

  void clearSelection() {
    selectedIndexes.clear();
    points.clear();
    notifyListeners();
  }

  /// Toggles letter selection in tap mode (tap last letter to undo, or tap new letter to append).
  void tapLetter(int index, Offset letterCenter) {
    if (index < 0 || index >= letters.length) return;
    if (selectedIndexes.isNotEmpty && selectedIndexes.last == index) {
      selectedIndexes.removeLast();
      if (points.isNotEmpty) points.removeLast();
    } else if (!selectedIndexes.contains(index)) {
      selectedIndexes.add(index);
      points.add(letterCenter);
    }
    if (GameSettingsService.instance.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    notifyListeners();
  }

  /// Reveals the next prefix letter of the answer and selects matching letters on the circle.
  /// Returns true if a new letter was revealed.
  bool revealNextLetter(Offset Function(int index) centerForIndex) {
    final target = targetPlayableWord;
    if (target.isEmpty || revealedHintCount >= target.length) return false;

    usedHintOnCurrentWord = true;
    revealedHintCount++;

    selectedIndexes.clear();
    points.clear();

    final used = <int>{};
    for (int pos = 0; pos < revealedHintCount; pos++) {
      final expectedChar = target[pos].toLowerCase();
      for (int i = 0; i < letters.length; i++) {
        if (!used.contains(i) && letters[i].toLowerCase() == expectedChar) {
          used.add(i);
          selectedIndexes.add(i);
          points.add(centerForIndex(i));
          break;
        }
      }
    }

    notifyListeners();
    return true;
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
    final target = targetPlayableWord;
    return target.isNotEmpty &&
        getSelectedWord().toLowerCase() == target.toLowerCase();
  }

  /// Records a solved word into PlayerStatsService & session score, and auto-speaks if enabled.
  Future<int> handleCorrectAnswer() async {
    int earnedXp = 0;
    if (currentWord != null && _solvedLevels.add(currentLevel)) {
      earnedXp = await PlayerStatsService.instance.recordCorrectWord(
        currentWord!.word,
        usedHint: usedHintOnCurrentWord,
      );
      sessionScore += earnedXp;
      sessionSolvedCount++;
      sessionCurrentStreak++;
      if (sessionCurrentStreak > sessionBestStreak) {
        sessionBestStreak = sessionCurrentStreak;
      }
      notifyListeners();
    }

    if (GameSettingsService.instance.autoPronounce) {
      speakWord();
    }
    return earnedXp;
  }

  Future<void> handleWrongAnswer() async {
    sessionCurrentStreak = 0;
    notifyListeners();
    await PlayerStatsService.instance.recordWrongAttempt();
  }

  Future<void> completeRound() async {
    await PlayerStatsService.instance.recordRoundCompleted();
    sessionScore += 30;
    notifyListeners();
  }

  Future<void> playSoundCorrect() async {
    final settings = GameSettingsService.instance;
    if (settings.soundEnabled) {
      try {
        await audioPlayer.stop();
        await audioPlayer.play(AssetSource('sounds/correct.mp3'));
      } catch (e) {
        debugPrint('Audio error: $e');
      }
    }
    if (settings.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> playSoundWrong() async {
    final settings = GameSettingsService.instance;
    if (settings.soundEnabled) {
      try {
        await audioPlayer.stop();
        await audioPlayer.play(AssetSource('sounds/wrong.mp3'));
      } catch (e) {
        debugPrint('Audio error: $e');
      }
    }
    if (settings.hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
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
      await tts.setSpeechRate(GameSettingsService.instance.speechRate);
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
