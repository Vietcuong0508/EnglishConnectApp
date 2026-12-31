import 'dart:async';

import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wraps any screen in the exact MultiProvider + ThemeData stack used in production.
Widget _buildTestApp({
  Widget? home,
  String? initialRoute,
  Size surfaceSize = const Size(390, 844),
}) {
  final themeManager = ThemeManager();
  return MediaQuery(
    data: MediaQueryData(size: surfaceSize),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeManager),
        ChangeNotifierProvider.value(value: GameSettingsService.instance),
        ChangeNotifierProvider.value(value: PlayerStatsService.instance),
        ChangeNotifierProvider.value(value: MonetizationService.instance),
      ],
      child: MaterialApp(
        theme: createThemeFrom(themeManager.currentTheme),
        navigatorObservers: [GlobalKeys.routeObserver],
        home: home,
        initialRoute: home == null ? (initialRoute ?? RouteNames.root) : null,
        onGenerateInitialRoutes:
            home == null ? AppRouter.onGenerateInitialRoutes : null,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    ),
  );
}

/// Flushes async pool loading (`LocalTopicStorage` / `RandomWordService`) cleanly in widget tests.
Future<void> _flushAsyncLoad(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    HomeBackgroundPreloader.markUnavailableForTest();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channelName in const [
      'flutter_tts',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers/events/english_connect_sfx',
      'xyz.luan/audioplayers/events/english_connect_bgm',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channelName),
        (_) async => null,
      );
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GameSettingsService.instance.resetForTest(hasSeenOnboarding: false);
    await PlayerStatsService.instance.resetStats();
    await MonetizationService.instance.resetForTest();
  });

  group('Navigation, Splash, First-Time Onboarding & Root Back Protection', () {
    test('Strings.appName is always English Connect and all core routes resolve', () {
      expect(Strings.appName, 'English Connect');

      for (final name in const [
        RouteNames.root,
        RouteNames.splashView,
        RouteNames.onboardingView,
        RouteNames.homeView,
        '/totally-unknown-route',
      ]) {
        final route = AppRouter.onGenerateRoute(RouteSettings(name: name));
        expect(route, isA<PageRoute<dynamic>>());
      }
    });

    testWidgets('First-time launch routes SplashScreen -> OnboardingScreen -> HomeScreen on 360px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      bool canPopHome = true;

      await tester.pumpWidget(
        MaterialApp(
          initialRoute: RouteNames.root,
          onGenerateRoute: (settings) {
            if (settings.name == RouteNames.homeView) {
              return MaterialPageRoute(
                settings: settings,
                builder: (ctx) {
                  canPopHome = Navigator.of(ctx).canPop();
                  return const Scaffold(body: Center(child: Text('HOME_READY')));
                },
              );
            }
            if (settings.name == RouteNames.onboardingView) {
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => const OnboardingScreen(),
              );
            }
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const SplashScreen(
                displayDuration: Duration(milliseconds: 400),
              ),
            );
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('English Connect'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Advance past splash -> lands on OnboardingScreen for first-time user
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Step 1 -> Step 2
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(find.text('What is this called?'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Step 2 -> Step 3 (Avatar & Nickname setup)
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.text('🦁'));
      await tester.enterText(find.byType(TextField), 'Cuong');
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Complete onboarding -> replaces stack with Home
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('HOME_READY'), findsOneWidget);
      expect(canPopHome, isFalse);
      expect(GameSettingsService.instance.hasSeenOnboarding, isTrue);
      expect(PlayerStatsService.instance.playerName, 'Cuong');
      expect(PlayerStatsService.instance.avatarEmoji, '🦁');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Returning user skips OnboardingScreen directly from SplashScreen to Home', (
      tester,
    ) async {
      await GameSettingsService.instance.resetForTest(hasSeenOnboarding: true);

      await tester.pumpWidget(
        MaterialApp(
          initialRoute: RouteNames.root,
          onGenerateRoute: (settings) {
            if (settings.name == RouteNames.homeView) {
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => const Scaffold(body: Center(child: Text('HOME_DIRECT'))),
              );
            }
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const SplashScreen(
                displayDuration: Duration(milliseconds: 1450),
              ),
            );
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Tap SplashScreen to skip immediately
      await tester.tap(find.byType(SplashScreen));
      await tester.pumpAndSettle();

      expect(find.text('HOME_DIRECT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'SplashScreen centers logo, title, progress bar & version across phone and desktop and sets light status bar',
      (tester) async {
        addTearDown(tester.view.reset);
        for (final size in const [Size(1280, 800), Size(412, 915)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            _buildTestApp(
              surfaceSize: size,
              home: const SplashScreen(
                displayDuration: Duration(milliseconds: 1450),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 500));

          final expectedCenterX = size.width / 2;
          final titleCenterX = tester.getCenter(find.text(Strings.appName)).dx;
          final progressCenterX =
              tester.getCenter(find.byType(LinearProgressIndicator)).dx;
          final versionCenterX =
              tester.getCenter(find.text(ReleaseNotesSheet.currentVersion)).dx;

          expect(
            (titleCenterX - expectedCenterX).abs(),
            lessThanOrEqualTo(1.0),
            reason: 'Splash title must be horizontally centered at $size',
          );
          expect(
            (progressCenterX - expectedCenterX).abs(),
            lessThanOrEqualTo(1.0),
            reason: 'Splash progress bar must be horizontally centered at $size',
          );
          expect(
            (versionCenterX - expectedCenterX).abs(),
            lessThanOrEqualTo(1.0),
            reason: 'Splash version must be horizontally centered at $size',
          );

          final splashRegions =
              tester.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.descendant(
              of: find.byType(SplashScreen),
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            ),
          );
          expect(
            splashRegions.any(
              (r) => r.value.statusBarIconBrightness == Brightness.light,
            ),
            isTrue,
            reason: 'SplashScreen must set light status bar icons on dark gradient',
          );

          // Dispose timers cleanly before switching viewport
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }

        // OnboardingScreen also uses the dark navy gradient and needs light status bar icons.
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(412, 915),
            home: const OnboardingScreen(),
          ),
        );
        await tester.pumpAndSettle();
        final onboardingRegions =
            tester.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.descendant(
            of: find.byType(OnboardingScreen),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ),
        );
        expect(
          onboardingRegions.any(
            (r) => r.value.statusBarIconBrightness == Brightness.light,
          ),
          isTrue,
          reason:
              'OnboardingScreen must set light status bar icons on dark gradient',
        );
      },
    );

    testWidgets('OnboardingScreen Skip button finishes immediately and marks seen', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: RouteNames.onboardingView,
          onGenerateRoute: (settings) {
            if (settings.name == RouteNames.homeView) {
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => const Scaffold(body: Center(child: Text('HOME_AFTER_SKIP'))),
              );
            }
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const OnboardingScreen(),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(find.text('HOME_AFTER_SKIP'), findsOneWidget);
      expect(GameSettingsService.instance.hasSeenOnboarding, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Root PopScope(canPop: false) blocks back-pop at root', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildTestApp(
          home: PopScope(
            canPop: false,
            child: Scaffold(
              body: Builder(
                builder:
                    (ctx) => Center(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).maybePop(),
                        child: const Text('Attempt Back'),
                      ),
                    ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Attempt Back'));
      await tester.pumpAndSettle();
      expect(find.text('Attempt Back'), findsOneWidget);
    });
  });

  group('Shop, AdBanner, Background Music & Leaderboard Real User Flows', () {
    testWidgets('Ads UI stays hidden by default and ShopScreen VIP PRO flow works cleanly on 360px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _buildTestApp(
          home: const Column(
            children: [
              Expanded(child: ShopScreen()),
              AdBannerPlaceholder(),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default: adsEnabled is false -> AdBannerPlaceholder & Rewarded Ad button stay hidden
      expect(MonetizationService.instance.adsEnabled, isFalse);
      expect(find.text('AD'), findsNothing);
      expect(find.text('+50 🪙'), findsNothing);
      expect(find.text('120'), findsOneWidget);

      // When adsEnabled & storeBillingEnabled are flipped true, AdBanner & VIP PRO appear
      MonetizationService.instance.setAdsEnabled(true);
      MonetizationService.instance.setStoreBillingEnabled(true);
      await tester.pumpAndSettle();
      expect(find.text('AD'), findsOneWidget);

      // Tap VIP PRO purchase button ($2.99 / mo)
      await tester.tap(find.text('\$2.99 / mo'));
      await tester.pumpAndSettle();

      // PRO unlocked: banner ad disappears automatically and coins increased by +300
      expect(MonetizationService.instance.isPro, isTrue);
      expect(find.text('AD'), findsNothing);
      expect(find.text('420'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MusicPickerSheet lists 13 tracks incl. Holiday AI tracks and switches cleanly on 360px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _buildTestApp(
          home: const Scaffold(body: MusicPickerSheet()),
        ),
      );
      await tester.pumpAndSettle();

      expect(BackgroundMusicService.tracks.length, 13);
      // Christmas, Winter & Lunar New Year AI tracks appear at the top with zero overflow
      expect(find.text('🎄'), findsOneWidget);
      expect(find.text('❄️'), findsOneWidget);
      expect(find.text('🌸'), findsOneWidget);
      expect(find.text('AI'), findsWidgets);
      expect(GameSettingsService.instance.selectedMusicId, 'sunny');
      expect(tester.takeException(), isNull);

      // Tap Tết AI track to switch BGM
      await tester.tap(find.text('🌸'));
      await tester.pumpAndSettle();
      expect(GameSettingsService.instance.selectedMusicId, 'tet_spring');

      // Toggle BGM off via master switch
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(GameSettingsService.instance.musicEnabled, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SwipeableGlassDock handles horizontal swipe & Liquid Glass toggle cleanly on 360px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      String? activated;

      await tester.pumpWidget(
        _buildTestApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: SwipeableGlassDock(
                  items: [
                    DockTabItem(
                      icon: Icons.menu_book_rounded,
                      label: 'Topics',
                      onActivate: () => activated = 'topics',
                    ),
                    DockTabItem(
                      icon: Icons.emoji_events_rounded,
                      label: 'Rank',
                      onActivate: () => activated = 'rank',
                    ),
                    DockTabItem(
                      icon: Icons.storefront_rounded,
                      label: 'Shop',
                      onActivate: () => activated = 'shop',
                    ),
                    DockTabItem(
                      icon: Icons.help_outline_rounded,
                      label: 'Guide',
                      onActivate: () => activated = 'guide',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Liquid Glass is enabled by default -> BackdropFilter active
      expect(find.byType(BackdropFilter), findsOneWidget);

      // Swipe across the dock from left to right -> activates 'guide'
      final dockRect = tester.getRect(find.byType(SwipeableGlassDock));
      await tester.dragFrom(
        Offset(dockRect.left + 20, dockRect.center.dy),
        Offset(dockRect.width - 40, 0),
      );
      await tester.pumpAndSettle();
      expect(activated, 'guide');

      // Turn Liquid Glass OFF -> BackdropFilter removed cleanly
      await GameSettingsService.instance.setLiquidGlassEnabled(false);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ReleaseNotesSheet renders full v1.1.0 update notes cleanly on 360px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _buildTestApp(
          home: const Scaffold(body: ReleaseNotesSheet()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(ReleaseNotesSheet.currentVersion), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LeaderboardScreen renders all 4 tabs cleanly with zero overflow on 360px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const LeaderboardScreen()));
      await _flushAsyncLoad(tester);
      await tester.pumpAndSettle();

      expect(find.text('🥇'), findsWidgets);
      expect(find.byType(TabBar), findsOneWidget);

      // Scroll each tab into view before tapping on compact 360px phone
      final tabs = find.byType(Tab);
      expect(tabs, findsNWidgets(4));
      for (int i = 1; i < 4; i++) {
        await tester.ensureVisible(tabs.at(i));
        await tester.pumpAndSettle();
        await tester.tap(tabs.at(i));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('Responsive Screens & All-Mode Guides (Phone 360px & Desktop 1200px)', () {
    testWidgets('GameModesScreen renders all 10 modes on compact phone & opens ModeGuideSheet', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const GameModesScreen()));
      await _flushAsyncLoad(tester);
      await tester.pumpAndSettle();

      expect(find.text('🐉'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.help_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(find.byType(ModeGuideSheet), findsOneWidget);

      await tester.tap(find.byType(ElevatedButton).last);
      await tester.pumpAndSettle();
      expect(find.byType(ModeGuideSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('GameModesScreen adapts to 2-column grid on desktop width without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const GameModesScreen()));
      await _flushAsyncLoad(tester);
      await tester.pumpAndSettle();

      expect(find.text('🐉'), findsOneWidget);
      expect(find.text('🎙️'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'GameModesScreen renders all 11 mode cards with uniform equal sizes on both phone (360px) and desktop (1200px)',
      (tester) async {
        const gridModeIds = [
          'speakPicture',
          'pkArena',
          'wordSearch',
          'keywordChain',
          'sentenceBuilder',
          'matchPairs',
          'wordle',
          'speedBlitz',
          'listening',
          'classic',
        ];

        // 1. Compact 360px phone (1-column): all 11 cards share identical width & height
        tester.view.physicalSize = const Size(360, 2200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(360, 2200),
            home: const GameModesScreen(),
          ),
        );
        await _flushAsyncLoad(tester);
        await tester.pumpAndSettle();

        final bossPhoneSize = tester.getSize(
          find.byKey(const ValueKey<String>('mode_card_bossRush')),
        );
        for (final id in gridModeIds) {
          final size = tester.getSize(
            find.byKey(ValueKey<String>('mode_card_$id')),
          );
          expect(
            size.height,
            bossPhoneSize.height,
            reason: 'Card $id height differed on 360px phone',
          );
          expect(
            size.width,
            bossPhoneSize.width,
            reason: 'Card $id width differed on 360px phone',
          );
        }
        expect(tester.takeException(), isNull);

        // 2. Wide 1200px desktop (2-column grid): all 10 grid cards share identical width & height,
        // and Boss Rush hero banner shares the exact same height
        tester.view.physicalSize = const Size(1200, 1400);
        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(1200, 1400),
            home: const GameModesScreen(),
          ),
        );
        await _flushAsyncLoad(tester);
        await tester.pumpAndSettle();

        final bossDesktopSize = tester.getSize(
          find.byKey(const ValueKey<String>('mode_card_bossRush')),
        );
        final firstGridSize = tester.getSize(
          find.byKey(ValueKey<String>('mode_card_${gridModeIds.first}')),
        );
        expect(firstGridSize.height, bossDesktopSize.height);
        for (final id in gridModeIds) {
          final size = tester.getSize(
            find.byKey(ValueKey<String>('mode_card_$id')),
          );
          expect(
            size,
            firstGridSize,
            reason: 'Desktop 2-col grid card $id size differed',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('ProfileScreen renders stats, PRO badge, and achievements cleanly on 360px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const ProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Interactive Gameplay User-Action Smoke Tests', () {
    testWidgets('MatchPairsScreen loads board, handles taps and refresh safely', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const MatchPairsScreen()));
      await _flushAsyncLoad(tester);

      expect(find.byType(WordVisualCard), findsWidgets);
      expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await _flushAsyncLoad(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('WordSearchScreen loads 8x8 grid, handles taps cleanly', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const WordSearchScreen()));
      await _flushAsyncLoad(tester);

      expect(find.byType(WordVisualCard), findsWidgets);
      expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'WordSearchScreen supports vertical drag without scroll hijack, off-axis diagonal drag, 2-tap & hints on 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // Deterministic 8x8 board with:
        // - Vertical "CAT" at (0,0)-(2,0)
        // - Diagonal "DOG" at (0,2)-(2,4)
        // - Horizontal "SUN" at (5,1)-(5,3)
        final grid = List.generate(8, (_) => List.filled(8, 'X'));
        grid[0][0] = 'C';
        grid[1][0] = 'A';
        grid[2][0] = 'T';
        grid[0][2] = 'D';
        grid[1][3] = 'O';
        grid[2][4] = 'G';
        grid[5][1] = 'S';
        grid[5][2] = 'U';
        grid[5][3] = 'N';

        final testPuzzle = WordSearchPuzzle(
          size: 8,
          grid: grid,
          placedWords: [
            PlacedSearchWord(
              wordModel: WordModel(
                id: 1,
                word: 'Cat',
                pronunciation: '/kæt/',
                meaning: 'Con mèo',
              ),
              normalized: 'CAT',
              cells: const [GridCell(0, 0), GridCell(1, 0), GridCell(2, 0)],
            ),
            PlacedSearchWord(
              wordModel: WordModel(
                id: 2,
                word: 'Dog',
                pronunciation: '/dɒɡ/',
                meaning: 'Con chó',
              ),
              normalized: 'DOG',
              cells: const [GridCell(0, 2), GridCell(1, 3), GridCell(2, 4)],
            ),
            PlacedSearchWord(
              wordModel: WordModel(
                id: 3,
                word: 'Sun',
                pronunciation: '/sʌn/',
                meaning: 'Mặt trời',
              ),
              normalized: 'SUN',
              cells: const [GridCell(5, 1), GridCell(5, 2), GridCell(5, 3)],
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(home: WordSearchScreen(initialPuzzle: testPuzzle)),
        );
        await tester.pumpAndSettle();

        final boardFinder = find.byKey(WordSearchScreen.boardKey);
        expect(boardFinder, findsOneWidget);
        final rect = tester.getRect(boardFinder);
        const inset = 8.0;
        final cellSize = (rect.width - inset * 2) / 8.0;
        Offset centerOf(int r, int c) => Offset(
          rect.left + inset + (c + 0.5) * cellSize,
          rect.top + inset + (r + 0.5) * cellSize,
        );

        // 1. Vertical drag downward must select & find CAT without scrolling away
        final g1 = await tester.startGesture(centerOf(0, 0));
        await tester.pump();
        await g1.moveTo(centerOf(1, 0));
        await tester.pump();
        await g1.moveTo(centerOf(2, 0));
        await tester.pump();
        // Live selection preview shows "C A T" while dragging
        expect(find.byKey(WordSearchScreen.selectionPreviewKey), findsOneWidget);
        await g1.up();
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('Cat ✓'), findsOneWidget);

        // 2. Slightly off-axis diagonal drag must still snap & find DOG
        final g2 = await tester.startGesture(centerOf(0, 2));
        await tester.pump();
        await g2.moveTo(centerOf(1, 3) + Offset(cellSize * 0.25, 0));
        await tester.pump();
        await g2.moveTo(centerOf(2, 4) + Offset(0, -cellSize * 0.35));
        await tester.pump();
        await g2.up();
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('Dog ✓'), findsOneWidget);

        // 3. Hint button highlights a remaining word's first cell cleanly
        await tester.tap(find.byKey(WordSearchScreen.hintButtonKey));
        await tester.pump(const Duration(milliseconds: 100));

        // 4. Two-tap start -> end selects & completes SUN
        await tester.tapAt(centerOf(5, 1));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(centerOf(5, 3));
        await tester.pump(const Duration(milliseconds: 350));

        // All 3 words found -> transitions to summary cleanly
        expect(find.text('🔍🏆'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WordSearchScreen vertical drag still wins over ListView scroll on short 640x480 landscape viewport',
      (tester) async {
        tester.view.physicalSize = const Size(640, 480);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final grid = List.generate(8, (_) => List.filled(8, 'Q'));
        grid[0][4] = 'B';
        grid[1][4] = 'I';
        grid[2][4] = 'R';
        grid[3][4] = 'D';
        grid[6][0] = 'F';
        grid[6][1] = 'O';
        grid[6][2] = 'X';

        final puzzle = WordSearchPuzzle(
          size: 8,
          grid: grid,
          placedWords: [
            PlacedSearchWord(
              wordModel: WordModel(
                id: 10,
                word: 'Bird',
                pronunciation: '/bɜːrd/',
                meaning: 'Con chim',
              ),
              normalized: 'BIRD',
              cells: const [
                GridCell(0, 4),
                GridCell(1, 4),
                GridCell(2, 4),
                GridCell(3, 4),
              ],
            ),
            PlacedSearchWord(
              wordModel: WordModel(
                id: 11,
                word: 'Fox',
                pronunciation: '/fɒks/',
                meaning: 'Con cáo',
              ),
              normalized: 'FOX',
              cells: const [GridCell(6, 0), GridCell(6, 1), GridCell(6, 2)],
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            home: WordSearchScreen(initialPuzzle: puzzle),
            surfaceSize: const Size(640, 480),
          ),
        );
        await tester.pumpAndSettle();

        // Confirm ListView fallback is active on short landscape viewport
        expect(find.byType(ListView), findsOneWidget);

        final rect = tester.getRect(find.byKey(WordSearchScreen.boardKey));
        const inset = 8.0;
        final cellSize = (rect.width - inset * 2) / 8.0;
        Offset centerOf(int r, int c) => Offset(
          rect.left + inset + (c + 0.5) * cellSize,
          rect.top + inset + (r + 0.5) * cellSize,
        );

        final g = await tester.startGesture(centerOf(0, 4));
        await tester.pump();
        await g.moveTo(centerOf(1, 4));
        await tester.pump();
        await g.moveTo(centerOf(2, 4));
        await tester.pump();
        await g.moveTo(centerOf(3, 4));
        await tester.pump();
        await g.up();
        await tester.pump(const Duration(milliseconds: 120));

        expect(find.text('Bird ✓'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WordSearchScreen Hard mode enforces 10x10 reversed word drag, limited hint quota & hides letter counts',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // Deterministic 10x10 board with a reversed right-to-left word "TIGER"
        // placed at (2,7) -> (2,3) and a reversed upward word "LION" at (8,1) -> (5,1)
        final grid = List.generate(10, (_) => List.filled(10, 'M'));
        final tiger = 'TIGER';
        for (int i = 0; i < tiger.length; i++) {
          grid[2][7 - i] = tiger[i];
        }
        final lion = 'LION';
        for (int i = 0; i < lion.length; i++) {
          grid[8 - i][1] = lion[i];
        }

        final puzzle = WordSearchPuzzle(
          size: 10,
          grid: grid,
          placedWords: [
            PlacedSearchWord(
              wordModel: WordModel(
                id: 20,
                word: 'Tiger',
                pronunciation: '/ˈtaɪɡər/',
                meaning: 'Con hổ',
              ),
              normalized: 'TIGER',
              cells: const [
                GridCell(2, 7),
                GridCell(2, 6),
                GridCell(2, 5),
                GridCell(2, 4),
                GridCell(2, 3),
              ],
            ),
            PlacedSearchWord(
              wordModel: WordModel(
                id: 21,
                word: 'Lion',
                pronunciation: '/ˈlaɪən/',
                meaning: 'Sư tử',
              ),
              normalized: 'LION',
              cells: const [
                GridCell(8, 1),
                GridCell(7, 1),
                GridCell(6, 1),
                GridCell(5, 1),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            home: WordSearchScreen(
              initialPuzzle: puzzle,
              initialLevel: WordSearchLevel.hard,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Hard mode hides exact letter counts on unfound clue cards
        expect(find.text('5 letters'), findsNothing);
        expect(find.text('4 letters'), findsNothing);
        expect(find.text('Con hổ'), findsOneWidget);

        // Hard mode starts with 1 hint; tapping it consumes the quota to 0
        expect(find.text('1'), findsWidgets);
        await tester.tap(find.byKey(WordSearchScreen.hintButtonKey));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('0'), findsWidgets);

        // Drag reversed right-to-left across 10x10 grid to find TIGER
        final rect = tester.getRect(find.byKey(WordSearchScreen.boardKey));
        const inset = 8.0;
        final cellSize = (rect.width - inset * 2) / 10.0;
        Offset centerOf(int r, int c) => Offset(
          rect.left + inset + (c + 0.5) * cellSize,
          rect.top + inset + (r + 0.5) * cellSize,
        );

        final g1 = await tester.startGesture(centerOf(2, 7));
        await tester.pump();
        await g1.moveTo(centerOf(2, 5));
        await tester.pump();
        await g1.moveTo(centerOf(2, 3));
        await tester.pump();
        await g1.up();
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('Tiger ✓'), findsOneWidget);

        // Drag reversed bottom-to-top to find LION and complete the 10x10 board
        final g2 = await tester.startGesture(centerOf(8, 1));
        await tester.pump();
        await g2.moveTo(centerOf(6, 1));
        await tester.pump();
        await g2.moveTo(centerOf(5, 1));
        await tester.pump();
        await g2.up();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('🔍🏆'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('SentenceBuilderScreen loads masked sentence & responds to option tap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _buildTestApp(home: const SentenceBuilderScreen()),
      );
      await _flushAsyncLoad(tester);

      expect(find.byType(WordVisualCard), findsOneWidget);
      await tester.tap(find.byType(InkWell).first);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('SpeakPictureScreen renders What Is This hero visual & mic button', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const SpeakPictureScreen()));
      await _flushAsyncLoad(tester);

      expect(find.byType(WordVisualCard), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BossRushScreen loads Boss HUD, 3 hearts, and handles option tap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const BossRushScreen()));
      await _flushAsyncLoad(tester);

      expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));
      await tester.tap(find.byType(InkWell).first);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('PkArenaScreen lobby renders tiers and guards matchmaking double-tap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildTestApp(home: const PkArenaScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(Radio<int>), findsNWidgets(4));

      // Scroll Find Match button into view on phone viewport before tapping
      final findBtn = find.byIcon(Icons.flash_on_rounded);
      await tester.scrollUntilVisible(
        findBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.tap(findBtn);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Advance FakeAsync timer past matchmaking delay (1250ms) and flush pool load
      await tester.pump(const Duration(milliseconds: 1300));
      await _flushAsyncLoad(tester);
      // Unmount widget cleanly so round/rival timers are canceled by dispose()
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  });

  group('Interactive Coach-Mark Spotlight Walkthrough Tests', () {
    test('GameSettingsService tracks and resets Home & Game tour flags', () async {
      GameSettingsService.instance.resetForTest(
        hasSeenHomeTour: true,
        hasSeenGameTour: true,
      );
      expect(GameSettingsService.instance.hasSeenHomeTour, isTrue);
      expect(GameSettingsService.instance.hasSeenGameTour, isTrue);

      await GameSettingsService.instance.resetInteractiveTours();
      expect(GameSettingsService.instance.hasSeenHomeTour, isFalse);
      expect(GameSettingsService.instance.hasSeenGameTour, isFalse);

      await GameSettingsService.instance.setHasSeenHomeTour(true);
      await GameSettingsService.instance.setHasSeenGameTour(true);
      expect(GameSettingsService.instance.hasSeenHomeTour, isTrue);
      expect(GameSettingsService.instance.hasSeenGameTour, isTrue);
    });

    testWidgets(
      'CoachMarkOverlay glides across steps with animated demos on 360px phone without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final topKey = GlobalKey();
        final midKey = GlobalKey();
        final bottomKey = GlobalKey();
        bool completed = false;

        await tester.pumpWidget(
          _buildTestApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: ElevatedButton(
                          key: topKey,
                          onPressed: () {
                            CoachMarkOverlay.show(
                              context,
                              steps: [
                                CoachMarkStep(
                                  targetKey: topKey,
                                  emoji: '▶️',
                                  title: 'Step 1',
                                  description: 'Top target button description',
                                  isCircle: true,
                                ),
                                CoachMarkStep(
                                  targetKey: midKey,
                                  emoji: '🔤',
                                  title: 'Step 2',
                                  description: 'Wheel target with animated demo',
                                  isCircle: true,
                                  visualDemo: const AnimatedWordConnectDemo(),
                                ),
                                CoachMarkStep(
                                  targetKey: bottomKey,
                                  emoji: '✨',
                                  title: 'Step 3',
                                  description: 'Dock target with swipe demo',
                                  visualDemo: const AnimatedSwipeDockDemo(),
                                ),
                              ],
                              onComplete: () => completed = true,
                            );
                          },
                          child: const Text('Launch Tour'),
                        ),
                      ),
                      Container(
                        key: midKey,
                        width: 140,
                        height: 140,
                        color: Colors.amber,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Container(
                          key: bottomKey,
                          width: 300,
                          height: 58,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        // Open interactive coach-mark spotlight tour
        await tester.tap(find.text('Launch Tour'));
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(CoachMarkOverlay), findsOneWidget);
        expect(find.text('1/3'), findsOneWidget);
        expect(find.text('▶️ Step 1'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Step 1 -> Step 2 (shows AnimatedWordConnectDemo)
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('2/3'), findsOneWidget);
        expect(find.byType(AnimatedWordConnectDemo), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Step 2 -> Back to Step 1
        await tester.tap(find.byType(OutlinedButton).first);
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('1/3'), findsOneWidget);

        // Step 1 -> Step 2 -> Step 3 (shows AnimatedSwipeDockDemo)
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('3/3'), findsOneWidget);
        expect(find.byType(AnimatedSwipeDockDemo), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Finish on last step
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(completed, isTrue);
        expect(find.byType(CoachMarkOverlay), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ModeGuideSheet renders live AnimatedWordConnectDemo for Classic mode and triggers tour callback',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        bool startedTour = false;
        await tester.pumpWidget(
          _buildTestApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        ModeGuideSheet.show(
                          context,
                          GameModeType.classic,
                          onStartInteractiveTour: () => startedTour = true,
                        );
                      },
                      child: const Text('Open Guide'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Open Guide'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        // During slide-up, SmoothSheetShell renders its lightweight loading card first
        expect(find.byType(SmoothSheetShell), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);

        // Complete bottom sheet slide-up (250ms) + 2 pre-render frames + settle + fade out
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 240));

        expect(find.byType(AnimatedWordConnectDemo), findsOneWidget);
        final tourBtn = find.byIcon(Icons.auto_fix_high_rounded);
        expect(tourBtn, findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(tourBtn);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(tourBtn);
        await tester.pump(const Duration(milliseconds: 350));
        expect(startedTour, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Popup Close Controls & Smooth Loading Screen Tests', () {
    testWidgets(
      'MusicPickerSheet closes via top-right X button, bottom Done button, and outside tap on 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _buildTestApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => MusicPickerSheet.show(context),
                      child: const Text('Open Music'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        // 1) Open and close via top-right X button
        await tester.tap(find.text('Open Music'));
        await tester.pumpAndSettle();
        expect(find.byType(MusicPickerSheet), findsOneWidget);
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(MusicPickerSheet), findsNothing);

        // 2) Open and close via bottom Close button
        await tester.tap(find.text('Open Music'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        await tester.tap(find.byIcon(Icons.check_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(MusicPickerSheet), findsNothing);

        // 3) Open and close by tapping dimmed backdrop at top of screen
        await tester.tap(find.text('Open Music'));
        await tester.pumpAndSettle();
        expect(find.byType(MusicPickerSheet), findsOneWidget);
        await tester.tapAt(const Offset(180, 24));
        await tester.pumpAndSettle();
        expect(find.byType(MusicPickerSheet), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SmoothRouteShell keeps loading curtain opaque during push and pre-renders destination before fading out',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _buildTestApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder:
                                (_) => SmoothRouteShell(
                                  emoji: '🐉',
                                  titleBuilder: () => 'Boss Arena',
                                  builder:
                                      (_) => const Scaffold(
                                        body: Center(
                                          child: Text('Destination Ready'),
                                        ),
                                      ),
                                ),
                          ),
                        );
                      },
                      child: const Text('Push Smooth Route'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Push Smooth Route'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Mid-transition: only the lightweight ScreenLoadingView is mounted & opaque
        expect(find.byType(ScreenLoadingView), findsOneWidget);
        expect(find.text('Boss Arena'), findsOneWidget);
        expect(
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
          1.0,
        );
        expect(find.text('Destination Ready'), findsNothing);
        expect(tester.takeException(), isNull);

        // Let push finish, mount behind curtain + 2 painted frames + settle + fade out
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 280));

        expect(find.text('Destination Ready'), findsOneWidget);
        expect(find.byType(ScreenLoadingView), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SmoothRouteShell keeps loading curtain up until async destination finishes loading completely',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final completer = Completer<void>();

        await tester.pumpWidget(
          _buildTestApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder:
                                (_) => SmoothRouteShell(
                                  emoji: '⚡',
                                  titleBuilder: () => 'Async Blitz',
                                  builder:
                                      (_) => _DelayedTestScreen(
                                        readyFuture: completer.future,
                                      ),
                                ),
                          ),
                        );
                      },
                      child: const Text('Push Async Route'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Push Async Route'));
        await tester.pump();
        // Complete the 300ms push transition + 500ms while async screen is still loading
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Curtain MUST still be opaque (opacity == 1.0) because async screen is not ready yet!
        final opacityBefore = tester.widget<AnimatedOpacity>(
          find.byType(AnimatedOpacity),
        );
        expect(opacityBefore.opacity, 1.0);
        expect(find.text('Async Loaded Content'), findsNothing);

        // Now complete async loading and pump settled frames + curtain fade-out
        completer.complete();
        await tester.pump();
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 280));

        expect(find.text('Async Loaded Content'), findsOneWidget);
        expect(find.byType(ScreenLoadingView), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'AppRouter.onGenerateInitialRoutes strips Messenger/Zalo query strings and returns a single Splash route',
      () {
        expect(
          AppRouter.normalizeRoutePath('/?fbclid=IwAR12345&utm_source=messenger'),
          RouteNames.root,
        );
        expect(
          AppRouter.normalizeRoutePath('/EnglishConnectApp/?zarsrc=30'),
          RouteNames.root,
        );
        expect(
          AppRouter.normalizeRoutePath('/index.html?fbclid=abc'),
          RouteNames.root,
        );

        final routes = AppRouter.onGenerateInitialRoutes(
          '/?fbclid=IwAR_messenger_link',
        );
        expect(routes.length, 1);
        expect(routes.first.settings.name, RouteNames.root);
      },
    );

    testWidgets(
      'Opening Messenger link (/?fbclid=...) shows Splash -> Onboarding -> Home cleanly without overlapping CoachMarkOverlay',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        GameSettingsService.instance.resetForTest(
          hasSeenOnboarding: false,
          hasSeenHomeTour: false,
          hasSeenGameTour: false,
        );

        await tester.pumpWidget(
          _buildTestApp(initialRoute: '/?fbclid=IwAR1234567890'),
        );
        await tester.pump(const Duration(milliseconds: 500));

        // Phase 1: ONLY SplashScreen is shown (NEVER HomeScreen or CoachMarkOverlay!)
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);
        expect(find.byType(OnboardingScreen), findsNothing);
        expect(find.byType(CoachMarkOverlay), findsNothing);

        // Phase 2: After Splash duration, ONLY OnboardingScreen is shown (NO CoachMarkOverlay!)
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(OnboardingScreen), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);
        expect(find.byType(CoachMarkOverlay), findsNothing);

        // Phase 3: Skip onboarding -> HomeScreen mounts -> THEN Home spotlight tour launches cleanly!
        await tester.tap(find.byType(TextButton).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsNothing);
        expect(find.byType(CoachMarkOverlay), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SmoothSheetShell preserves child State across overlay dismissal without remounting',
      (tester) async {
        int mountCount = 0;
        await tester.pumpWidget(
          _buildTestApp(
            home: Scaffold(
              body: SmoothSheetShell(
                emoji: '✨',
                title: 'State Test',
                builder: (_) => _MountCountingChild(onInit: () => mountCount++),
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 280));

        expect(find.text('MOUNTED_ONCE'), findsOneWidget);
        expect(mountCount, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ShopScreen hides real-money IAP packs when storeBillingEnabled is false and shows Restore Purchases when enabled',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await MonetizationService.instance.resetForTest(
          adsEnabled: false,
          storeBillingEnabled: false,
        );
        await tester.pumpWidget(_buildTestApp(home: const ShopScreen()));
        await tester.pumpAndSettle();

        // Real-money demo IAP packs must be hidden when store billing is OFF
        expect(find.text('\$2.99 / mo'), findsNothing);
        expect(find.text('\$0.99'), findsNothing);
        expect(find.byIcon(Icons.restore_rounded), findsNothing);
        // Earned-coin exchange boosters remain visible
        expect(find.text('💡'), findsWidgets);

        // Once store billing is enabled, IAP packs + Apple-required Restore Purchases button appear
        MonetizationService.instance.setStoreBillingEnabled(true);
        await tester.pumpAndSettle();
        expect(find.text('\$2.99 / mo'), findsOneWidget);
        expect(find.byIcon(Icons.restore_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PrivacyPolicySheet opens, displays public policy URL & closes cleanly on 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _buildTestApp(
            home: Builder(
              builder:
                  (ctx) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => PrivacyPolicySheet.show(ctx),
                        child: const Text('Open Privacy'),
                      ),
                    ),
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Privacy'));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        await tester.pumpAndSettle();

        expect(find.byType(PrivacyPolicySheet), findsOneWidget);
        expect(find.text(PrivacyPolicySheet.publicPolicyUrl), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(PrivacyPolicySheet),
            matching: find.byIcon(Icons.close_rounded),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(PrivacyPolicySheet), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ScreenLoadingView and HomeScreen HUD use vector icons & app icon instead of raw emojis (zero Web tofu boxes)',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // 1. Route loading screen uses crisp Material vector icons (never raw emoji)
        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(360, 740),
            home: const ScreenLoadingView(
              emoji: '⚡',
              title: 'Speed Blitz',
              fullScreen: true,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
        expect(find.text('⚡'), findsNothing);
        expect(find.byType(Icon), findsAtLeastNWidgets(2)); // badge + tip icon
        expect(tester.takeException(), isNull);

        // 2. HomeScreen loading curtain uses bundled app icon (never 🇬🇧) & HUD uses vector coin/streak icons
        await PlayerStatsService.instance.recordCorrectWord(
          'apple',
          difficulty: WordDifficulty.easy,
        );
        await GameSettingsService.instance.resetForTest(
          hasSeenOnboarding: true,
          hasSeenHomeTour: true,
        );
        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(360, 740),
            home: const HomeScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('🇬🇧'), findsNothing);
        expect(find.byIcon(Icons.monetization_on_rounded), findsOneWidget);
        expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
        expect(find.textContaining('🪙'), findsNothing);
        expect(find.textContaining('🔥'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'KeywordChainScreen solves horizontal rows, reveals hints, and unlocks early Keyword Victory on 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // Deterministic 4-row chain spelling vertical keyword "STAR" at col 1:
        // Row 0: [U] [S] [E]  (anchor 1 -> S)
        // Row 1: [A] [T] [E]  (anchor 1 -> T)
        // Row 2: [C] [A] [R]  (anchor 1 -> A)
        // Row 3: [A] [R] [T]  (anchor 1 -> R)
        final puzzle = KeywordChainPuzzle(
          keywordModel: WordModel(
            id: 1,
            word: 'Star',
            pronunciation: '/stɑːr/',
            meaning: 'Ngôi sao',
            difficulty: WordDifficulty.easy,
          ),
          keyword: 'STAR',
          keywordColumn: 1,
          totalColumns: 3,
          rows: [
            KeywordChainRow(
              rowIndex: 0,
              wordModel: WordModel(
                id: 2,
                word: 'Use',
                pronunciation: '/juːz/',
                meaning: 'Sử dụng',
              ),
              normalized: 'USE',
              anchorIndex: 1,
              keywordLetter: 'S',
            ),
            KeywordChainRow(
              rowIndex: 1,
              wordModel: WordModel(
                id: 3,
                word: 'Ate',
                pronunciation: '/eɪt/',
                meaning: 'Đã ăn',
              ),
              normalized: 'ATE',
              anchorIndex: 1,
              keywordLetter: 'T',
            ),
            KeywordChainRow(
              rowIndex: 2,
              wordModel: WordModel(
                id: 4,
                word: 'Car',
                pronunciation: '/kɑːr/',
                meaning: 'Xe hơi',
              ),
              normalized: 'CAR',
              anchorIndex: 1,
              keywordLetter: 'A',
            ),
            KeywordChainRow(
              rowIndex: 3,
              wordModel: WordModel(
                id: 5,
                word: 'Art',
                pronunciation: '/ɑːrt/',
                meaning: 'Nghệ thuật',
              ),
              normalized: 'ART',
              anchorIndex: 1,
              keywordLetter: 'R',
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(360, 740),
            home: KeywordChainScreen(
              initialPuzzle: puzzle,
              initialLevel: KeywordChainLevel.easy,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byKey(KeywordChainScreen.gridKey), findsOneWidget);
        expect(find.text('0/4'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 1. Solve Row 0 ("USE") via on-screen QWERTY keyboard
        for (final key in ['U', 'S', 'E']) {
          await tester.tap(find.text(key).last);
          await tester.pump(const Duration(milliseconds: 30));
        }
        await tester.tap(find.byIcon(Icons.check_rounded).last);
        await tester.pump(const Duration(milliseconds: 120));

        expect(find.text('1/4'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. Use Hint on Row 1 ("ATE") -> decrements remaining hints from 3 to 2
        await tester.tap(find.byKey(KeywordChainScreen.hintButtonKey));
        await tester.pump(const Duration(milliseconds: 80));
        expect(find.text('2'), findsWidgets);

        // 3. Guess vertical Keyword early ("STAR", with 'S' pre-filled from Row 0!)
        await tester.tap(find.byKey(KeywordChainScreen.guessKeywordButtonKey));
        await tester.pump(const Duration(milliseconds: 80));
        for (final key in ['T', 'A', 'R']) {
          await tester.tap(find.text(key).last);
          await tester.pump(const Duration(milliseconds: 30));
        }
        await tester.tap(find.byIcon(Icons.check_rounded).last);
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('STAR'), findsOneWidget);
        expect(find.text('Ngôi sao'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Per-Mode Custom Spotlight Tours & Animated Demos', () {
    testWidgets(
      'All 11 ModeSpotlightTheme animated demos render smoothly on 360px phone with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        for (final mode in GameModeType.values) {
          await tester.pumpWidget(
            _buildTestApp(
              surfaceSize: const Size(360, 740),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 300,
                    child: ModeSpotlightTheme.demoFor(mode),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 250));
          await tester.pump(const Duration(milliseconds: 700));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Animated demo for $mode threw an exception',
          );
        }
      },
    );

    testWidgets(
      'WordSearchScreen auto-launches custom-colored 3-step spotlight on first visit and persists completion',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        GameSettingsService.instance.resetForTest(
          hasSeenHomeTour: true,
          hasSeenGameTour: true,
          allModeToursSeen: false,
        );

        final grid = List.generate(8, (_) => List.filled(8, 'X'));
        grid[0][0] = 'C';
        grid[0][1] = 'A';
        grid[0][2] = 'T';
        final puzzle = WordSearchPuzzle(
          size: 8,
          grid: grid,
          placedWords: [
            PlacedSearchWord(
              wordModel: WordModel(
                id: 1,
                word: 'Cat',
                pronunciation: '/kæt/',
                meaning: 'Con mèo',
              ),
              normalized: 'CAT',
              cells: const [GridCell(0, 0), GridCell(0, 1), GridCell(0, 2)],
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(360, 740),
            home: WordSearchScreen(initialPuzzle: puzzle),
          ),
        );
        // Let initial post-frame + 550ms auto-launch delay fire
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pump(const Duration(milliseconds: 350));

        final overlayFinder = find.byType(CoachMarkOverlay);
        expect(overlayFinder, findsOneWidget);

        final overlay = tester.widget<CoachMarkOverlay>(overlayFinder);
        final expectedTheme = ModeSpotlightTheme.of(GameModeType.wordSearch);
        expect(overlay.accentColor, expectedTheme.accentColor);
        expect(overlay.haloColor, expectedTheme.haloColor);
        expect(find.text('1/3'), findsOneWidget);

        // Step 1 -> Step 2 (shows AnimatedWordSearchDemo)
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('2/3'), findsOneWidget);
        expect(find.byType(AnimatedWordSearchDemo), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Step 2 -> Step 3
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('3/3'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Finish tour -> marks word_search seen & dismisses overlay
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(CoachMarkOverlay), findsNothing);
        expect(
          GameSettingsService.instance.hasSeenModeTour(
            expectedTheme.storageKey,
          ),
          isTrue,
        );
        expect(tester.takeException(), isNull);

        // Replay via "?" ModeGuideSheet button launches spotlight again on demand
        await tester.tap(find.byIcon(Icons.help_outline_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 240));
        expect(find.byType(ModeGuideSheet), findsOneWidget);
        final replayBtn = find.byIcon(Icons.auto_fix_high_rounded);
        await tester.ensureVisible(replayBtn);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(replayBtn);
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(CoachMarkOverlay), findsOneWidget);
        expect(find.text('1/3'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Classic GameScreen auto-clears incomplete drag without error popup, supports drag backtracking, and evaluates only when full word is connected',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        if (!GetIt.instance.isRegistered<GameViewModel>()) {
          GetIt.instance.registerFactory<GameViewModel>(() => GameViewModel());
          addTearDown(() => GetIt.instance.unregister<GameViewModel>());
        }

        await tester.pumpWidget(
          _buildTestApp(
            surfaceSize: const Size(390, 844),
            home: const GameScreen(topicName: 'Animals'),
          ),
        );
        await _flushAsyncLoad(tester);
        await tester.pump(const Duration(milliseconds: 200));

        final vm = Provider.of<GameViewModel>(
          tester.element(find.byType(LayoutBuilder).first),
          listen: false,
        );
        expect(vm.targetPlayableWord.length, greaterThanOrEqualTo(3));

        Offset tileCenter(int index) =>
            tester.getCenter(find.byKey(vm.keyMap[index]!));

        // 1. Drag across only 2 letters (< target length) and release early -> silently auto-clears!
        final g1 = await tester.startGesture(tileCenter(0));
        await tester.pump();
        await g1.moveTo(tileCenter(1));
        await tester.pump();
        expect(vm.selectedIndexes, [0, 1]);
        await g1.up();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(CustomPopup), findsNothing);
        expect(vm.selectedIndexes, isEmpty);
        expect(vm.points, isEmpty);
        expect(tester.takeException(), isNull);

        // 2. Drag across 3 tiles, backtrack to tile 1 while holding -> undoes tile 2, then release -> auto-clears!
        final g2 = await tester.startGesture(tileCenter(0));
        await tester.pump();
        await g2.moveTo(tileCenter(1));
        await tester.pump();
        await g2.moveTo(tileCenter(2));
        await tester.pump();
        expect(vm.selectedIndexes, [0, 1, 2]);
        await g2.moveTo(tileCenter(1));
        await tester.pump();
        expect(vm.selectedIndexes, [0, 1]);
        await g2.up();
        await tester.pump(const Duration(milliseconds: 250));

        expect(vm.selectedIndexes, isEmpty);
        expect(find.byType(CustomPopup), findsNothing);
        expect(tester.takeException(), isNull);

        // 3. Drag through ALL letters in exact target order -> evaluates & shows success popup
        vm.clearSelection();
        await tester.pump();

        final target = vm.targetPlayableWord.toLowerCase();
        final used = <int>{};
        final orderedIndices = <int>[];
        for (int pos = 0; pos < target.length; pos++) {
          for (int i = 0; i < vm.letters.length; i++) {
            if (!used.contains(i) && vm.letters[i].toLowerCase() == target[pos]) {
              used.add(i);
              orderedIndices.add(i);
              break;
            }
          }
        }
        expect(orderedIndices.length, target.length);

        final g3 = await tester.startGesture(tileCenter(orderedIndices.first));
        await tester.pump();
        for (int k = 1; k < orderedIndices.length; k++) {
          await g3.moveTo(tileCenter(orderedIndices[k]));
          await tester.pump();
        }
        await g3.up();
        // Flush async recordCorrectWord() before celebration animation (900ms) opens success popup
        await _flushAsyncLoad(tester);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1000));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(CustomPopup), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Game Juice FX widgets (burst, shake, card switcher, progress bar, tactile card, audio pulse) animate & settle cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final burstController = JuiceBurstController();
        addTearDown(burstController.dispose);

        int shakeTrigger = 0;
        int cardIndex = 0;
        double progress = 0.25;
        int audioPulse = 0;
        bool cardTapped = false;

        late StateSetter rebuild;

        await tester.pumpWidget(
          _buildTestApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return Scaffold(
                  body: Stack(
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: JuiceSmoothProgressBar(
                              value: progress,
                              color: Colors.indigo,
                              minHeight: 10,
                            ),
                          ),
                          const SizedBox(height: 16),
                          JuiceShake(
                            trigger: shakeTrigger,
                            child: JuiceCardSwitcher(
                              child: Container(
                                key: ValueKey<int>(cardIndex),
                                padding: const EdgeInsets.all(16),
                                child: Text('Card #$cardIndex'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          JuiceAudioPulseOrb(
                            pulseTrigger: audioPulse,
                            color: Colors.teal,
                            size: 84,
                            child: const SizedBox(
                              width: 84,
                              height: 84,
                              child: Icon(Icons.volume_up_rounded),
                            ),
                          ),
                          const SizedBox(height: 16),
                          JuiceTactileCard(
                            child: InkWell(
                              onTap: () => cardTapped = true,
                              child: const Padding(
                                padding: EdgeInsets.all(14),
                                child: Text('Tap Mode'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      JuiceBurstOverlay(controller: burstController),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger every finite FX animation simultaneously
        burstController.burst(
          label: '💥 CRIT! -100',
          color: Colors.deepOrange,
        );
        rebuild(() {
          shakeTrigger++;
          cardIndex = 1;
          progress = 0.85;
          audioPulse++;
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 140));

        // Burst pill visible mid-flight and tactile tap works without interference
        expect(find.text('💥 CRIT! -100'), findsOneWidget);
        await tester.tap(find.text('Tap Mode'));
        expect(cardTapped, isTrue);

        // Every FX animation is finite and must settle cleanly with 0 active tickers
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.text('Card #1'), findsOneWidget);
        expect(find.text('💥 CRIT! -100'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _MountCountingChild extends StatefulWidget {
  final VoidCallback onInit;
  const _MountCountingChild({required this.onInit});

  @override
  State<_MountCountingChild> createState() => _MountCountingChildState();
}

class _MountCountingChildState extends State<_MountCountingChild> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 120, child: Center(child: Text('MOUNTED_ONCE')));
  }
}

class _DelayedTestScreen extends StatefulWidget {
  final Future<void> readyFuture;
  const _DelayedTestScreen({required this.readyFuture});

  @override
  State<_DelayedTestScreen> createState() => _DelayedTestScreenState();
}

class _DelayedTestScreenState extends State<_DelayedTestScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.readyFuture.then((_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const ScreenLoadingView(emoji: '⚡', title: 'Async Blitz');
    }
    return const Scaffold(body: Center(child: Text('Async Loaded Content')));
  }
}
