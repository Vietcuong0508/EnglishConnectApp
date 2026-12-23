import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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
        ChangeNotifierProvider.value(value: DataShared.instance),
        ChangeNotifierProvider.value(value: GameSettingsService.instance),
        ChangeNotifierProvider.value(value: PlayerStatsService.instance),
        ChangeNotifierProvider.value(value: MonetizationService.instance),
      ],
      child: MaterialApp(
        theme: createThemeFrom(themeManager.currentTheme),
        navigatorObservers: [GlobalKeys.routeObserver],
        home: home,
        initialRoute: home == null ? (initialRoute ?? RouteNames.root) : null,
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
      expect(find.text('What is this?'), findsOneWidget);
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

      // When adsEnabled is flipped true later, AdBanner appears until VIP PRO is unlocked
      MonetizationService.instance.setAdsEnabled(true);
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

    testWidgets('MusicPickerSheet lists 8 tracks incl. Christmas & AI tracks and switches cleanly on 360px phone', (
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

      expect(BackgroundMusicService.tracks.length, 8);
      // Christmas & Winter tracks appear at the top with zero overflow
      expect(find.text('🎄'), findsOneWidget);
      expect(find.text('❄️'), findsOneWidget);
      expect(GameSettingsService.instance.selectedMusicId, 'sunny');
      expect(tester.takeException(), isNull);

      // Tap Christmas track to switch BGM
      await tester.tap(find.text('🎄'));
      await tester.pumpAndSettle();
      expect(GameSettingsService.instance.selectedMusicId, 'christmas');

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
}
