import 'package:audioplayers/audioplayers.dart';
import 'package:english_connect/core/services/game_settings_service.dart';
import 'package:flutter/services.dart';

/// Shared lazy singleton for UI sound effects & haptic feedback.
/// Prevents creating multiple Web AudioContexts / native AudioPlayers per screen,
/// keeping memory low and avoiding mobile browser audio stuttering.
class SoundEffectsService {
  SoundEffectsService._internal();
  static final SoundEffectsService instance = SoundEffectsService._internal();

  AudioPlayer? _player;

  AudioPlayer _ensurePlayer() {
    return _player ??= AudioPlayer(playerId: 'english_connect_sfx');
  }

  Future<void> playFeedback({required bool correct, bool lightWrong = false}) async {
    final settings = GameSettingsService.instance;
    if (settings.soundEnabled) {
      try {
        final player = _ensurePlayer();
        await player.stop();
        await player.play(
          AssetSource(correct ? 'sounds/correct.mp3' : 'sounds/wrong.mp3'),
        );
      } catch (_) {}
    }
    if (settings.hapticsEnabled) {
      if (correct) {
        HapticFeedback.lightImpact();
      } else if (lightWrong) {
        HapticFeedback.selectionClick();
      } else {
        HapticFeedback.heavyImpact();
      }
    }
  }
}
