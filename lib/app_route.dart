import 'package:english_connect/core/enums/word_difficulty.dart';
import 'package:flutter/material.dart';

import 'ui/ui.dart';

class RouteNames {
  static const root = "/";
  static const splashView = "/splash";
  static const onboardingView = "/onboarding";
  static const tabbarView = "/tabbar";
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
  static const sentenceBuilderView = "/sentence-builder";
  static const bossRushView = "/boss-rush";
  static const leaderboardView = "/leaderboard";
  static const shopView = "/shop";
  static const settingsView = "/settings";
  static const profileView = "/profile";
  static const topicView = "/topic";
}

class AppRouter {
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

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Object? arguments = settings.arguments;
    switch (settings.name) {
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
      case RouteNames.tabbarView:
        return _buildRoute(settings, (_) => const AppTabbarScreen());
      case RouteNames.gameView:
        return _buildRoute(
          settings,
          (_) => GameScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.gameModesView:
        return _buildRoute(settings, (_) => const GameModesScreen());
      case RouteNames.speedBlitzView:
        return _buildRoute(
          settings,
          (_) => SpeedBlitzScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.listeningView:
        return _buildRoute(
          settings,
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
        return _buildRoute(
          settings,
          (_) => WordGuessScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
            dailyMode: dailyMode,
          ),
        );
      case RouteNames.matchPairsView:
        return _buildRoute(
          settings,
          (_) => MatchPairsScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.pkArenaView:
        return _buildRoute(
          settings,
          (_) => PkArenaScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.speakPictureView:
        return _buildRoute(
          settings,
          (_) => SpeakPictureScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.wordSearchView:
        return _buildRoute(
          settings,
          (_) => WordSearchScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.sentenceBuilderView:
        return _buildRoute(
          settings,
          (_) => SentenceBuilderScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.bossRushView:
        return _buildRoute(
          settings,
          (_) => BossRushScreen(
            topicName: _extractTopicName(arguments),
            difficulty: _extractDifficulty(arguments),
          ),
        );
      case RouteNames.leaderboardView:
        return _buildRoute(settings, (_) => const LeaderboardScreen());
      case RouteNames.shopView:
        return _buildRoute(settings, (_) => const ShopScreen());
      case RouteNames.settingsView:
        return _buildRoute(settings, (_) => const SettingsScreen());
      case RouteNames.profileView:
        return _buildRoute(settings, (_) => const ProfileScreen());
      case RouteNames.topicView:
        return _buildRoute(settings, (_) => const TopicScreen());
      default:
        // Gracefully recover to HomeScreen instead of showing a dead-end error page.
        return _buildRoute(settings, (_) => const HomeScreen());
    }
  }
}
