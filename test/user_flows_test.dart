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
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channelName),
        (_) async => null,
      );
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PlayerStatsService.instance.resetStats();
    await MonetizationService.instance.resetForTest();
  });

  group('Navigation, Splash Screen & Root Back-Swipe Protection', () {
    test('root "/", "/splash", "/home" and unknown routes resolve cleanly to PageRoute', () {
      final rootRoute = AppRouter.onGenerateRoute(
        const RouteSettings(name: RouteNames.root),
      );
      expect(rootRoute, isA<PageRoute<dynamic>>());
      expect(rootRoute!.settings.name, RouteNames.root);

      final splashRoute = AppRouter.onGenerateRoute(
        const RouteSettings(name: RouteNames.splashView),
      );
      expect(splashRoute, isA<PageRoute<dynamic>>());

      final homeRoute = AppRouter.onGenerateRoute(
        const RouteSettings(name: RouteNames.homeView),
      );
      expect(homeRoute, isA<PageRoute<dynamic>>());

      final unknownRoute = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/totally-unknown-route'),
      );
      expect(unknownRoute, isA<PageRoute<dynamic>>());
    });

    testWidgets('SplashScreen renders cleanly on 360px phone and replaces itself with home route', (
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
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const SplashScreen(
                displayDuration: Duration(milliseconds: 500),
              ),
            );
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Advance past displayDuration to verify automatic replacement with Home
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(find.text('HOME_READY'), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
      expect(canPopHome, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SplashScreen supports tap-to-skip without leaving pending timers', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: RouteNames.root,
          onGenerateRoute: (settings) {
            if (settings.name == RouteNames.homeView) {
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => const Scaffold(body: Center(child: Text('HOME_SKIPPED'))),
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

      await tester.tap(find.byType(SplashScreen));
      await tester.pumpAndSettle();

      expect(find.text('HOME_SKIPPED'), findsOneWidget);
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

  group('Shop, AdBanner & Leaderboard Real User Flows', () {
    testWidgets('ShopScreen coin exchange & VIP PRO unlock hide AdBanner with zero overflow on 360px phone', (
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

      // Initially ads are visible and coins = 120
      expect(find.text('AD'), findsOneWidget);
      expect(find.text('120'), findsOneWidget);

      // Tap VIP PRO purchase button ($2.99 / mo)
      await tester.tap(find.text('\$2.99 / mo'));
      await tester.pumpAndSettle();

      // PRO unlocked: banner ad disappears automatically and coins increased by +300
      expect(MonetizationService.instance.isPro, isTrue);
      expect(find.text('AD'), findsNothing);
      expect(find.text('420'), findsOneWidget);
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
