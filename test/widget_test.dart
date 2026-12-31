import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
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
      expect(routeWithNull, isA<PageRoute<dynamic>>());

      final routeWithString = AppRouter.onGenerateRoute(
        const RouteSettings(name: RouteNames.gameView, arguments: 'invalid'),
      );
      expect(routeWithString, isA<PageRoute<dynamic>>());

      final routeWithWrongValueType = AppRouter.onGenerateRoute(
        const RouteSettings(
          name: RouteNames.gameView,
          arguments: {'topicName': 12345},
        ),
      );
      expect(routeWithWrongValueType, isA<PageRoute<dynamic>>());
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
        expect(route, isA<PageRoute<dynamic>>());
      }
    });
  });

  group('CEFR Vocabulary dataset & difficulty scaling', () {
    test('bundles 16 topics with 480 unique words split evenly across Easy/Medium/Hard & 100% explicit visuals', () async {
      final service = RandomWordService();
      expect(RandomWordService.defaultTopicNames.length, 16);

      final allWords = await service.getWordPool();
      expect(allWords.length, 480);

      final uniqueKeys = allWords.map((w) => w.word.trim().toLowerCase()).toSet();
      expect(uniqueKeys.length, 480);

      final easy = await service.getWordPool(difficulty: WordDifficulty.easy);
      final medium = await service.getWordPool(difficulty: WordDifficulty.medium);
      final hard = await service.getWordPool(difficulty: WordDifficulty.hard);

      expect(easy.length, 160);
      expect(medium.length, 160);
      expect(hard.length, 160);

      // Every word must have IPA, Vietnamese meaning, an English example sentence, and an explicit visual mapping.
      for (final w in allWords) {
        expect(w.word.trim().isNotEmpty, isTrue);
        expect(w.pronunciation.trim().isNotEmpty, isTrue);
        expect(w.meaning.trim().isNotEmpty, isTrue);
        expect((w.example ?? '').trim().isNotEmpty, isTrue);
        expect(
          WordVisualHelper.hasExactVisual(w.word),
          isTrue,
          reason: 'Missing explicit visual cue for ${w.word}',
        );
      }

      // Verify bespoke meaning-accurate AI flashcard illustrations are wired cleanly
      expect(WordVisualHelper.aiIllustratedWords.length, 11);
      expect(WordVisualHelper.hasAiIllustration('Durian'), isTrue);
      expect(WordVisualHelper.forWord('Durian').assetPath, 'assets/images/words/durian.jpg');
      expect(WordVisualHelper.hasAiIllustration('Volcano'), isTrue);
      expect(WordVisualHelper.forWord('Submarine').assetPath, 'assets/images/words/submarine.jpg');

      // Verify TikTok "What is this called?" natural spoken phrases score 100%
      final spoken = evaluateSpokenAnswer("It's called a durian", 'Durian');
      expect(spoken.passed, isTrue);
      expect(spoken.scorePercent, 100);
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

  group('MonetizationService, LeaderboardService, PK/Match & Visual Cues', () {
    test('manages Coins, Boosters, Ads feature flag, daily Rewarded Ad cap, and IAP entitlements', () async {
      final econ = MonetizationService.instance;
      await econ.resetForTest();

      expect(econ.coins, 120);
      expect(econ.hintTokens, 3);
      // Ads are hidden by default until real Ads SDK is configured
      expect(econ.adsEnabled, isFalse);
      expect(econ.shouldShowAds, isFalse);

      // Flipping adsEnabled on restores Ad banner visibility until removed/PRO
      econ.setAdsEnabled(true);
      expect(econ.shouldShowAds, isTrue);

      // Buy +3 hints with 60 coins
      expect(await econ.buyHintPackWithCoins(), isTrue);
      expect(econ.coins, 60);
      expect(econ.hintTokens, 6);

      // Not enough coins for streak freeze (costs 100)
      expect(await econ.buyStreakFreezeWithCoins(), isFalse);

      // Watch rewarded ads up to daily cap (5/day)
      for (int i = 0; i < MonetizationService.maxDailyRewardedAds; i++) {
        expect(await econ.claimRewardedAdCoins(), isTrue);
      }
      expect(econ.remainingRewardedAdsToday, 0);
      expect(await econ.claimRewardedAdCoins(), isFalse);
      expect(econ.coins, 60 + 5 * MonetizationService.rewardedAdCoins);

      // Purchase VIP PRO -> removes ads, grants unlimited hints & 1.5x XP
      econ.setStoreBillingEnabled(true);
      expect(await econ.purchaseProduct(StoreProductIds.proMonthly), isTrue);
      expect(econ.isPro, isTrue);
      expect(econ.adsRemoved, isTrue);
      expect(econ.shouldShowAds, isFalse);
      expect(econ.proXpBonusMultiplier, 1.5);
    });

    test('ranks current user accurately across all 4 Leaderboard categories', () async {
      final stats = PlayerStatsService.instance;
      await stats.resetStats();
      await MonetizationService.instance.resetForTest();

      await stats.recordPkMatchResult(1, rewardCoins: 80);
      await stats.recordMatchPairsFinished(240);

      expect(stats.pkWins, 1);
      expect(stats.pkTrophies, 128);
      expect(stats.bestMatchScore, 240);
      expect(
        stats.achievements.firstWhere((a) => a.id == 'pk_champion').unlocked,
        isTrue,
      );
      expect(
        stats.achievements.firstWhere((a) => a.id == 'match_master').unlocked,
        isTrue,
      );

      for (final cat in LeaderboardCategory.values) {
        final list = await LeaderboardService.instance.getRankings(cat);
        expect(list.length, greaterThanOrEqualTo(9));
        expect(list.where((e) => e.isCurrentUser).length, 1);
        for (int i = 1; i < list.length; i++) {
          expect(list[i - 1].score, greaterThanOrEqualTo(list[i].score));
        }
      }
    });

    test('maps built-in words and colors to expressive visual cues', () async {
      final allWords = await RandomWordService().getWordPool();
      for (final w in allWords) {
        final visual = WordVisualHelper.forWord(w.word, meaning: w.meaning);
        expect(visual.symbol.trim().isNotEmpty, isTrue);
      }
      expect(WordVisualHelper.forWord('Emerald').isColorSwatch, isTrue);
      expect(WordVisualHelper.forWord('Apple').symbol, '🍎');
      expect(
        WordVisualHelper.forWord('CustomUnknownWord', meaning: 'Quả lạ').symbol,
        isNotEmpty,
      );
    });

    test('AppRouter handles PK, Match Pairs, Leaderboard, and Shop routes safely', () {
      for (final routeName in [
        RouteNames.matchPairsView,
        RouteNames.pkArenaView,
        RouteNames.leaderboardView,
        RouteNames.shopView,
      ]) {
        final route = AppRouter.onGenerateRoute(
          RouteSettings(name: routeName, arguments: 'unexpected'),
        );
        expect(route, isA<PageRoute<dynamic>>());
      }
    });
  });

  group('Pronunciation, Word Search, Boss Rush & New Routes', () {
    test('evaluateSpokenAnswer scores natural What Is This sentences accurately', () {
      final exact = evaluateSpokenAnswer('Apple', 'apple');
      expect(exact.scorePercent, 100);
      expect(exact.passed, isTrue);

      final sentence = evaluateSpokenAnswer('It is an apple!', 'Apple');
      expect(sentence.scorePercent, 100);
      expect(sentence.passed, isTrue);

      final compound = evaluateSpokenAnswer('pine apple', 'Pineapple');
      expect(compound.scorePercent, 100);
      expect(compound.passed, isTrue);

      final wrong = evaluateSpokenAnswer('banana', 'elephant');
      expect(wrong.passed, isFalse);
    });

    test('WordSearchGenerator produces solvable 8x8 puzzles with accurate straight-line paths', () async {
      final pool = await RandomWordService().getWordPool();
      final puzzle = WordSearchGenerator.generate(pool, size: 8, maxWords: 5);

      expect(puzzle.size, 8);
      expect(puzzle.grid.length, 8);
      expect(puzzle.placedWords.length, 5);

      for (final placed in puzzle.placedWords) {
        final spelled = placed.cells
            .map((c) => puzzle.grid[c.row][c.col])
            .join();
        expect(spelled, placed.normalized);
        final line = WordSearchGenerator.straightLineCells(
          placed.cells.first,
          placed.cells.last,
        );
        expect(line, placed.cells);
      }

      // Non-straight diagonal should return empty list
      expect(
        WordSearchGenerator.straightLineCells(
          const GridCell(0, 0),
          const GridCell(2, 1),
        ),
        isEmpty,
      );
    });

    test('records Speaking & Boss Rush progression and Shield consumption', () async {
      final stats = PlayerStatsService.instance;
      final econ = MonetizationService.instance;
      await stats.resetStats();
      await econ.resetForTest();

      for (final w in ['Apple', 'Dog', 'Cat', 'Red', 'Car']) {
        await stats.recordPronunciationCorrect(w);
      }
      expect(stats.wordsSpokenCount, 5);
      expect(
        stats.achievements.firstWhere((a) => a.id == 'speak_pro').unlocked,
        isTrue,
      );

      expect(econ.streakFreezes, 1);
      expect(await econ.consumeStreakFreeze(), isTrue);
      expect(econ.streakFreezes, 0);
      expect(await econ.consumeStreakFreeze(), isFalse);

      final reward = await stats.recordBossRushFinished(
        stagesCleared: 10,
        defeatedFinalBoss: true,
      );
      expect(reward.coins, 120);
      expect(stats.bossClears, 1);
      expect(stats.bestBossStage, 10);
      expect(
        stats.achievements.firstWhere((a) => a.id == 'boss_slayer').unlocked,
        isTrue,
      );
    });

    test('AppRouter handles Speak, WordSearch, SentenceBuilder, and BossRush routes safely', () {
      for (final routeName in [
        RouteNames.speakPictureView,
        RouteNames.wordSearchView,
        RouteNames.sentenceBuilderView,
        RouteNames.bossRushView,
      ]) {
        final route = AppRouter.onGenerateRoute(
          RouteSettings(name: routeName, arguments: 'unexpected'),
        );
        expect(route, isA<PageRoute<dynamic>>());
      }
    });
  });

  group('Seasonal & Holiday Effects', () {
    test('HolidayEffectMode resolves calendar dates accurately & persists selection', () async {
      expect(
        HolidayEffectMode.auto.resolveEffective(DateTime(2026, 12, 23)),
        HolidayEffectMode.christmas,
      );
      expect(
        HolidayEffectMode.auto.resolveEffective(DateTime(2026, 12, 31)),
        HolidayEffectMode.newYear,
      );
      expect(
        HolidayEffectMode.auto.resolveEffective(DateTime(2027, 1, 25)),
        HolidayEffectMode.lunarNewYear,
      );
      expect(
        HolidayEffectMode.auto.resolveEffective(DateTime(2027, 2, 14)),
        HolidayEffectMode.valentine,
      );
      expect(
        HolidayEffectMode.auto.resolveEffective(DateTime(2026, 9, 25)),
        HolidayEffectMode.midAutumn,
      );
      expect(
        HolidayEffectMode.auto.resolveEffective(DateTime(2026, 10, 31)),
        HolidayEffectMode.halloween,
      );
      expect(
        HolidayEffectMode.auto.resolveEffective(DateTime(2026, 6, 15)),
        HolidayEffectMode.off,
      );
      expect(
        HolidayEffectMode.lunarNewYear.resolveEffective(DateTime(2026, 6, 15)),
        HolidayEffectMode.lunarNewYear,
      );

      await GameSettingsService.instance.setHolidayEffectMode(
        HolidayEffectMode.lunarNewYear,
      );
      expect(
        GameSettingsService.instance.holidayEffectMode,
        HolidayEffectMode.lunarNewYear,
      );
    });

    testWidgets('HolidayEffectOverlay renders all seasonal modes without error', (tester) async {
      for (final mode in HolidayEffectMode.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 640,
                child: HolidayEffectOverlay(
                  mode: mode,
                  referenceDate: DateTime(2026, 12, 23),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull);
      }
    });

    test('ThemeManager & BackgroundMusicService provide 11 themes and 13 holiday AI tracks', () async {
      expect(ThemeManager.classicThemes.length, 5);
      expect(ThemeManager.holidayThemes.length, 6);
      expect(ThemeManager.allThemes.length, 11);
      expect(BackgroundMusicService.tracks.length, 13);

      // Every active holiday resolves to a dedicated Theme + Holiday AI soundtrack
      for (final holiday in const [
        HolidayEffectMode.christmas,
        HolidayEffectMode.lunarNewYear,
        HolidayEffectMode.newYear,
        HolidayEffectMode.valentine,
        HolidayEffectMode.midAutumn,
        HolidayEffectMode.halloween,
      ]) {
        final theme = ThemeManager.themeForHoliday(holiday);
        expect(theme, isNotNull);
        expect(theme!.isHoliday, isTrue);
        expect(theme.linkedHoliday, holiday);

        final trackId = BackgroundMusicService.recommendedTrackIdForHoliday(holiday);
        expect(trackId, isNotNull);
        final track = BackgroundMusicService.trackById(trackId!);
        expect(track.id, trackId);
        expect(track.isAiComposed, isTrue);
      }

      // Persists and reloads holiday theme via SharedPreferences using stable IDs
      final tm = ThemeManager();
      await tm.setTheme(LunarNewYearTheme());
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('selected_theme'), 'lunar_new_year');
      final reloaded = ThemeManager();
      await reloaded.loadThemeFromPrefs();
      expect(reloaded.currentTheme, isA<LunarNewYearTheme>());

      // Legacy class-name migration still loads cleanly
      await prefs.setString('selected_theme', 'ChristmasTheme');
      final legacyReloaded = ThemeManager();
      await legacyReloaded.loadThemeFromPrefs();
      expect(legacyReloaded.currentTheme, isA<ChristmasTheme>());
    });
  });

  group('v1.2.4 Security, Persistence & Logic Regression Tests', () {
    test('WordLookupService.fetchPronunciation encodes multi-word path segments once without double-%2520', () async {
      WordLookupService.instance.clearCache();
      Uri? capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode([
            {
              'phonetic': '/ˈaɪs ˌkriːm/',
              'phonetics': [
                {'text': '/ˈaɪs ˌkriːm/'},
              ],
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final ipa = await WordLookupService.instance.fetchPronunciation(
        'ice cream',
        client: mockClient,
      );
      expect(ipa, '/ˈaɪs ˌkriːm/');
      expect(capturedUri?.path, '/api/v2/entries/en/ice%20cream');
      expect(capturedUri.toString().contains('%2520'), isFalse);
    });

    test('selectDailyWord uses JS-safe integer arithmetic (matches identical index across VM & Web)', () {
      final pool = List.generate(
        396,
        (i) => WordModel(id: i, word: 'Word${i.toString().padLeft(2, '0')}a', pronunciation: '', meaning: 'M$i'),
      );
      final date = DateTime(2026, 12, 25);
      final expectedHash = (20261225 * 48271) % 2147483647;
      expect(20261225 * 48271, lessThan(9007199254740991)); // < JS MAX_SAFE_INTEGER
      final picked = selectDailyWord(date, pool);
      expect(picked, isNotNull);
      expect(picked!.id, expectedHash % pool.length);
    });

    test('WordSearchGenerator includes 3-7 letter words instead of starving short/medium vocabulary', () async {
      final pool = await RandomWordService().getWordPool();
      var shortOrMediumCount = 0;
      for (int seed = 0; seed < 10; seed++) {
        final puzzle = WordSearchGenerator.generate(
          pool,
          size: 8,
          maxWords: 5,
          random: Random(seed),
        );
        expect(puzzle.placedWords.length, 5);
        for (final pw in puzzle.placedWords) {
          if (pw.normalized.length <= 7) shortOrMediumCount++;
        }
      }
      expect(shortOrMediumCount, greaterThan(15));
    });

    test('evaluateSpokenAnswer matches multi-word custom targets inside full sentences', () {
      final result = evaluateSpokenAnswer('It is called ice cream!', 'ice cream');
      expect(result.passed, isTrue);
      expect(result.scorePercent, 100);
    });

    test('WordVisualHelper.forWord handles very long strings (>250 chars) without hash overflow', () {
      final visual = WordVisualHelper.forWord('x' * 300);
      expect(visual.symbol.isNotEmpty, isTrue);
    });

    test('TopicModel.fromJson skips corrupt word entries and rejects malformed topics safely', () {
      final topic = TopicModel.fromJson({
        'id': 42,
        'name': 'Custom Set',
        'description': 'Valid description',
        'listWord': [
          {'id': 1, 'word': 'Coffee', 'pronunciation': '/ˈkɒf.i/', 'meaning': 'Cà phê'},
          {'id': 2, 'word': null, 'meaning': 'Broken entry'},
          'corrupt-string-entry',
        ],
      });
      expect(topic.id, '42');
      expect(topic.listWord?.length, 1);
      expect(topic.listWord!.first.word, 'Coffee');
      expect(() => TopicModel.fromJson({'id': '1', 'name': ''}), throwsFormatException);
    });

    test('TopicViewModel.addTopic rejects built-in topic name collisions', () async {
      final vm = TopicViewModel();
      await expectLater(
        () => vm.addTopic('Animals', 'Trying to shadow built-in'),
        throwsArgumentError,
      );
      vm.dispose();
    });

    test('MonetizationService clamps negative prefs, rejects unknown SKUs, and blocks duplicate PRO bonus', () async {
      SharedPreferences.setMockInitialValues({
        'econ_coins': -500,
        'econ_hint_tokens': -10,
        'ad_rewarded_count': -99,
      });
      final econ = MonetizationService.instance;
      await econ.load();
      expect(econ.coins, 0);
      expect(econ.hintTokens, 0);
      expect(econ.remainingRewardedAdsToday, MonetizationService.maxDailyRewardedAds);

      await econ.resetForTest(storeBillingEnabled: true);
      expect(await econ.purchaseProduct('unknown_sku'), isFalse);
      expect(await econ.purchaseProduct(StoreProductIds.proMonthly), isTrue);
      final coinsAfterFirstPro = econ.coins;
      // Second PRO purchase must NOT re-grant +300 coins
      expect(await econ.purchaseProduct(StoreProductIds.proLifetime), isFalse);
      expect(econ.coins, coinsAfterFirstPro);
    });

    test('PlayerStatsService returns PRO-multiplied XP from recordPkMatchResult and clamps negative prefs', () async {
      SharedPreferences.setMockInitialValues({
        'stats_total_xp': -250,
        'stats_player_name': '   ',
      });
      final stats = PlayerStatsService.instance;
      await stats.load();
      expect(stats.totalXp, 0);
      expect(stats.level, 1);
      expect(stats.playerName, 'Player');

      await stats.resetStats();
      final econ = MonetizationService.instance;
      await econ.resetForTest(storeBillingEnabled: true);
      await econ.purchaseProduct(StoreProductIds.proMonthly);

      final result = await stats.recordPkMatchResult(1, rewardCoins: 50);
      expect(result.xpReward, (45 * 1.5).round());
      expect(stats.totalXp, result.xpReward);
    });

    test('ThemeHelper AppBar foreground stays high-contrast when Liquid Glass is OFF across all 11 themes', () {
      for (final t in ThemeManager.allThemes) {
        final themeData = createThemeFrom(t, liquidGlass: false);
        expect(themeData.appBarTheme.foregroundColor, t.textColor);
      }
    });

    test('WordSearchGenerator.snappedLineCells snaps off-axis diagonal, horizontal, vertical & out-of-bounds drags', () {
      // Off-axis diagonal drag (dx=4.0, dy=3.3 -> ~39.5° snaps to 45° diagonal)
      final diag = WordSearchGenerator.snappedLineCells(
        start: const GridCell(0, 0),
        dxCells: 4.0,
        dyCells: 3.3,
        gridSize: 8,
      );
      expect(diag, const [
        GridCell(0, 0),
        GridCell(1, 1),
        GridCell(2, 2),
        GridCell(3, 3),
        GridCell(4, 4),
      ]);

      // Drifted horizontal drag (dx=4.0, dy=0.6 -> ~8.5° snaps to 0° horizontal)
      final horiz = WordSearchGenerator.snappedLineCells(
        start: const GridCell(2, 1),
        dxCells: 4.0,
        dyCells: 0.6,
        gridSize: 8,
      );
      expect(horiz, const [
        GridCell(2, 1),
        GridCell(2, 2),
        GridCell(2, 3),
        GridCell(2, 4),
        GridCell(2, 5),
      ]);

      // Drifted vertical drag (dx=-0.4, dy=3.1 -> snaps to 90° vertical)
      final vert = WordSearchGenerator.snappedLineCells(
        start: const GridCell(0, 3),
        dxCells: -0.4,
        dyCells: 3.1,
        gridSize: 8,
      );
      expect(vert, const [
        GridCell(0, 3),
        GridCell(1, 3),
        GridCell(2, 3),
        GridCell(3, 3),
      ]);

      // Dragging past right edge clamps cleanly at col 7
      final clamped = WordSearchGenerator.snappedLineCells(
        start: const GridCell(0, 5),
        dxCells: 6.0,
        dyCells: 0.0,
        gridSize: 8,
      );
      expect(clamped, const [
        GridCell(0, 5),
        GridCell(0, 6),
        GridCell(0, 7),
      ]);

      // Tiny jitter stays on starting cell
      final jitter = WordSearchGenerator.snappedLineCells(
        start: const GridCell(3, 3),
        dxCells: 0.15,
        dyCells: -0.1,
        gridSize: 8,
      );
      expect(jitter, const [GridCell(3, 3)]);
    });

    test('WordSearchGenerator supports 8-direction reversed placements, 10x10 boards & decoy fillers', () async {
      expect(WordSearchLevel.easy.gridSize, 8);
      expect(WordSearchLevel.medium.gridSize, 9);
      expect(WordSearchLevel.hard.gridSize, 10);
      expect(WordSearchLevel.hard.maxHints, 1);
      expect(WordSearchLevel.hard.hideLetterCount, isTrue);
      expect(WordSearchLevel.medium.allowReverse, isTrue);

      final pool = await RandomWordService().getWordPool();
      var sawReversed = false;
      var decoyTargetLetterCount = 0;

      for (int seed = 1; seed <= 8; seed++) {
        final puzzle = WordSearchGenerator.generate(
          pool,
          size: WordSearchLevel.hard.gridSize,
          maxWords: WordSearchLevel.hard.wordCount,
          allowReverse: true,
          preferHardDirections: true,
          decoyRatio: WordSearchLevel.hard.decoyRatio,
          random: Random(seed),
        );
        expect(puzzle.size, 10);
        expect(puzzle.grid.length, 10);
        expect(puzzle.placedWords.length, 7);

        final occupied = <GridCell>{};
        final firstLetters = <String>{};
        for (final pw in puzzle.placedWords) {
          firstLetters.add(pw.normalized[0]);
          occupied.addAll(pw.cells);
          final spelled = pw.cells.map((c) => puzzle.grid[c.row][c.col]).join();
          expect(spelled, pw.normalized);
          final dr = pw.cells.last.row - pw.cells.first.row;
          final dc = pw.cells.last.col - pw.cells.first.col;
          if (dr < 0 || dc < 0) sawReversed = true;
        }

        for (int r = 0; r < puzzle.size; r++) {
          for (int c = 0; c < puzzle.size; c++) {
            if (!occupied.contains(GridCell(r, c)) &&
                firstLetters.contains(puzzle.grid[r][c])) {
              decoyTargetLetterCount++;
            }
          }
        }
      }

      expect(sawReversed, isTrue, reason: 'Hard/Medium boards must include reversed word directions');
      expect(decoyTargetLetterCount, greaterThan(40), reason: 'Decoy fillers should scatter target starting letters across empty cells');
    });
  });

  group('Phase 1 Store Readiness Tests', () {
    test('MonetizationService disables real-money demo IAP by default until store billing is enabled', () async {
      final econ = MonetizationService.instance;
      await econ.resetForTest();
      expect(MonetizationService.defaultStoreBillingEnabled, isFalse);
      expect(econ.storeBillingEnabled, isFalse);

      // Attempting real-money IAP while store billing is OFF must safely return false
      final coinsBefore = econ.coins;
      expect(await econ.purchaseProduct(StoreProductIds.proMonthly), isFalse);
      expect(await econ.purchaseProduct(StoreProductIds.coinsPack500), isFalse);
      expect(econ.isPro, isFalse);
      expect(econ.coins, coinsBefore);

      // Earned-coin exchange still works normally
      expect(await econ.buyHintPackWithCoins(), isTrue);

      // Once store billing is explicitly enabled (with real adapter), IAP works
      econ.setStoreBillingEnabled(true);
      expect(await econ.purchaseProduct(StoreProductIds.proMonthly), isTrue);
      expect(econ.isPro, isTrue);
    });

    test('ErrorReportingService caps ring buffer at 50 and isolates failing adapters', () {
      final reporter = ErrorReportingService.instance;
      reporter.resetForTest();

      final forwarded = <String>[];
      reporter.adapter = _TestErrorAdapter((err, _) {
        forwarded.add(err.toString());
        if (forwarded.length == 2) {
          throw StateError('Simulated crash reporter outage');
        }
      });

      for (int i = 0; i < 65; i++) {
        reporter.recordError(
          Exception('err-$i'),
          StackTrace.current,
          context: 'unit_test',
        );
      }

      expect(reporter.recentErrors.length, ErrorReportingService.maxBufferedErrors);
      expect(reporter.recentErrors.last.message, contains('err-64'));
      expect(forwarded.length, 65);
      reporter.resetForTest();
    });

    test('Store submission artifacts satisfy Apple App Store & Google Play compliance invariants', () {
      // 1. iOS Xcode project: valid bundle ID, PrivacyInfo registered, iOS 14.0 target
      final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      expect(pbxproj.contains('com.example.'), isFalse);
      expect(pbxproj.contains('PRODUCT_BUNDLE_IDENTIFIER = com.tvc.englishConnect;'), isTrue);
      expect(pbxproj.contains('PrivacyInfo.xcprivacy in Resources'), isTrue);
      expect(pbxproj.contains('IPHONEOS_DEPLOYMENT_TARGET = 14.0;'), isTrue);
      expect(pbxproj.contains('IPHONEOS_DEPLOYMENT_TARGET = 12.0;'), isFalse);

      // 2. iOS Info.plist & PrivacyInfo.xcprivacy
      final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(infoPlist.contains('NSMicrophoneUsageDescription'), isTrue);
      expect(infoPlist.contains('NSSpeechRecognitionUsageDescription'), isTrue);
      expect(infoPlist.contains('ITSAppUsesNonExemptEncryption'), isTrue);
      expect(File('ios/Runner/PrivacyInfo.xcprivacy').existsSync(), isTrue);

      // 3. Android ProGuard keeps speech_to_text & Adaptive Icon exists
      final proguard = File('android/app/proguard-rules.pro').readAsStringSync();
      expect(proguard.contains('com.csdcorp.speech_to_text'), isTrue);
      expect(
        File('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml').existsSync(),
        isTrue,
      );

      // 4. Locales: 100% EN/VI key parity & zero third-party TikTok trademarks
      final enRaw = File('assets/locales/en.json').readAsStringSync();
      final viRaw = File('assets/locales/vi.json').readAsStringSync();
      expect(enRaw.toLowerCase().contains('tiktok'), isFalse);
      expect(viRaw.toLowerCase().contains('tiktok'), isFalse);
      final enKeys = (jsonDecode(enRaw) as Map<String, dynamic>).keys.toSet();
      final viKeys = (jsonDecode(viRaw) as Map<String, dynamic>).keys.toSet();
      expect(enKeys, viKeys);
    });
  });

  group('Word Search Crossing Overlaps & Keyword Chain Mode Tests', () {
    test(
      'WordSearchGenerator balances horizontal/vertical/diagonal axes and creates cross-axis letter overlaps',
      () async {
        final pool = await RandomWordService().getWordPool();

        int totalIntersections = 0;
        int boardsWithDiagonal = 0;
        int boardsWithThreeAxes = 0;

        for (int seed = 1; seed <= 20; seed++) {
          final level =
              seed.isOdd ? WordSearchLevel.medium : WordSearchLevel.hard;
          final puzzle = WordSearchGenerator.generate(
            pool,
            size: level.gridSize,
            maxWords: level.wordCount,
            allowReverse: level.allowReverse,
            preferHardDirections: level.preferHardDirections,
            decoyRatio: level.decoyRatio,
            random: Random(seed * 73),
          );

          expect(puzzle.placedWords.length, level.wordCount);
          for (final pw in puzzle.placedWords) {
            final spelled =
                pw.cells.map((c) => puzzle.grid[c.row][c.col]).join();
            expect(spelled, pw.normalized);
          }

          final axes = puzzle.orientationAxes;
          if (axes.contains(WordSearchAxis.diagonalDown) ||
              axes.contains(WordSearchAxis.diagonalUp)) {
            boardsWithDiagonal++;
          }
          if (axes.length >= 3) {
            boardsWithThreeAxes++;
          }
          totalIntersections += puzzle.intersectionCount;
        }

        expect(
          boardsWithDiagonal,
          20,
          reason: 'Every 9x9/10x10 board must contain diagonal words',
        );
        expect(
          boardsWithThreeAxes,
          greaterThanOrEqualTo(18),
          reason:
              'Boards must mix horizontal, vertical, and diagonal axes (never mostly horizontal)',
        );
        expect(
          totalIntersections,
          greaterThanOrEqualTo(35),
          reason:
              'Words should actively intersect and share letters across axes',
        );
      },
    );

    test(
      'KeywordChainGenerator produces valid compact staggered chains across all 3 tiers & resolves route',
      () async {
        final pool = await RandomWordService().getWordPool();

        for (final level in KeywordChainLevel.values) {
          for (int seed = 1; seed <= 6; seed++) {
            final puzzle = KeywordChainGenerator.generate(
              pool,
              level: level,
              random: Random(seed * 131 + level.index),
            );
            expect(puzzle, isNotNull);
            expect(puzzle!.isValid, isTrue);
            expect(
              puzzle.keyword.length,
              inInclusiveRange(level.minKeywordLength, level.maxKeywordLength),
            );
            expect(puzzle.rows.length, puzzle.keyword.length);

            // Verify vertical keyword column spells exact keyword & no duplicate words
            final seenWords = <String>{puzzle.keyword};
            final verticalBuf = StringBuffer();
            for (int r = 0; r < puzzle.rows.length; r++) {
              final row = puzzle.rows[r];
              expect(seenWords.add(row.normalized), isTrue);
              final startCol = puzzle.rowStartCol(r);
              expect(startCol, greaterThanOrEqualTo(0));
              expect(
                startCol + row.normalized.length,
                lessThanOrEqualTo(puzzle.totalColumns),
              );
              final localAtKeywordCol = puzzle.keywordColumn - startCol;
              expect(localAtKeywordCol, row.anchorIndex);
              verticalBuf.write(row.normalized[localAtKeywordCol]);
            }
            expect(verticalBuf.toString(), puzzle.keyword);
            expect(puzzle.totalColumns, lessThanOrEqualTo(13));
          }
        }

        final route = AppRouter.onGenerateRoute(
          const RouteSettings(name: RouteNames.keywordChainView),
        );
        expect(route, isA<PageRoute<dynamic>>());
      },
    );
  });

  group('Mode Spotlight Theme & Persistence Tests', () {
    test(
      'ModeSpotlightTheme defines strictly unique, hue-separated colors for all 11 game modes',
      () {
        expect(ModeSpotlightTheme.all.length, GameModeType.values.length);
        expect(GameModeType.values.length, 11);

        final storageKeys = <String>{};
        final accentValues = <int>{};
        final haloValues = <int>{};
        final hues = <GameModeType, double>{};

        for (final mode in GameModeType.values) {
          final theme = ModeSpotlightTheme.of(mode);
          expect(
            storageKeys.add(theme.storageKey),
            isTrue,
            reason: 'Duplicate storageKey for $mode',
          );
          expect(
            accentValues.add(theme.accentColor.toARGB32()),
            isTrue,
            reason: 'Duplicate accentColor for $mode',
          );
          expect(
            haloValues.add(theme.haloColor.toARGB32()),
            isTrue,
            reason: 'Duplicate haloColor for $mode',
          );
          expect(
            theme.accentColor.toARGB32(),
            isNot(theme.haloColor.toARGB32()),
          );
          hues[mode] = HSLColor.fromColor(theme.accentColor).hue;
        }

        // Verify every pair of modes has distinct circular hue separation (>= 18°)
        final modes = GameModeType.values;
        for (int i = 0; i < modes.length; i++) {
          for (int j = i + 1; j < modes.length; j++) {
            final diff = (hues[modes[i]]! - hues[modes[j]]!).abs();
            final circularDiff = diff > 180 ? 360 - diff : diff;
            expect(
              circularDiff,
              greaterThanOrEqualTo(18.0),
              reason:
                  'Modes ${modes[i]} and ${modes[j]} have too similar hues (${hues[modes[i]]!.toStringAsFixed(1)}° vs ${hues[modes[j]]!.toStringAsFixed(1)}°)',
            );
          }
        }
      },
    );

    test(
      'GameSettingsService persists per-mode spotlight tours and clears them on resetInteractiveTours',
      () async {
        final settings = GameSettingsService.instance;
        settings.resetForTest(
          hasSeenHomeTour: false,
          hasSeenGameTour: false,
          allModeToursSeen: false,
        );

        expect(settings.hasSeenModeTour('word_search'), isFalse);
        expect(settings.hasSeenModeTour('keyword_chain'), isFalse);

        await settings.setModeTourSeen('word_search');
        await settings.setModeTourSeen('keyword_chain');
        expect(settings.hasSeenModeTour('word_search'), isTrue);
        expect(settings.hasSeenModeTour('keyword_chain'), isTrue);
        expect(settings.hasSeenModeTour('boss_rush'), isFalse);

        // Reload from SharedPreferences to verify disk persistence
        await settings.load();
        expect(settings.hasSeenModeTour('word_search'), isTrue);
        expect(settings.hasSeenModeTour('keyword_chain'), isTrue);
        expect(settings.hasSeenModeTour('boss_rush'), isFalse);

        // Resetting interactive tours clears Home, Classic, and all per-mode tours
        await settings.resetInteractiveTours();
        expect(settings.hasSeenModeTour('word_search'), isFalse);
        expect(settings.hasSeenModeTour('keyword_chain'), isFalse);
        expect(settings.hasSeenHomeTour, isFalse);
        expect(settings.hasSeenGameTour, isFalse);
      },
    );

    test(
      'Holiday themes return proper English names in EN locale and Vietnamese names in VI locale',
      () {
        final vietnameseDiacritics = RegExp(
          r'[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]',
          caseSensitive: false,
        );
        expect(ThemeManager.holidayThemes.length, 6);
        for (final theme in ThemeManager.holidayThemes) {
          final enName = theme.displayName(isVietnamese: false);
          final viName = theme.displayName(isVietnamese: true);
          expect(enName.isNotEmpty, isTrue);
          expect(viName.isNotEmpty, isTrue);
          expect(
            vietnameseDiacritics.hasMatch(enName),
            isFalse,
            reason:
                'Holiday theme ${theme.id} leaked Vietnamese text "$enName" in English mode',
          );
          expect(
            enName,
            isNot(viName),
            reason: 'Holiday theme ${theme.id} should localize between EN and VI',
          );
        }
      },
    );
  });
}

class _TestErrorAdapter implements ErrorReporterAdapter {
  final void Function(Object error, StackTrace? stack) _onRecord;
  _TestErrorAdapter(this._onRecord);

  @override
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    String? context,
    bool fatal = false,
  }) {
    _onRecord(error, stackTrace);
  }
}
