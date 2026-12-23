import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Frosted Liquid Glass bottom sheet allowing players to toggle background music,
/// adjust volume, and instantly switch across all 8 royalty-free tracks
/// (including festive Christmas & AI-composed tracks).
class MusicPickerSheet extends StatelessWidget {
  const MusicPickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => SmoothSheetShell(
            emoji: '🎵',
            title: Strings.musicPickerTitle,
            maxWidth: 520,
            builder: (_) => const MusicPickerSheet(),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final settings = context.watch<GameSettingsService>();
    final bgm = BackgroundMusicService.instance;
    final selectedId = settings.selectedMusicId;
    final musicEnabled = settings.musicEnabled;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.78;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: maxSheetHeight,
          ),
          child: LiquidGlassSurface(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            borderRadius: 28,
            blurSigma: 18,
            tintColor: theme.cardColor,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 42,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: theme.textColor.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),

                // Header + Master Toggle + Close Button
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: theme.iconColor.withValues(alpha: 0.16),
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Strings.musicPickerTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: theme.textColor,
                            ),
                          ),
                          Text(
                            Strings.backgroundMusicDesc,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: theme.textColor.withValues(alpha: 0.76),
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
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: Strings.close,
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: theme.textColor.withValues(
                          alpha: 0.08,
                        ),
                        foregroundColor: theme.textColor,
                        minimumSize: const Size(38, 38),
                        padding: EdgeInsets.zero,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Scrollable 13 Royalty-Free & Holiday AI Track Cards
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: BackgroundMusicService.tracks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final track = BackgroundMusicService.tracks[index];
                      final isSelected = musicEnabled && track.id == selectedId;
                      final isFestive = track.holiday != null;
                      return Material(
                        color:
                            isSelected
                                ? theme.iconColor.withValues(alpha: 0.20)
                                : theme.cardColor.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => bgm.selectTrack(track.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color:
                                    isSelected
                                        ? theme.iconColor
                                        : isFestive
                                        ? Colors.orangeAccent.withValues(
                                          alpha: 0.42,
                                        )
                                        : Colors.white.withValues(alpha: 0.45),
                                width: isSelected ? 1.8 : 1.1,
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
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              track.titleKey.tr(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                color: theme.textColor,
                                              ),
                                            ),
                                          ),
                                          if (track.isAiComposed) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: (isFestive
                                                        ? Colors.deepOrange
                                                        : theme.iconColor)
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                'AI',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w900,
                                                  color:
                                                      isFestive
                                                          ? Colors
                                                              .deepOrange
                                                              .shade700
                                                          : theme.iconColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      Text(
                                        track.moodKey.tr(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme.textColor.withValues(
                                            alpha: 0.74,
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
                                            alpha: 0.50,
                                          ),
                                  size: 24,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Volume Slider
                if (musicEnabled) ...[
                  const SizedBox(height: 6),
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
                            color: theme.textColor.withValues(alpha: 0.84),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.iconColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: Text(
                      Strings.close,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
