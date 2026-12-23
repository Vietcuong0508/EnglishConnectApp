import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Compact bottom sheet allowing players to toggle background music, adjust
/// volume, and instantly switch between the 4 built-in royalty-free tracks.
class MusicPickerSheet extends StatelessWidget {
  const MusicPickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const MusicPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final settings = context.watch<GameSettingsService>();
    final bgm = BackgroundMusicService.instance;
    final selectedId = settings.selectedMusicId;
    final musicEnabled = settings.musicEnabled;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: theme.borderColor.withValues(alpha: 0.45),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 42,
                    height: 4.5,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.textColor.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),

                  // Header + Master Toggle
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: theme.iconColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          musicEnabled
                              ? Icons.music_note_rounded
                              : Icons.music_off_rounded,
                          color: theme.iconColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Strings.musicPickerTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: theme.textColor,
                              ),
                            ),
                            Text(
                              Strings.backgroundMusicDesc,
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
                      Switch.adaptive(
                        value: musicEnabled,
                        activeTrackColor: theme.iconColor,
                        onChanged: (value) => bgm.setEnabled(value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 4 Royalty-Free Track Cards
                  ...BackgroundMusicService.tracks.map((track) {
                    final isSelected = musicEnabled && track.id == selectedId;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color:
                            isSelected
                                ? theme.iconColor.withValues(alpha: 0.16)
                                : theme.textColor.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => bgm.selectTrack(track.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color:
                                    isSelected
                                        ? theme.iconColor
                                        : theme.borderColor.withValues(
                                          alpha: 0.28,
                                        ),
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  track.emoji,
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        track.titleKey.tr(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: theme.textColor,
                                        ),
                                      ),
                                      Text(
                                        track.moodKey.tr(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme.textColor.withValues(
                                            alpha: 0.72,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isSelected
                                      ? Icons.graphic_eq_rounded
                                      : Icons.play_circle_outline_rounded,
                                  color:
                                      isSelected
                                          ? theme.iconColor
                                          : theme.textColor.withValues(
                                            alpha: 0.45,
                                          ),
                                  size: 24,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),

                  // Volume Slider
                  if (musicEnabled) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.volume_down_rounded,
                          size: 20,
                          color: theme.iconColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Slider(
                            value: settings.musicVolume,
                            min: 0.05,
                            max: 0.85,
                            activeColor: theme.iconColor,
                            onChanged: (v) => bgm.setVolume(v),
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            '${(settings.musicVolume / 0.85 * 100).round()}%',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.textColor.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
