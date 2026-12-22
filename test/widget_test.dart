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

  group('WordModel serialization', () {
    test('round-trips JSON accurately', () {
      final word = WordModel(
        id: 1,
        word: 'Apple',
        pronunciation: '/ˈæp.əl/',
        meaning: 'Táo',
      );
      final parsed = WordModel.fromJson(word.toJson());
      expect(parsed.id, 1);
      expect(parsed.word, 'Apple');
      expect(parsed.pronunciation, '/ˈæp.əl/');
      expect(parsed.meaning, 'Táo');
    });
  });
}
