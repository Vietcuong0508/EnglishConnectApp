import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted gameplay & accessibility settings shared across the app.
class GameSettingsService extends ChangeNotifier {
  static final GameSettingsService instance = GameSettingsService._internal();
  GameSettingsService._internal();

  static const String _soundKey = 'settings_sound_enabled';
  static const String _hapticsKey = 'settings_haptics_enabled';
  static const String _autoPronounceKey = 'settings_auto_pronounce';
  static const String _speechRateKey = 'settings_speech_rate';
  static const String _onboardingKey = 'settings_has_seen_onboarding';

  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _autoPronounce = true;
  double _speechRate = 0.5;
  bool _hasSeenOnboarding = false;

  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get autoPronounce => _autoPronounce;
  double get speechRate => _speechRate;
  bool get hasSeenOnboarding => _hasSeenOnboarding;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled = prefs.getBool(_soundKey) ?? true;
      _hapticsEnabled = prefs.getBool(_hapticsKey) ?? true;
      _autoPronounce = prefs.getBool(_autoPronounceKey) ?? true;
      _speechRate = (prefs.getDouble(_speechRateKey) ?? 0.5).clamp(0.25, 0.85);
      _hasSeenOnboarding = prefs.getBool(_onboardingKey) ?? false;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load game settings: $e');
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    if (_soundEnabled == value) return;
    _soundEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundKey, value);
  }

  Future<void> setHapticsEnabled(bool value) async {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hapticsKey, value);
  }

  Future<void> setAutoPronounce(bool value) async {
    if (_autoPronounce == value) return;
    _autoPronounce = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoPronounceKey, value);
  }

  Future<void> setSpeechRate(double value) async {
    final clamped = value.clamp(0.25, 0.85);
    if (_speechRate == clamped) return;
    _speechRate = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_speechRateKey, clamped);
  }

  Future<void> setHasSeenOnboarding(bool value) async {
    if (_hasSeenOnboarding == value) return;
    _hasSeenOnboarding = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, value);
  }

  Future<void> resetForTest({bool hasSeenOnboarding = false}) async {
    _soundEnabled = true;
    _hapticsEnabled = true;
    _autoPronounce = true;
    _speechRate = 0.5;
    _hasSeenOnboarding = hasSeenOnboarding;
    notifyListeners();
  }
}
