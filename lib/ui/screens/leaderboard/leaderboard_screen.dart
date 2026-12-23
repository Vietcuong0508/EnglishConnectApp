import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/ad_banner_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Multi-category Leaderboard (Overall XP, PK Trophies, 60s Blitz, Mastered Words)
/// backed by the Online-Ready [LeaderboardService] repository.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<LeaderboardCategory> _categories = [
    LeaderboardCategory.overallXp,
    LeaderboardCategory.pkArena,
    LeaderboardCategory.speedBlitz,
    LeaderboardCategory.vocabularyMastery,
  ];

  final Map<LeaderboardCategory, List<LeaderboardEntry>> _rankings = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    PlayerStatsService.instance.addListener(_refreshAll);
    MonetizationService.instance.addListener(_refreshAll);
    _refreshAll();
  }

  @override
  void dispose() {
    PlayerStatsService.instance.removeListener(_refreshAll);
    MonetizationService.instance.removeListener(_refreshAll);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    final results = await Future.wait(
      _categories.map(
        (cat) => LeaderboardService.instance.getRankings(cat),
      ),
    );
    if (!mounted) return;
    setState(() {
      for (int i = 0; i < _categories.length; i++) {
        _rankings[_categories[i]] = results[i];
      }
      _isLoading = false;
    });
  }

  String _unitFor(LeaderboardCategory cat) {
    switch (cat) {
      case LeaderboardCategory.overallXp:
        return Strings.xp;
      case LeaderboardCategory.pkArena:
        return '🏆';
      case LeaderboardCategory.speedBlitz:
        return 'pts';
      case LeaderboardCategory.vocabularyMastery:
        return Strings.wordsCount;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: theme.backgroundGradient),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            centerTitle: true,
            title: Text(Strings.leaderboard),
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.center,
              indicatorColor: theme.iconColor,
              labelColor: theme.textColor,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: [
                Tab(text: '✨ ${Strings.lbTabXp}'),
                Tab(text: '⚔️ ${Strings.lbTabPk}'),
                Tab(text: '⚡ ${Strings.lbTabBlitz}'),
                Tab(text: '📚 ${Strings.lbTabMastery}'),
              ],
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.cardColor.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_done_rounded,
                          size: 16,
                          color: theme.iconColor,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            Strings.lbOnlineNote,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: theme.textColor.withValues(alpha: 0.78),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children:
                        _categories
                            .map((cat) => _buildCategoryTab(cat, theme))
                            .toList(),
                  ),
                ),
                const AdBannerPlaceholder(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTab(LeaderboardCategory category, ThemeColors theme) {
    final unit = _unitFor(category);
    final entries = _rankings[category];
    if (_isLoading || entries == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final myRank = entries.indexWhere((e) => e.isCurrentUser) + 1;
    final myEntry = myRank > 0 ? entries[myRank - 1] : null;
    final topThree = entries.take(3).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                children: [
                      if (topThree.length >= 3)
                        _buildPodium(topThree, unit, theme),
                      const SizedBox(height: 14),
                      ...List.generate(entries.length, (i) {
                        final item = entries[i];
                        final rank = i + 1;
                        return _buildRankRow(rank, item, unit, theme);
                      }),
                    ],
                  ),
                ),
                if (myEntry != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.iconColor,
                          theme.primaryColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(
                          '#$myRank',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          myEntry.avatarEmoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${Strings.lbYourRank}: ${myEntry.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Text(
                          '${myEntry.score} $unit',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
  }

  Widget _buildPodium(
    List<LeaderboardEntry> top3,
    String unit,
    ThemeColors theme,
  ) {
    // Visual order: #2 (left), #1 (center tall), #3 (right)
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _podiumSlot(
            top3[1],
            2,
            '🥈',
            106,
            Colors.blueGrey.shade400,
            unit,
            theme,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _podiumSlot(
            top3[0],
            1,
            '🥇',
            130,
            Colors.amber.shade700,
            unit,
            theme,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _podiumSlot(
            top3[2],
            3,
            '🥉',
            96,
            Colors.brown.shade400,
            unit,
            theme,
          ),
        ),
      ],
    );
  }

  Widget _podiumSlot(
    LeaderboardEntry entry,
    int rank,
    String medal,
    double height,
    Color color,
    String unit,
    ThemeColors theme,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.topRight,
          children: [
            CircleAvatar(
              radius: rank == 1 ? 26 : 22,
              backgroundColor: color.withValues(alpha: 0.22),
              child: Text(
                entry.avatarEmoji,
                style: TextStyle(fontSize: rank == 1 ? 26 : 21),
              ),
            ),
            if (entry.isPro)
              const Text('👑', style: TextStyle(fontSize: 13)),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12.5,
            color: theme.textColor,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: height,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: theme.cardColor.withValues(alpha: 0.94),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            border: Border.all(
              color:
                  entry.isCurrentUser
                      ? theme.iconColor
                      : color.withValues(alpha: 0.65),
              width: entry.isCurrentUser ? 2.4 : 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(medal, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${entry.score}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ),
              Text(
                unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  color: theme.textColor.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRankRow(
    int rank,
    LeaderboardEntry entry,
    String unit,
    ThemeColors theme,
  ) {
    final medal = switch (rank) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '#$rank',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color:
            entry.isCurrentUser
                ? theme.iconColor.withValues(alpha: 0.14)
                : theme.cardColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              entry.isCurrentUser
                  ? theme.iconColor
                  : theme.borderColor.withValues(alpha: 0.3),
          width: entry.isCurrentUser ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              medal,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: rank <= 3 ? 19 : 13.5,
                fontWeight: FontWeight.bold,
                color: theme.textColor,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(entry.avatarEmoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                          color: theme.textColor,
                        ),
                      ),
                    ),
                    if (entry.isPro) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'PRO',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  entry.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: theme.textColor.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 108),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${entry.score} $unit',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: theme.iconColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
