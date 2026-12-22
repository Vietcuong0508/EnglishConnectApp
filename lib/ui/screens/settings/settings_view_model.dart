import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';

final class SettingsViewModel extends BaseViewModel {
  GameSettingsService get settings => GameSettingsService.instance;

  Future<void> toggleSound(bool value) => settings.setSoundEnabled(value);
  Future<void> toggleHaptics(bool value) => settings.setHapticsEnabled(value);
  Future<void> toggleAutoPronounce(bool value) =>
      settings.setAutoPronounce(value);
  Future<void> setSpeechRate(double value) => settings.setSpeechRate(value);
}
