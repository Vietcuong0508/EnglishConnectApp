import 'package:english_connect/core/enums/word_difficulty.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'ui/ui.dart';

class RouteNames {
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

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Object? arguments = settings.arguments;
    switch (settings.name) {
      case RouteNames.tabbarView:
        return CupertinoPageRoute(builder: (_) => const AppTabbarScreen());
      case RouteNames.homeView:
        return CupertinoPageRoute(builder: (_) => const HomeScreen());
      case RouteNames.gameView:
        return CupertinoPageRoute(
          builder:
              (_) => GameScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.gameModesView:
        return CupertinoPageRoute(builder: (_) => const GameModesScreen());
      case RouteNames.speedBlitzView:
        return CupertinoPageRoute(
          builder:
              (_) => SpeedBlitzScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.listeningView:
        return CupertinoPageRoute(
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
        return CupertinoPageRoute(
          builder:
              (_) => WordGuessScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
                dailyMode: dailyMode,
              ),
        );
      case RouteNames.matchPairsView:
        return CupertinoPageRoute(
          builder:
              (_) => MatchPairsScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.pkArenaView:
        return CupertinoPageRoute(
          builder:
              (_) => PkArenaScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.speakPictureView:
        return CupertinoPageRoute(
          builder:
              (_) => SpeakPictureScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.wordSearchView:
        return CupertinoPageRoute(
          builder:
              (_) => WordSearchScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.sentenceBuilderView:
        return CupertinoPageRoute(
          builder:
              (_) => SentenceBuilderScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.bossRushView:
        return CupertinoPageRoute(
          builder:
              (_) => BossRushScreen(
                topicName: _extractTopicName(arguments),
                difficulty: _extractDifficulty(arguments),
              ),
        );
      case RouteNames.leaderboardView:
        return CupertinoPageRoute(builder: (_) => const LeaderboardScreen());
      case RouteNames.shopView:
        return CupertinoPageRoute(builder: (_) => const ShopScreen());
      case RouteNames.settingsView:
        return CupertinoPageRoute(builder: (_) => const SettingsScreen());
      case RouteNames.profileView:
        return CupertinoPageRoute(builder: (_) => const ProfileScreen());
      case RouteNames.topicView:
        return CupertinoPageRoute(builder: (_) => const TopicScreen());
      default:
        return CupertinoPageRoute(
          builder:
              (_) => Scaffold(
                body: Center(
                  child: Text('No route defined for ${settings.name}.'),
                ),
              ),
        );
    }
  }
}
