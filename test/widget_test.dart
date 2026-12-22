import 'dart:convert';

import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppRouter security & argument safety', () {
    test('handles /game route with null or invalid arguments without crashing', () {
      final routeWithNull = AppRouter.onGenerateRoute(
        const RouteSettings(name: RouteNames.gameView),
      );
      expect(routeWithNull, isA<CupertinoPageRoute<dynamic>>());

      final routeWithString = AppRouter.onGenerateRoute(
        const RouteSettings(name: RouteNames.gameView, arguments: 'invalid'),
      );
      expect(routeWithString, isA<CupertinoPageRoute<dynamic>>());

      final routeWithWrongValueType = AppRouter.onGenerateRoute(
        const RouteSettings(
          name: RouteNames.gameView,
          arguments: {'topicName': 12345},
        ),
      );
      expect(routeWithWrongValueType, isA<CupertinoPageRoute<dynamic>>());
    });
  });

  group('RandomWordService path traversal protection', () {
    test('rejects path traversal and unknown topic names', () async {
      final service = RandomWordService();
      expect(await service.getBuiltInTopicWords('../pubspec'), isNull);
      expect(await service.getBuiltInTopicWords('../../etc/passwd'), isNull);
      expect(await service.getBuiltInTopicWords('unknown_topic'), isNull);
      expect(await service.getBuiltInTopicWords('animals'), isNotEmpty);
    });
  });

  group('DatamuseService input bounds & response validation', () {
    test('filters multi-word phrases and handles malformed items safely', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'api.datamuse.com');
        return http.Response(
          jsonEncode([
            {'word': 'apple'},
            {'word': 'apple pie'},
            {'word': 123},
            'unexpected-string',
            {'word': 'apricot'},
          ]),
          200,
        );
      });

      final results = await DatamuseService.suggestByPrefix(
        'ap',
        max: 5,
        client: mockClient,
      );
      expect(results, ['apple', 'apricot']);
    });

    test('rejects empty or oversized prefixes without making network calls', () async {
      var called = false;
      final mockClient = MockClient((_) async {
        called = true;
        return http.Response('[]', 200);
      });

      expect(
        await DatamuseService.suggestByPrefix('   ', client: mockClient),
        isEmpty,
      );
      expect(
        await DatamuseService.suggestByPrefix('a' * 51, client: mockClient),
        isEmpty,
      );
      expect(called, isFalse);
    });
  });

  group('WordLookupService multi-meaning translation & caching', () {
    setUp(() {
      WordLookupService.instance.clearCache();
    });

    test('returns rich multi-meaning Vietnamese from Google dictionary and caches result', () async {
      var requestCount = 0;
      final mockClient = MockClient((request) async {
        requestCount++;
        expect(request.url.scheme, 'https');
        expect(request.url.host, 'translate.googleapis.com');
        return http.Response(
          jsonEncode([
            [
              ['anh trai', 'brother', null, null, 1],
            ],
            [
              [
                'noun',
                ['anh trai', 'em trai', 'anh em', 'người anh em'],
              ],
            ],
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final first = await WordLookupService.instance.fetchTranslation(
        'brother',
        client: mockClient,
      );
      final second = await WordLookupService.instance.fetchTranslation(
        'Brother',
        client: mockClient,
      );

      expect(first, 'anh trai, em trai, anh em, người anh em');
      expect(second, 'anh trai, em trai, anh em, người anh em');
      expect(requestCount, 1);
    });

    test('falls back to MyMemory matches and skips verbatim English echoes', () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'translate.googleapis.com') {
          return http.Response('error', 503);
        }
        expect(request.url.host, 'api.mymemory.translated.net');
        return http.Response(
          jsonEncode({
            'responseStatus': 200,
            'responseData': {'translatedText': 'brother'},
            'matches': [
              {'translation': 'brother'},
              {'translation': 'anh trai'},
              {'translation': 'em trai'},
              {'translation': 'anh trai'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final result = await WordLookupService.instance.fetchTranslation(
        'brother',
        client: mockClient,
      );
      expect(result, 'anh trai, em trai');
    });

    test('ignores MyMemory quota warning when primary fails', () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'translate.googleapis.com') {
          return http.Response('error', 503);
        }
        return http.Response(
          jsonEncode({
            'responseStatus': 200,
            'responseData': {
              'translatedText': 'MYMEMORY WARNING: YOU USED ALL AVAILABLE FREE TRANSLATIONS',
            },
          }),
          200,
        );
      });

      final result = await WordLookupService.instance.fetchTranslation(
        'banana',
        client: mockClient,
      );
      expect(result, isNull);
    });

    test('rejects insecure HTTP custom backend URLs', () async {
      var called = false;
      final mockClient = MockClient((_) async {
        called = true;
        return http.Response('{"result":"táo"}', 200);
      });

      final result = await WordLookupService.instance.fetchTranslation(
        'apple',
        client: mockClient,
        customTranslateUrl: 'http://insecure.example.com/translate',
      );
      expect(result, isNull);
      expect(called, isFalse);
    });
  });

  group('PlayerStatsService & GameSettingsService', () {
    test('tracks XP, streaks, mastered words, and unlocks achievements', () async {
      final stats = PlayerStatsService.instance;
      await stats.resetStats();

      final xp1 = await stats.recordCorrectWord('Apple');
      expect(xp1, greaterThan(0));
      expect(stats.wordsSolved, 1);
      expect(stats.currentStreak, 1);
      expect(stats.isWordMastered('apple'), isTrue);
      expect(
        stats.achievements.firstWhere((a) => a.id == 'first_word').unlocked,
        isTrue,
      );

      await stats.recordWrongAttempt();
      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 1);
      expect(stats.accuracy, closeTo(50.0, 0.1));

      await stats.updateProfile(name: 'Cuong', avatarIndex: 2);
      expect(stats.playerName, 'Cuong');
      expect(stats.avatarEmoji, PlayerStatsService.availableAvatars[2]);
    });

    test('persists gameplay settings and clamps speech rate', () async {
      final settings = GameSettingsService.instance;
      await settings.setSoundEnabled(false);
      await settings.setHapticsEnabled(false);
      await settings.setAutoPronounce(false);
      await settings.setSpeechRate(2.0);

      expect(settings.soundEnabled, isFalse);
      expect(settings.hapticsEnabled, isFalse);
      expect(settings.autoPronounce, isFalse);
      expect(settings.speechRate, 0.85);
    });
  });

  group('TopicViewModel validation & caching', () {
    test('enforces topic name and description length bounds', () {
      final vm = TopicViewModel();
      vm.setTopicName('Animals');
      vm.setDescription('Basic animal words');
      expect(vm.isValid(), isTrue);

      vm.setTopicName('a' * (TopicViewModel.maxTopicNameLength + 1));
      expect(vm.isValid(), isFalse);

      vm.setTopicName('Animals');
      vm.setDescription('d' * (TopicViewModel.maxTopicDescLength + 1));
      expect(vm.isValid(), isFalse);
      vm.dispose();
    });

    test('BaseViewModel safely ignores notifyListeners after dispose', () {
      final vm = TopicViewModel();
      vm.dispose();
      expect(() => vm.setTopicName('After dispose'), returnsNormally);
    });
  });

  group('Wordle evaluation & Daily Challenge logic', () {
    test('handles duplicate letters accurately per official Wordle rules', () {
      // Target: APPLE (two P's). Guess: PUPPY (three P's).
      // Index 0 'P' -> present (matches index 1), Index 2 'P' -> correct (index 2), Index 3 'P' -> absent!
      final eval = evaluateWordleGuess('puppy', 'apple');
      expect(eval, [
        LetterMatchState.present,
        LetterMatchState.absent,
        LetterMatchState.correct,
        LetterMatchState.absent,
        LetterMatchState.absent,
      ]);

      final exact = evaluateWordleGuess('Apple', 'apple');
      expect(exact, List.filled(5, LetterMatchState.correct));
    });

    test('selectDailyWord is deterministic for the same date and respects 4-7 char bounds', () {
      final pool = [
        WordModel(id: 1, word: 'Cat', pronunciation: '', meaning: 'Mèo'),
        WordModel(id: 2, word: 'Apple', pronunciation: '', meaning: 'Táo'),
        WordModel(id: 3, word: 'Tiger', pronunciation: '', meaning: 'Hổ'),
        WordModel(id: 4, word: 'Hippopotamus', pronunciation: '', meaning: 'Hà mã'),
      ];
      final date = DateTime(2026, 12, 22);
      final w1 = selectDailyWord(date, pool);
      final w2 = selectDailyWord(date, pool);
      expect(w1, isNotNull);
      expect(w1!.word, w2!.word);
      expect(normalizeAlphaWord(w1.word).length, inInclusiveRange(4, 7));
    });

    test('PlayerStatsService records Blitz high score and Daily completion', () async {
      final stats = PlayerStatsService.instance;
      await stats.resetStats();

      expect(await stats.recordBlitzFinished(160), isTrue);
      expect(stats.bestBlitzScore, 160);
      expect(
        stats.achievements.firstWhere((a) => a.id == 'blitz_pro').unlocked,
        isTrue,
      );
      expect(await stats.recordBlitzFinished(100), isFalse);
      expect(stats.bestBlitzScore, 160);

      final xp = await stats.recordDailyChallengeCompleted('Apple');
      expect(xp, 35);
      expect(stats.isDailyCompletedToday, isTrue);
      expect(stats.dailyStreak, 1);
      expect(
        stats.achievements.firstWhere((a) => a.id == 'daily_winner').unlocked,
        isTrue,
      );
    });

    test('AppRouter handles all new mode routes safely with null/invalid arguments', () {
      for (final routeName in [
        RouteNames.gameModesView,
        RouteNames.speedBlitzView,
        RouteNames.listeningView,
        RouteNames.wordleView,
      ]) {
        final route = AppRouter.onGenerateRoute(
          RouteSettings(name: routeName, arguments: 'unexpected'),
        );
        expect(route, isA<CupertinoPageRoute<dynamic>>());
      }
    });
  });

  group('CEFR Vocabulary dataset & difficulty scaling', () {
    test('bundles 10 topics with 300 unique words split evenly across Easy/Medium/Hard', () async {
      final service = RandomWordService();
      expect(RandomWordService.defaultTopicNames.length, 10);

      final allWords = await service.getWordPool();
      expect(allWords.length, 300);

      final easy = await service.getWordPool(difficulty: WordDifficulty.easy);
      final medium = await service.getWordPool(difficulty: WordDifficulty.medium);
      final hard = await service.getWordPool(difficulty: WordDifficulty.hard);

      expect(easy.length, 100);
      expect(medium.length, 100);
      expect(hard.length, 100);

      // Every word must have IPA, Vietnamese meaning, and an English example sentence.
      for (final w in allWords) {
        expect(w.word.trim().isNotEmpty, isTrue);
        expect(w.pronunciation.trim().isNotEmpty, isTrue);
        expect(w.meaning.trim().isNotEmpty, isTrue);
        expect((w.example ?? '').trim().isNotEmpty, isTrue);
      }
    });

    test('awards higher XP for harder words', () async {
      final stats = PlayerStatsService.instance;
      await stats.resetStats();
      final easyXp = await stats.recordCorrectWord(
        'Dog',
        difficulty: WordDifficulty.easy,
      );
      await stats.resetStats();
      final hardXp = await stats.recordCorrectWord(
        'Algorithm',
        difficulty: WordDifficulty.hard,
      );
      expect(hardXp, greaterThan(easyXp));
    });
  });

  group('WordModel serialization', () {
    test('round-trips JSON accurately including difficulty and example', () {
      final word = WordModel(
        id: 1,
        word: 'Apple',
        pronunciation: '/ˈæp.əl/',
        meaning: 'Táo',
        difficulty: WordDifficulty.easy,
        example: 'An apple a day keeps the doctor away.',
      );
      final parsed = WordModel.fromJson(word.toJson());
      expect(parsed.id, 1);
      expect(parsed.word, 'Apple');
      expect(parsed.pronunciation, '/ˈæp.əl/');
      expect(parsed.meaning, 'Táo');
      expect(parsed.difficulty, WordDifficulty.easy);
      expect(parsed.example, 'An apple a day keeps the doctor away.');
    });
  });
}
