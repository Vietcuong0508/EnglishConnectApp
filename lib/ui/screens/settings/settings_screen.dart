import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentTheme = context.watch<ThemeManager>().currentTheme;
    final settings = context.watch<GameSettingsService>();
    final isVietnamese = context.locale.languageCode == 'vi';

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: currentTheme.backgroundGradient),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(Strings.settingsTab),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
                  children: [
                    // Theme selector
                    CustomButton(
                      title: Strings.chooseTheme,
                      description: currentTheme.displayName(
                        isVietnamese: isVietnamese,
                      ),
                      onPressed: () => _showThemeSelection(context),
                      icon: Icons.color_lens_rounded,
                    ),

                    // Language switcher
                    _buildSettingsCard(
                      theme: currentTheme,
                      child: ListTile(
                        leading: Icon(
                          Icons.language_rounded,
                          color: currentTheme.iconColor,
                        ),
                        title: Text(
                          Strings.language,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: currentTheme.textColor,
                          ),
                        ),
                        trailing: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'vi', label: Text('VI')),
                            ButtonSegment(value: 'en', label: Text('EN')),
                          ],
                          selected: {isVietnamese ? 'vi' : 'en'},
                          onSelectionChanged: (selection) {
                            final code = selection.first;
                            context.setLocale(Locale(code));
                          },
                        ),
                      ),
                    ),

                    // Liquid Glass UI toggle
                    _buildSettingsCard(
                      theme: currentTheme,
                      child: SwitchListTile(
                        secondary: Icon(
                          Icons.auto_awesome_rounded,
                          color: currentTheme.iconColor,
                        ),
                        title: Text(
                          Strings.liquidGlass,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: currentTheme.textColor,
                          ),
                        ),
                        subtitle: Text(
                          Strings.liquidGlassDesc,
                          style: TextStyle(
                            fontSize: 12,
                            color: currentTheme.textColor.withValues(
                              alpha: 0.72,
                            ),
                          ),
                        ),
                        value: settings.liquidGlassEnabled,
                        onChanged: settings.setLiquidGlassEnabled,
                      ),
                    ),

                    // Seasonal & Holiday ambient effects picker
                    _buildSettingsCard(
                      theme: currentTheme,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.celebration_rounded,
                                  color: currentTheme.iconColor,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        Strings.holidayEffects,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15.5,
                                          color: currentTheme.textColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        Strings.holidayEffectsDesc,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: currentTheme.textColor
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  HolidayEffectMode.values.map((mode) {
                                    final selected =
                                        settings.holidayEffectMode == mode;
                                    return ChoiceChip(
                                      label: Text(
                                        '${mode.emoji} ${mode.label(isVietnamese: isVietnamese)}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight:
                                              selected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                          color:
                                              selected
                                                  ? Colors.white
                                                  : currentTheme.textColor,
                                        ),
                                      ),
                                      selected: selected,
                                      selectedColor: currentTheme.primaryColor,
                                      backgroundColor: currentTheme.cardColor
                                          .withValues(alpha: 0.55),
                                      checkmarkColor: Colors.white,
                                      onSelected:
                                          (_) => settings.setHolidayEffectMode(
                                            mode,
                                          ),
                                    );
                                  }).toList(),
                            ),
                            if (settings.holidayEffectMode.resolveEffective() !=
                                HolidayEffectMode.off) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final mode = settings.holidayEffectMode;
                                    final matchedTheme =
                                        ThemeManager.themeForHoliday(mode);
                                    final matchedTrack =
                                        BackgroundMusicService
                                            .recommendedTrackIdForHoliday(mode);
                                    if (matchedTheme != null) {
                                      await context
                                          .read<ThemeManager>()
                                          .setTheme(matchedTheme);
                                    }
                                    if (matchedTrack != null) {
                                      await BackgroundMusicService.instance
                                          .selectTrack(matchedTrack);
                                    }
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            Strings.holidayPackApplied,
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: currentTheme.iconColor,
                                    side: BorderSide(
                                      color: currentTheme.iconColor.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    Strings.applyHolidayPack,
                                    maxLines: 2,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Gameplay audio & haptic settings
                    _buildSettingsCard(
                      theme: currentTheme,
                      child: Column(
                        children: [
                          SwitchListTile(
                            secondary: Icon(
                              settings.musicEnabled
                                  ? Icons.music_note_rounded
                                  : Icons.music_off_rounded,
                              color: currentTheme.iconColor,
                            ),
                            title: Text(
                              Strings.backgroundMusic,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: currentTheme.textColor,
                              ),
                            ),
                            subtitle: Text(
                              Strings.backgroundMusicDesc,
                              style: TextStyle(
                                fontSize: 12,
                                color: currentTheme.textColor.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                            value: settings.musicEnabled,
                            onChanged:
                                BackgroundMusicService.instance.setEnabled,
                          ),
                          ListTile(
                            dense: true,
                            leading: const SizedBox(width: 24),
                            title: Text(
                              Strings.musicPickerTitle,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                                color: currentTheme.textColor,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 150,
                                  ),
                                  child: Text(
                                    settings.musicEnabled
                                        ? '${BackgroundMusicService.instance.currentTrack.emoji} ${BackgroundMusicService.instance.currentTrack.titleKey.tr()}'
                                        : Strings.musicOff,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: currentTheme.iconColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: currentTheme.iconColor,
                                ),
                              ],
                            ),
                            onTap: () => MusicPickerSheet.show(context),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            secondary: Icon(
                              Icons.volume_up_rounded,
                              color: currentTheme.iconColor,
                            ),
                            title: Text(
                              Strings.soundEffects,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: currentTheme.textColor,
                              ),
                            ),
                            subtitle: Text(
                              Strings.soundEffectsDesc,
                              style: TextStyle(
                                fontSize: 12,
                                color: currentTheme.textColor.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                            value: settings.soundEnabled,
                            onChanged: settings.setSoundEnabled,
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            secondary: Icon(
                              Icons.vibration_rounded,
                              color: currentTheme.iconColor,
                            ),
                            title: Text(
                              Strings.hapticFeedback,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: currentTheme.textColor,
                              ),
                            ),
                            subtitle: Text(
                              Strings.hapticFeedbackDesc,
                              style: TextStyle(
                                fontSize: 12,
                                color: currentTheme.textColor.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                            value: settings.hapticsEnabled,
                            onChanged: settings.setHapticsEnabled,
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            secondary: Icon(
                              Icons.record_voice_over_rounded,
                              color: currentTheme.iconColor,
                            ),
                            title: Text(
                              Strings.autoPronounce,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: currentTheme.textColor,
                              ),
                            ),
                            subtitle: Text(
                              Strings.autoPronounceDesc,
                              style: TextStyle(
                                fontSize: 12,
                                color: currentTheme.textColor.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                            value: settings.autoPronounce,
                            onChanged: settings.setAutoPronounce,
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.speed_rounded,
                                          color: currentTheme.iconColor,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          Strings.speechRate,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: currentTheme.textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      _speechRateLabel(settings.speechRate),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: currentTheme.iconColor,
                                      ),
                                    ),
                                  ],
                                ),
                                Slider(
                                  value: settings.speechRate,
                                  min: 0.25,
                                  max: 0.85,
                                  divisions: 6,
                                  activeColor: currentTheme.iconColor,
                                  onChanged: settings.setSpeechRate,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Help & Info
                    CustomButton(
                      title: Strings.howToPlay,
                      onPressed:
                          () => _showHowToPlayDialog(context, currentTheme),
                      icon: Icons.help_outline_rounded,
                    ),

                    _buildSettingsCard(
                      theme: currentTheme,
                      child: ListTile(
                        leading: Icon(
                          Icons.auto_fix_high_rounded,
                          color: currentTheme.iconColor,
                        ),
                        title: Text(
                          Strings.replayInteractiveTour,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: currentTheme.textColor,
                          ),
                        ),
                        subtitle: Text(
                          Strings.replayInteractiveTourDesc,
                          style: TextStyle(
                            fontSize: 12,
                            color: currentTheme.textColor.withValues(
                              alpha: 0.72,
                            ),
                          ),
                        ),
                        trailing: Icon(
                          Icons.play_circle_outline_rounded,
                          color: currentTheme.iconColor,
                        ),
                        onTap: () async {
                          await GameSettingsService.instance
                              .resetInteractiveTours();
                          if (context.mounted) {
                            Navigator.of(
                              context,
                            ).popUntil((route) => route.isFirst);
                          }
                        },
                      ),
                    ),
                    _buildSettingsCard(
                      theme: currentTheme,
                      child: ListTile(
                        leading: Icon(
                          Icons.waving_hand_rounded,
                          color: currentTheme.iconColor,
                        ),
                        title: Text(
                          Strings.replayOnboarding,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: currentTheme.textColor,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: currentTheme.iconColor,
                        ),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            RouteNames.onboardingView,
                            arguments: const {'isReplay': true},
                          );
                        },
                      ),
                    ),
                    _buildSettingsCard(
                      theme: currentTheme,
                      child: ListTile(
                        leading: Icon(
                          Icons.new_releases_rounded,
                          color: currentTheme.iconColor,
                        ),
                        title: Text(
                          Strings.updateNotesTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: currentTheme.textColor,
                          ),
                        ),
                        subtitle: Text(
                          '${Strings.appVersion} ${ReleaseNotesSheet.currentVersion}',
                          style: TextStyle(
                            fontSize: 12,
                            color: currentTheme.textColor.withValues(
                              alpha: 0.72,
                            ),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: currentTheme.iconColor.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                ReleaseNotesSheet.currentVersion,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: currentTheme.iconColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: currentTheme.iconColor,
                            ),
                          ],
                        ),
                        onTap: () => ReleaseNotesSheet.show(context),
                      ),
                    ),
                    _buildSettingsCard(
                      theme: currentTheme,
                      child: ListTile(
                        leading: Icon(
                          Icons.privacy_tip_outlined,
                          color: currentTheme.iconColor,
                        ),
                        title: Text(
                          Strings.privacyPolicyTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: currentTheme.textColor,
                          ),
                        ),
                        subtitle: Text(
                          Strings.privacyPolicyDesc,
                          style: TextStyle(
                            fontSize: 12,
                            color: currentTheme.textColor.withValues(
                              alpha: 0.72,
                            ),
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: currentTheme.iconColor,
                        ),
                        onTap: () => PrivacyPolicySheet.show(context),
                      ),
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

  String _speechRateLabel(double rate) {
    if (rate <= 0.35) return Strings.speechSlow;
    if (rate >= 0.65) return Strings.speechFast;
    return Strings.speechNormal;
  }

  Widget _buildSettingsCard({
    required ThemeColors theme,
    required Widget child,
  }) {
    return LiquidGlassSurface(
      margin: const EdgeInsets.all(8),
      borderRadius: 16,
      enableBackdropBlur: false,
      tintColor: theme.cardColor,
      child: child,
    );
  }

  void _showHowToPlayDialog(BuildContext context, ThemeColors theme) {
    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: theme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                Icon(Icons.sports_esports_rounded, color: theme.iconColor),
                const SizedBox(width: 8),
                Expanded(child: Text(Strings.howToPlay)),
              ],
            ),
            content: Text(
              Strings.howToPlayBody,
              style: TextStyle(height: 1.5, color: theme.textColor),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.buttonColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(Strings.ok),
              ),
            ],
          ),
    );
  }

  void _showThemeSelection(BuildContext context) {
    final themeManager = context.read<ThemeManager>();
    final current = themeManager.currentTheme;
    final isVietnamese = context.locale.languageCode == 'vi';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (sheetContext) => SmoothSheetShell(
            emoji: '🎨',
            title: Strings.chooseTheme,
            maxWidth: 520,
            builder: (_) {
              Widget buildThemeRow(List<ThemeColors> list) {
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children:
                      list.map((theme) {
                        final isSelected =
                            theme.runtimeType == current.runtimeType;
                        return GestureDetector(
                          onTap: () {
                            themeManager.setTheme(theme);
                            if (theme.linkedHoliday != null) {
                              GameSettingsService.instance.setHolidayEffectMode(
                                theme.linkedHoliday!,
                              );
                            }
                            Navigator.pop(sheetContext);
                          },
                          child: SizedBox(
                            width: 86,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: isSelected ? 58 : 52,
                                  height: isSelected ? 58 : 52,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        theme.primaryColor,
                                        theme.buttonColor,
                                      ],
                                    ),
                                    border: Border.all(
                                      color:
                                          isSelected
                                              ? current.textColor
                                              : Colors.white.withValues(
                                                alpha: 0.85,
                                              ),
                                      width: isSelected ? 3 : 1.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: theme.primaryColor.withValues(
                                          alpha: 0.32,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child:
                                      isSelected
                                          ? const Icon(
                                            Icons.check_rounded,
                                            color: Colors.white,
                                            size: 26,
                                          )
                                          : Text(
                                            theme.emoji,
                                            style: const TextStyle(
                                              fontSize: 22,
                                            ),
                                          ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  theme.displayName(isVietnamese: isVietnamese),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.2,
                                    color:
                                        isSelected
                                            ? theme.primaryColor
                                            : current.textColor,
                                    fontWeight:
                                        isSelected
                                            ? FontWeight.w900
                                            : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                );
              }

              return SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: 1.0,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 520,
                      maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                    ),
                    child: LiquidGlassSurface(
                      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                      borderRadius: 28,
                      blurSigma: 18,
                      tintColor: current.cardColor,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 42,
                                height: 4.5,
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: current.textColor.withValues(
                                    alpha: 0.24,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    Strings.chooseTheme,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: current.textColor,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: Strings.close,
                                  onPressed: () => Navigator.pop(sheetContext),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: current.textColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              Strings.holidayThemesSection,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: current.iconColor,
                              ),
                            ),
                            const SizedBox(height: 10),
                            buildThemeRow(ThemeManager.holidayThemes),
                            const SizedBox(height: 18),
                            Text(
                              Strings.classicThemesSection,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: current.textColor.withValues(
                                  alpha: 0.75,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            buildThemeRow(ThemeManager.classicThemes),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }
}
