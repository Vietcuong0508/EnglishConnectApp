import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';

import 'ui/ui.dart';

class RouteNames {
  static const root = "/";
  static const splashView = "/splash";
  static const onboardingView = "/onboarding";
  static const homeView = "/home";
  static const gameView = "/game";
  static const gameModesView = "/modes";
  static const speedBlitzView = "/speed-blitz";
  static const listeningView = "/listening";
  static const wordleView = "/wordle";
  static const matchPairsView = "/match-pairs";
  static const pkArenaView = "/pk-arena";
  static const speakPictureView = "/speak-picture";
  static const wordSearchView = "/word-search";
  static const keywordChainView = "/keyword-chain";
  static const sentenceBuilderView = "/sentence-builder";
  static const bossRushView = "/boss-rush";
  static const leaderboardView = "/leaderboard";
  static const shopView = "/shop";
  static const settingsView = "/settings";
  static const profileView = "/profile";
  static const topicView = "/topic";
}

class AppRouter {
  /// Strips query parameters and fragments (such as Messenger's `?fbclid=...`
  /// or Zalo's `?zarsrc=...`) and normalizes empty/index web paths to `/`.
  static String normalizeRoutePath(String? rawName) {
    if (rawName == null || rawName.trim().isEmpty) {
      return RouteNames.root;
    }
    final parsed = Uri.tryParse(rawName.trim());
    var path = parsed?.path ?? rawName.trim();
    if (path.isEmpty ||
        path == '/' ||
        path == '/index.html' ||
        path == '/EnglishConnectApp' ||
        path == '/EnglishConnectApp/') {
      return RouteNames.root;
    }
    if (path.startsWith('/EnglishConnectApp/')) {
      path = path.substring('/EnglishConnectApp'.length);
    }
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return path.isEmpty ? RouteNames.root : path;
  }

  /// Always generates a SINGLE initial route so third-party in-app browsers
  /// appending query params (e.g. `/?fbclid=...` or `/?zarsrc=...`) NEVER cause
  /// Flutter's default multi-segment route generator to stack [HomeScreen] on
  /// top of [SplashScreen]. Any unrecognized cold-start path boots cleanly into
  /// [SplashScreen].
  static List<Route<dynamic>> onGenerateInitialRoutes(String initialRouteName) {
    final normalized = normalizeRoutePath(initialRouteName);
    final isKnownExplicitRoute =
        normalized == RouteNames.onboardingView ||
        normalized == RouteNames.homeView ||
        normalized == RouteNames.gameView ||
        normalized == RouteNames.gameModesView ||
        normalized == RouteNames.speedBlitzView ||
        normalized == RouteNames.listeningView ||
        normalized == RouteNames.wordleView ||
        normalized == RouteNames.matchPairsView ||
        normalized == RouteNames.pkArenaView ||
        normalized == RouteNames.speakPictureView ||
        normalized == RouteNames.wordSearchView ||
        normalized == RouteNames.keywordChainView ||
        normalized == RouteNames.sentenceBuilderView ||
        normalized == RouteNames.bossRushView ||
        normalized == RouteNames.leaderboardView ||
        normalized == RouteNames.shopView ||
        normalized == RouteNames.settingsView ||
        normalized == RouteNames.profileView ||
        normalized == RouteNames.topicView;

    final targetName = isKnownExplicitRoute ? normalized : RouteNames.root;
    final route =
        onGenerateRoute(RouteSettings(name: targetName)) ??
        _buildRoute(
          const RouteSettings(name: RouteNames.root),
          (_) => const SplashScreen(),
        );
    return <Route<dynamic>>[route];
  }

  static String? _extractTopicName(Object? arguments) {
    if (arguments is Map && arguments['topicName'] is String) {
      return arguments['topicName'] as String;
    }
    return null;
  }

  static WordDifficulty? _extractDifficulty(Object? arguments) {
    if (arguments is! Map) return null;
    final raw = arguments['difficulty'];
    if (raw is WordDifficulty) return raw;
    if (raw is String && raw.trim().isNotEmpty) {
      return WordDifficultyExt.fromKey(raw);
    }
    return null;
  }

  /// Uses lightweight MaterialPageRoute (instead of CupertinoPageRoute) to:
  /// 1) Prevent iOS/Web edge swipe-back from stealing drag gestures in GameScreen / WordSearch.
  /// 2) Avoid heavy parallax blur/shadow compositing lag on mobile web browsers.
  static PageRoute<dynamic> _buildRoute(
    RouteSettings settings,
    WidgetBuilder builder,
  ) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: builder,
    );
  }

  /// Wraps a pushed route in [SmoothRouteShell] so the route push animation runs
  /// at a locked 60fps showing a lightweight Loading Screen, and only mounts heavy
  /// glass/game widgets once the transition finishes.
  static PageRoute<dynamic> _buildSmoothRoute(
    RouteSettings settings, {
    required String emoji,
    required String Function() titleBuilder,
    required WidgetBuilder builder,
  }) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder:
          (_) => SmoothRouteShell(
            emoji: emoji,
            titleBuilder: titleBuilder,
            builder: builder,
          ),
    );
  }

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Object? arguments = settings.arguments;
    final routePath = normalizeRoutePath(settings.name);
    switch (routePath) {
      case RouteNames.root:
      case RouteNames.splashView:
        return _buildRoute(settings, (_) => const SplashScreen());
      case RouteNames.onboardingView:
        final bool isReplay =
            arguments is Map && arguments['isReplay'] is bool
                ? arguments['isReplay'] as bool
                : false;
        return PageRouteBuilder<dynamic>(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (_, __, ___) => OnboardingScreen(isReplay: isReplay),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        );
      case RouteNames.homeView:
        return PageRouteBuilder<dynamic>(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        );
      case RouteNames.gameView:
        return _buildSmoothRoute(
          settings,
          emoji: '🎯',
          titleBuilder: () => Strings.modeClassicTitle,
          builder:
              (_) => GameScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.gameModesView:
        return _buildSmoothRoute(
          settings,
          emoji: '🧭',
          titleBuilder: () => Strings.gameModes,
          builder: (_) => const GameModesScreen(),
        );
      case RouteNames.speedBlitzView:
        return _buildSmoothRoute(
          settings,
          emoji: '⚡',
          titleBuilder: () => Strings.modeBlitzTitle,
          builder:
              (_) => SpeedBlitzScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.listeningView:
        return _buildSmoothRoute(
          settings,
          emoji: '🎧',
          titleBuilder: () => Strings.modeListeningTitle,
          builder:
              (_) => ListeningQuizScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.wordleView:
        final bool dailyMode =
            arguments is Map && arguments['dailyMode'] is bool
                ? arguments['dailyMode'] as bool
                : false;
        return _buildSmoothRoute(
          settings,
          emoji: '🧩',
          titleBuilder: () => Strings.modeWordleTitle,
          builder:
              (_) => WordGuessScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
                dailyMode: dailyMode,
              ),
        );
      case RouteNames.matchPairsView:
        return _buildSmoothRoute(
          settings,
          emoji: '🃏',
          titleBuilder: () => Strings.modeMatchTitle,
          builder:
              (_) => MatchPairsScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.pkArenaView:
        return _buildSmoothRoute(
          settings,
          emoji: '⚔️',
          titleBuilder: () => Strings.modePkTitle,
          builder:
              (_) => PkArenaScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.speakPictureView:
        return _buildSmoothRoute(
          settings,
          emoji: '🎙️',
          titleBuilder: () => Strings.modeSpeakTitle,
          builder:
              (_) => SpeakPictureScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.wordSearchView:
        return _buildSmoothRoute(
          settings,
          emoji: '🔍',
          titleBuilder: () => Strings.modeWordSearchTitle,
          builder:
              (_) => WordSearchScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.keywordChainView:
        return _buildSmoothRoute(
          settings,
          emoji: '🔑',
          titleBuilder: () => Strings.modeKeywordChainTitle,
          builder:
              (_) => KeywordChainScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.sentenceBuilderView:
        return _buildSmoothRoute(
          settings,
          emoji: '✍️',
          titleBuilder: () => Strings.modeSentenceTitle,
          builder:
              (_) => SentenceBuilderScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.bossRushView:
        return _buildSmoothRoute(
          settings,
          emoji: '🐉',
          titleBuilder: () => Strings.modeBossTitle,
          builder:
              (_) => BossRushScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.leaderboardView:
        return _buildSmoothRoute(
          settings,
          emoji: '🏆',
          titleBuilder: () => Strings.leaderboard,
          builder: (_) => const LeaderboardScreen(),
        );
      case RouteNames.shopView:
        return _buildSmoothRoute(
          settings,
          emoji: '🛍️',
          titleBuilder: () => Strings.shop,
          builder: (_) => const ShopScreen(),
        );
      case RouteNames.settingsView:
        return _buildSmoothRoute(
          settings,
          emoji: '⚙️',
          titleBuilder: () => Strings.settingsTab,
          builder: (_) => const SettingsScreen(),
        );
      case RouteNames.profileView:
        return _buildSmoothRoute(
          settings,
          emoji: '👤',
          titleBuilder: () => Strings.profile,
          builder: (_) => const ProfileScreen(),
        );
      case RouteNames.topicView:
        return _buildSmoothRoute(
          settings,
          emoji: '📚',
          titleBuilder: () => Strings.topic,
          builder: (_) => const TopicScreen(),
        );
      default:
        // Gracefully recover to HomeScreen instead of showing a dead-end error page.
        return _buildRoute(settings, (_) => const HomeScreen());
    }
  }
}
