import 'package:english_connect/core/services/monetization_service.dart';
import 'package:english_connect/core/services/player_stats_service.dart';

enum LeaderboardCategory {
  overallXp,
  pkArena,
  speedBlitz,
  vocabularyMastery,
}

class LeaderboardEntry {
  final String id;
  final String name;
  final String avatarEmoji;
  final int score;
  final int level;
  final bool isPro;
  final bool isCurrentUser;
  final String subtitle;

  const LeaderboardEntry({
    required this.id,
    required this.name,
    required this.avatarEmoji,
    required this.score,
    required this.level,
    this.isPro = false,
    this.isCurrentUser = false,
    this.subtitle = '',
  });
}

/// Abstract repository ready to swap in Firestore / Cloud Functions backend
/// when launching live multiplayer & global rankings.
abstract class LeaderboardRepository {
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    LeaderboardCategory category,
  );
}

/// Local + simulated competitive leaderboard repository that ranks the real player
/// dynamically against tiered community rivals until an online backend is enabled.
class LocalLeaderboardRepository implements LeaderboardRepository {
  static const List<({
    String id,
    String name,
    String avatar,
    int xp,
    int pkTrophies,
    int blitzScore,
    int mastered,
    bool isPro,
  })>
  _rivals = [
    (
      id: 'bot_1',
      name: 'Minh Anh',
      avatar: '🦉',
      xp: 1850,
      pkTrophies: 640,
      blitzScore: 340,
      mastered: 145,
      isPro: true,
    ),
    (
      id: 'bot_2',
      name: 'Alex Chen',
      avatar: '🚀',
      xp: 1420,
      pkTrophies: 520,
      blitzScore: 295,
      mastered: 112,
      isPro: true,
    ),
    (
      id: 'bot_3',
      name: 'Hoàng Nam',
      avatar: '🦁',
      xp: 1080,
      pkTrophies: 410,
      blitzScore: 250,
      mastered: 88,
      isPro: false,
    ),
    (
      id: 'bot_4',
      name: 'Linh Chi',
      avatar: '🦄',
      xp: 790,
      pkTrophies: 320,
      blitzScore: 210,
      mastered: 64,
      isPro: true,
    ),
    (
      id: 'bot_5',
      name: 'Tuấn Kiệt',
      avatar: '🦊',
      xp: 560,
      pkTrophies: 245,
      blitzScore: 175,
      mastered: 46,
      isPro: false,
    ),
    (
      id: 'bot_6',
      name: 'Hana Pham',
      avatar: '🐼',
      xp: 380,
      pkTrophies: 170,
      blitzScore: 140,
      mastered: 31,
      isPro: false,
    ),
    (
      id: 'bot_7',
      name: 'Đức Huy',
      avatar: '🐨',
      xp: 220,
      pkTrophies: 110,
      blitzScore: 95,
      mastered: 19,
      isPro: false,
    ),
    (
      id: 'bot_8',
      name: 'Mai Phương',
      avatar: '🐸',
      xp: 90,
      pkTrophies: 55,
      blitzScore: 60,
      mastered: 9,
      isPro: false,
    ),
  ];

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    LeaderboardCategory category,
  ) async {
    final stats = PlayerStatsService.instance;
    final econ = MonetizationService.instance;

    int scoreForRival(dynamic r) {
      switch (category) {
        case LeaderboardCategory.overallXp:
          return r.xp as int;
        case LeaderboardCategory.pkArena:
          return r.pkTrophies as int;
        case LeaderboardCategory.speedBlitz:
          return r.blitzScore as int;
        case LeaderboardCategory.vocabularyMastery:
          return r.mastered as int;
      }
    }

    int userScore() {
      switch (category) {
        case LeaderboardCategory.overallXp:
          return stats.totalXp;
        case LeaderboardCategory.pkArena:
          return stats.pkTrophies;
        case LeaderboardCategory.speedBlitz:
          return stats.bestBlitzScore;
        case LeaderboardCategory.vocabularyMastery:
          return stats.masteredWords.length;
      }
    }

    final entries = <LeaderboardEntry>[
      for (final r in _rivals)
        LeaderboardEntry(
          id: r.id,
          name: r.name,
          avatarEmoji: r.avatar,
          score: scoreForRival(r),
          level: (r.xp ~/ PlayerStatsService.xpPerLevel) + 1,
          isPro: r.isPro,
          subtitle: 'LV ${(r.xp ~/ PlayerStatsService.xpPerLevel) + 1}',
        ),
      LeaderboardEntry(
        id: 'current_user',
        name: stats.playerName,
        avatarEmoji: stats.avatarEmoji,
        score: userScore(),
        level: stats.level,
        isPro: econ.isPro,
        isCurrentUser: true,
        subtitle: 'LV ${stats.level}',
      ),
    ];

    entries.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      if (a.isCurrentUser) return -1;
      if (b.isCurrentUser) return 1;
      return a.name.compareTo(b.name);
    });

    return entries;
  }
}

class LeaderboardService {
  LeaderboardService._internal();
  static final LeaderboardService instance = LeaderboardService._internal();

  LeaderboardRepository repository = LocalLeaderboardRepository();

  Future<List<LeaderboardEntry>> getRankings(LeaderboardCategory category) {
    return repository.fetchLeaderboard(category);
  }
}
