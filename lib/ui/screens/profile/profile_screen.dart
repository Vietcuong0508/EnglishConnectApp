import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final stats = context.watch<PlayerStatsService>();
    final econ = context.watch<MonetizationService>();

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: theme.backgroundGradient),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(Strings.profile),
            actions: [
              IconButton(
                tooltip: Strings.editProfile,
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => _showEditProfileDialog(context, stats, theme),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    _buildHeaderCard(context, stats, econ, theme),
                    const SizedBox(height: 16),
                    _buildSectionTitle(Strings.stats, theme),
                    const SizedBox(height: 10),
                    _buildStatsGrid(stats, econ, theme),
                    const SizedBox(height: 20),
                    _buildSectionTitle(Strings.achievements, theme),
                    const SizedBox(height: 10),
                    ...stats.achievements.map(
                      (ach) => _buildAchievementTile(ach, theme),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        side: BorderSide(
                          color: Colors.red.shade400,
                          width: 1.5,
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.7),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: Text(
                        Strings.resetProgress,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => _confirmReset(context, stats),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, ThemeColors theme) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: theme.textColor,
      ),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    PlayerStatsService stats,
    MonetizationService econ,
    ThemeColors theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.borderColor.withValues(alpha: 0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _showEditProfileDialog(context, stats, theme),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.borderColor, width: 2.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    stats.avatarEmoji,
                    style: const TextStyle(fontSize: 36),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            stats.playerName,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: theme.textColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (econ.isPro) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade700,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              '👑 PRO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.buttonColor.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            stats.rankKey.tr(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.textColor,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '⚔️ ${stats.pkLeagueKey.tr()}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.purple.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      'LV ${stats.level}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${stats.totalXp} ${Strings.xp}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${Strings.level} ${stats.level}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.textColor,
                ),
              ),
              Text(
                '${stats.currentLevelXp} / ${PlayerStatsService.xpPerLevel} ${Strings.xp}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.textColor.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: stats.levelProgress,
              backgroundColor: theme.iconColor.withValues(alpha: 0.18),
              valueColor: AlwaysStoppedAnimation<Color>(theme.iconColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(
    PlayerStatsService stats,
    MonetizationService econ,
    ThemeColors theme,
  ) {
    final items = [
      (
        icon: Icons.emoji_events_rounded,
        label: Strings.pkTrophies,
        value: '🏆 ${stats.pkTrophies}',
        color: Colors.purple.shade700,
      ),
      (
        icon: Icons.monetization_on_rounded,
        label: Strings.coins,
        value: '🪙 ${econ.coins}',
        color: Colors.amber.shade800,
      ),
      (
        icon: Icons.school_rounded,
        label: Strings.wordsMastered,
        value: '${stats.masteredWords.length}',
        color: Colors.indigo,
      ),
      (
        icon: Icons.check_circle_rounded,
        label: Strings.wordsSolved,
        value: '${stats.wordsSolved}',
        color: Colors.green.shade700,
      ),
      (
        icon: Icons.local_fire_department_rounded,
        label: Strings.bestStreak,
        value: '${stats.bestStreak}',
        color: Colors.deepOrange,
      ),
      (
        icon: Icons.track_changes_rounded,
        label: Strings.accuracy,
        value: '${stats.accuracy.toStringAsFixed(0)}%',
        color: Colors.teal.shade700,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 76,
      ),
      itemBuilder: (_, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.cardColor.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withValues(alpha: 0.25),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: theme.textColor,
                      ),
                    ),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textColor.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAchievementTile(AchievementItem ach, ThemeColors theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:
            ach.unlocked
                ? theme.cardColor.withValues(alpha: 0.96)
                : theme.cardColor.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              ach.unlocked
                  ? theme.borderColor.withValues(alpha: 0.7)
                  : Colors.black12,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color:
                  ach.unlocked
                      ? theme.primaryColor.withValues(alpha: 0.25)
                      : Colors.grey.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Opacity(
              opacity: ach.unlocked ? 1.0 : 0.4,
              child: Text(ach.emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ach.titleKey.tr(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: theme.textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ach.descriptionKey.tr(),
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textColor.withValues(alpha: 0.72),
                  ),
                ),
                if (!ach.unlocked) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: ach.progress,
                      backgroundColor: Colors.black12,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.iconColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            ach.unlocked ? Icons.verified_rounded : Icons.lock_outline_rounded,
            color: ach.unlocked ? Colors.green.shade600 : Colors.grey,
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(
    BuildContext context,
    PlayerStatsService stats,
    ThemeColors theme,
  ) {
    final controller = TextEditingController(text: stats.playerName);
    int selectedAvatar = stats.avatarIndex;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (_, setModalState) {
            return AlertDialog(
              backgroundColor: theme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(Strings.editProfile),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: controller,
                      maxLength: PlayerStatsService.maxPlayerNameLength,
                      decoration: InputDecoration(
                        labelText: Strings.playerName,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      Strings.chooseAvatar,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.textColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: List.generate(
                        PlayerStatsService.availableAvatars.length,
                        (index) {
                          final isSelected = selectedAvatar == index;
                          return GestureDetector(
                            onTap: () {
                              setModalState(() => selectedAvatar = index);
                            },
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color:
                                    isSelected
                                        ? theme.primaryColor.withValues(
                                          alpha: 0.35,
                                        )
                                        : Colors.white.withValues(alpha: 0.7),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      isSelected
                                          ? theme.borderColor
                                          : Colors.black12,
                                  width: isSelected ? 2.5 : 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                PlayerStatsService.availableAvatars[index],
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(Strings.cancel),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.buttonColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    await stats.updateProfile(
                      name: controller.text,
                      avatarIndex: selectedAvatar,
                    );
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  },
                  child: Text(Strings.save),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(controller.dispose);
  }

  void _confirmReset(BuildContext context, PlayerStatsService stats) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(Strings.resetProgress),
          content: Text(Strings.resetProgressConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(Strings.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await stats.resetStats();
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(Strings.progressResetDone)),
                  );
                }
              },
              child: Text(Strings.delete),
            ),
          ],
        );
      },
    );
  }
}
