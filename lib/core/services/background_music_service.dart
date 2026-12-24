import 'package:audioplayers/audioplayers.dart';
import 'package:english_connect/core/enums/holiday_effect_mode.dart';
import 'package:english_connect/core/services/game_settings_service.dart';
import 'package:flutter/foundation.dart';

/// Metadata for a built-in royalty-free background music track.
class MusicTrack {
  final String id;
  final String assetPath;
  final String emoji;
  final String titleKey;
  final String moodKey;
  final bool isAiComposed;
  final HolidayEffectMode? holiday;

  const MusicTrack({
    required this.id,
    required this.assetPath,
    required this.emoji,
    required this.titleKey,
    required this.moodKey,
    this.isAiComposed = false,
    this.holiday,
  });
}

/// Manages seamless looping royalty-free background music using a dedicated
/// singleton [AudioPlayer] that coexists peacefully with SFX & TTS and
/// respects app lifecycle, voice recording, and Web autoplay policies.
class BackgroundMusicService extends ChangeNotifier {
  static final BackgroundMusicService instance =
      BackgroundMusicService._internal();
  BackgroundMusicService._internal();

  static const List<MusicTrack> tracks = [
    MusicTrack(
      id: 'christmas',
      assetPath: 'sounds/bgm_christmas.mp3',
      emoji: '🎄',
      titleKey: 'bgm_christmas_title',
      moodKey: 'bgm_christmas_mood',
      isAiComposed: true,
      holiday: HolidayEffectMode.christmas,
    ),
    MusicTrack(
      id: 'winter_bell',
      assetPath: 'sounds/bgm_winter_bell.mp3',
      emoji: '❄️',
      titleKey: 'bgm_winter_bell_title',
      moodKey: 'bgm_winter_bell_mood',
      isAiComposed: true,
      holiday: HolidayEffectMode.christmas,
    ),
    MusicTrack(
      id: 'tet_spring',
      assetPath: 'sounds/bgm_tet_spring.mp3',
      emoji: '🌸',
      titleKey: 'bgm_tet_spring_title',
      moodKey: 'bgm_tet_spring_mood',
      isAiComposed: true,
      holiday: HolidayEffectMode.lunarNewYear,
    ),
    MusicTrack(
      id: 'new_year',
      assetPath: 'sounds/bgm_new_year.mp3',
      emoji: '🎆',
      titleKey: 'bgm_new_year_title',
      moodKey: 'bgm_new_year_mood',
      isAiComposed: true,
      holiday: HolidayEffectMode.newYear,
    ),
    MusicTrack(
      id: 'mid_autumn',
      assetPath: 'sounds/bgm_mid_autumn.mp3',
      emoji: '🏮',
      titleKey: 'bgm_mid_autumn_title',
      moodKey: 'bgm_mid_autumn_mood',
      isAiComposed: true,
      holiday: HolidayEffectMode.midAutumn,
    ),
    MusicTrack(
      id: 'valentine',
      assetPath: 'sounds/bgm_valentine.mp3',
      emoji: '💖',
      titleKey: 'bgm_valentine_title',
      moodKey: 'bgm_valentine_mood',
      isAiComposed: true,
      holiday: HolidayEffectMode.valentine,
    ),
    MusicTrack(
      id: 'halloween',
      assetPath: 'sounds/bgm_halloween.mp3',
      emoji: '🎃',
      titleKey: 'bgm_halloween_title',
      moodKey: 'bgm_halloween_mood',
      isAiComposed: true,
      holiday: HolidayEffectMode.halloween,
    ),
    MusicTrack(
      id: 'neon_arcade',
      assetPath: 'sounds/bgm_neon_arcade.mp3',
      emoji: '🌆',
      titleKey: 'bgm_neon_arcade_title',
      moodKey: 'bgm_neon_arcade_mood',
      isAiComposed: true,
    ),
    MusicTrack(
      id: 'lofi_cafe',
      assetPath: 'sounds/bgm_lofi_cafe.mp3',
      emoji: '☕',
      titleKey: 'bgm_lofi_cafe_title',
      moodKey: 'bgm_lofi_cafe_mood',
      isAiComposed: true,
    ),
    MusicTrack(
      id: 'sunny',
      assetPath: 'sounds/bgm_sunny.mp3',
      emoji: '☀️',
      titleKey: 'bgm_sunny_title',
      moodKey: 'bgm_sunny_mood',
    ),
    MusicTrack(
      id: 'candy',
      assetPath: 'sounds/bgm_candy.mp3',
      emoji: '🍬',
      titleKey: 'bgm_candy_title',
      moodKey: 'bgm_candy_mood',
    ),
    MusicTrack(
      id: 'chill',
      assetPath: 'sounds/bgm_chill.mp3',
      emoji: '🌙',
      titleKey: 'bgm_chill_title',
      moodKey: 'bgm_chill_mood',
    ),
    MusicTrack(
      id: 'quest',
      assetPath: 'sounds/bgm_quest.mp3',
      emoji: '⚔️',
      titleKey: 'bgm_quest_title',
      moodKey: 'bgm_quest_mood',
    ),
  ];

  /// Returns the matching holiday AI track ID for [mode] (resolving `auto` by date),
  /// or `null` when [mode] resolves to `off`.
  static String? recommendedTrackIdForHoliday(
    HolidayEffectMode mode, {
    DateTime? referenceDate,
  }) {
    final effective = mode.resolveEffective(referenceDate);
    switch (effective) {
      case HolidayEffectMode.christmas:
        return 'christmas';
      case HolidayEffectMode.lunarNewYear:
        return 'tet_spring';
      case HolidayEffectMode.newYear:
        return 'new_year';
      case HolidayEffectMode.valentine:
        return 'valentine';
      case HolidayEffectMode.midAutumn:
        return 'mid_autumn';
      case HolidayEffectMode.halloween:
        return 'halloween';
      case HolidayEffectMode.auto:
      case HolidayEffectMode.off:
        return null;
    }
  }

  AudioPlayer? _player;
  Future<AudioPlayer>? _playerInitFuture;
  int _syncGen = 0;
  bool _isPlaying = false;
  bool _appPaused = false;
  bool _voiceRecordingActive = false;
  String? _loadedTrackId;

  bool get isPlaying => _isPlaying;

  MusicTrack get currentTrack => trackById(
    GameSettingsService.instance.selectedMusicId,
  );

  static MusicTrack trackById(String id) {
    for (final track in tracks) {
      if (track.id == id) return track;
    }
    for (final track in tracks) {
      if (track.id == 'sunny') return track;
    }
    return tracks.first;
  }

  Future<AudioPlayer> _ensurePlayer() {
    return _playerInitFuture ??= () async {
      final player = _player ??= AudioPlayer(playerId: 'english_connect_bgm');
      try {
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.music,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.ambient,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
          ),
        );
      } catch (e) {
        debugPrint('BGM AudioContext init skipped: $e');
      }
      return player;
    }();
  }

  /// Synchronizes playback with [GameSettingsService], lifecycle, and mic state.
  Future<void> syncWithSettings({bool forceRestart = false}) async {
    final int gen = ++_syncGen;
    final settings = GameSettingsService.instance;
    final shouldPlay =
        settings.musicEnabled && !_appPaused && !_voiceRecordingActive;

    if (!shouldPlay) {
      if (_isPlaying || _player != null) {
        try {
          await _player?.pause();
        } catch (_) {}
      }
      if (gen != _syncGen) return;
      if (_isPlaying) {
        _isPlaying = false;
        notifyListeners();
      }
      return;
    }

    final target = currentTrack;
    try {
      final player = await _ensurePlayer();
      if (gen != _syncGen) return;
      await player.setVolume(settings.musicVolume);
      if (gen != _syncGen) return;
      if (forceRestart || _loadedTrackId != target.id) {
        await player.stop();
        if (gen != _syncGen) return;
        await player.play(AssetSource(target.assetPath));
        if (gen != _syncGen) {
          // A pause/disable superseded this play() while in flight.
          if (!GameSettingsService.instance.musicEnabled ||
              _appPaused ||
              _voiceRecordingActive) {
            try {
              await player.pause();
            } catch (_) {}
          }
          return;
        }
        _loadedTrackId = target.id;
      } else if (!_isPlaying) {
        await player.resume();
        if (gen != _syncGen) return;
      }
      if (!_isPlaying) {
        _isPlaying = true;
        notifyListeners();
      }
    } catch (e) {
      if (gen != _syncGen) return;
      // On Web before the first user gesture, browsers may reject autoplay;
      // [ensurePlayingOnUserInteraction] will smoothly retry on the first tap.
      _isPlaying = false;
      debugPrint('BGM play deferred: $e');
    }
  }

  /// Retries starting music on the user's first tap (helpful for Web autoplay rules).
  Future<void> ensurePlayingOnUserInteraction() async {
    final settings = GameSettingsService.instance;
    if (!settings.musicEnabled || _appPaused || _voiceRecordingActive) return;
    if (_isPlaying) return;
    await syncWithSettings(forceRestart: _loadedTrackId == null);
  }

  Future<void> setEnabled(bool enabled) async {
    await GameSettingsService.instance.setMusicEnabled(enabled);
    await syncWithSettings();
    notifyListeners();
  }

  Future<void> selectTrack(String trackId) async {
    final resolved = trackById(trackId);
    final settings = GameSettingsService.instance;
    if (!settings.musicEnabled) {
      await settings.setMusicEnabled(true);
    }
    await settings.setSelectedMusicId(resolved.id);
    await syncWithSettings(forceRestart: true);
    notifyListeners();
  }

  Future<void> setVolume(double volume) async {
    await GameSettingsService.instance.setMusicVolume(volume);
    try {
      await _player?.setVolume(GameSettingsService.instance.musicVolume);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setAppPaused(bool paused) async {
    if (_appPaused == paused) return;
    _appPaused = paused;
    await syncWithSettings();
  }

  Future<void> setVoiceRecordingActive(bool active) async {
    if (_voiceRecordingActive == active) return;
    _voiceRecordingActive = active;
    await syncWithSettings();
  }

  Future<void> stop() async {
    _isPlaying = false;
    _loadedTrackId = null;
    try {
      await _player?.stop();
    } catch (_) {}
    notifyListeners();
  }
}
