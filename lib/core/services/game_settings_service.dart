import 'package:english_connect/core/enums/holiday_effect_mode.dart';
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
  static const String _musicEnabledKey = 'settings_music_enabled';
  static const String _selectedMusicKey = 'settings_selected_music_id';
  static const String _musicVolumeKey = 'settings_music_volume';
  static const String _liquidGlassKey = 'settings_liquid_glass_enabled';
  static const String _homeTourKey = 'settings_has_seen_home_tour';
  static const String _gameTourKey = 'settings_has_seen_game_tour';
  static const String _seenModeToursKey = 'settings_seen_mode_tours';
  static const String _holidayEffectKey = 'settings_holiday_effect_mode';

  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _autoPronounce = true;
  double _speechRate = 0.5;
  bool _hasSeenOnboarding = false;
  bool _musicEnabled = true;
  String _selectedMusicId = 'sunny';
  double _musicVolume = 0.30;
  bool _liquidGlassEnabled = true;
  bool _hasSeenHomeTour = false;
  bool _hasSeenGameTour = false;
  Set<String> _seenModeTours = {};
  bool _suppressAutoModeToursForTest = false;
  HolidayEffectMode _holidayEffectMode = HolidayEffectMode.auto;

  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get autoPronounce => _autoPronounce;
  double get speechRate => _speechRate;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get musicEnabled => _musicEnabled;
  String get selectedMusicId => _selectedMusicId;
  double get musicVolume => _musicVolume;
  bool get liquidGlassEnabled => _liquidGlassEnabled;
  bool get hasSeenHomeTour => _hasSeenHomeTour;
  bool get hasSeenGameTour => _hasSeenGameTour;
  HolidayEffectMode get holidayEffectMode => _holidayEffectMode;

  /// Returns true if the player has already completed the spotlight tour for [modeId].
  bool hasSeenModeTour(String modeId) {
    if (_suppressAutoModeToursForTest && !_seenModeTours.contains('!force_$modeId')) {
      return true;
    }
    if (modeId == 'classic' && _hasSeenGameTour) return true;
    return _seenModeTours.contains(modeId);
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled = prefs.getBool(_soundKey) ?? true;
      _hapticsEnabled = prefs.getBool(_hapticsKey) ?? true;
      _autoPronounce = prefs.getBool(_autoPronounceKey) ?? true;
      _speechRate = (prefs.getDouble(_speechRateKey) ?? 0.5).clamp(0.25, 0.85);
      _hasSeenOnboarding = prefs.getBool(_onboardingKey) ?? false;
      _musicEnabled = prefs.getBool(_musicEnabledKey) ?? true;
      _selectedMusicId = prefs.getString(_selectedMusicKey) ?? 'sunny';
      _musicVolume = (prefs.getDouble(_musicVolumeKey) ?? 0.30).clamp(0.05, 1.0);
      _liquidGlassEnabled = prefs.getBool(_liquidGlassKey) ?? true;
      _hasSeenHomeTour = prefs.getBool(_homeTourKey) ?? false;
      _hasSeenGameTour = prefs.getBool(_gameTourKey) ?? false;
      _seenModeTours = (prefs.getStringList(_seenModeToursKey) ?? const []).toSet();
      _suppressAutoModeToursForTest = false;
      _holidayEffectMode = HolidayEffectMode.fromStorageKey(
        prefs.getString(_holidayEffectKey),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load game settings: $e');
    }
  }

  Future<void> _save(Future<void> Function(SharedPreferences prefs) write) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await write(prefs);
    } catch (e) {
      debugPrint('Failed to persist game setting: $e');
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    if (_soundEnabled == value) return;
    _soundEnabled = value;
    notifyListeners();
    await _save((p) => p.setBool(_soundKey, value));
  }

  Future<void> setHapticsEnabled(bool value) async {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    notifyListeners();
    await _save((p) => p.setBool(_hapticsKey, value));
  }

  Future<void> setAutoPronounce(bool value) async {
    if (_autoPronounce == value) return;
    _autoPronounce = value;
    notifyListeners();
    await _save((p) => p.setBool(_autoPronounceKey, value));
  }

  Future<void> setSpeechRate(double value) async {
    final clamped = value.clamp(0.25, 0.85);
    if (_speechRate == clamped) return;
    _speechRate = clamped;
    notifyListeners();
    await _save((p) => p.setDouble(_speechRateKey, clamped));
  }

  Future<void> setHasSeenOnboarding(bool value) async {
    if (_hasSeenOnboarding == value) return;
    _hasSeenOnboarding = value;
    notifyListeners();
    await _save((p) => p.setBool(_onboardingKey, value));
  }

  Future<void> setMusicEnabled(bool value) async {
    if (_musicEnabled == value) return;
    _musicEnabled = value;
    notifyListeners();
    await _save((p) => p.setBool(_musicEnabledKey, value));
  }

  Future<void> setSelectedMusicId(String trackId) async {
    if (_selectedMusicId == trackId) return;
    _selectedMusicId = trackId;
    notifyListeners();
    await _save((p) => p.setString(_selectedMusicKey, trackId));
  }

  Future<void> setMusicVolume(double value) async {
    final clamped = value.clamp(0.05, 1.0);
    if ((_musicVolume - clamped).abs() < 0.005) return;
    _musicVolume = clamped;
    notifyListeners();
    await _save((p) => p.setDouble(_musicVolumeKey, clamped));
  }

  Future<void> setLiquidGlassEnabled(bool value) async {
    if (_liquidGlassEnabled == value) return;
    _liquidGlassEnabled = value;
    notifyListeners();
    await _save((p) => p.setBool(_liquidGlassKey, value));
  }

  Future<void> setHolidayEffectMode(HolidayEffectMode mode) async {
    if (_holidayEffectMode == mode) return;
    _holidayEffectMode = mode;
    notifyListeners();
    await _save((p) => p.setString(_holidayEffectKey, mode.storageKey));
  }

  Future<void> setHasSeenHomeTour(bool value) async {
    if (_hasSeenHomeTour == value) return;
    _hasSeenHomeTour = value;
    notifyListeners();
    await _save((p) => p.setBool(_homeTourKey, value));
  }

  Future<void> setHasSeenGameTour(bool value) async {
    if (_hasSeenGameTour == value) return;
    _hasSeenGameTour = value;
    if (value) {
      _seenModeTours.add('classic');
    } else {
      _seenModeTours.remove('classic');
    }
    notifyListeners();
    await _save(
      (p) => Future.wait([
        p.setBool(_gameTourKey, value),
        p.setStringList(_seenModeToursKey, _seenModeTours.toList()),
      ]),
    );
  }

  Future<void> setModeTourSeen(String modeId, [bool seen = true]) async {
    if (modeId == 'classic') {
      await setHasSeenGameTour(seen);
      return;
    }
    final changed =
        seen ? _seenModeTours.add(modeId) : _seenModeTours.remove(modeId);
    _seenModeTours.remove('!force_$modeId');
    if (!changed) return;
    notifyListeners();
    await _save(
      (p) => p.setStringList(
        _seenModeToursKey,
        _seenModeTours.where((e) => !e.startsWith('!force_')).toList(),
      ),
    );
  }

  /// Resets all interactive spotlight tours (Home + all 11 game modes) so the user can replay them anytime.
  Future<void> resetInteractiveTours() async {
    _hasSeenHomeTour = false;
    _hasSeenGameTour = false;
    _seenModeTours.clear();
    _suppressAutoModeToursForTest = false;
    notifyListeners();
    await _save(
      (p) => Future.wait([
        p.setBool(_homeTourKey, false),
        p.setBool(_gameTourKey, false),
        p.setStringList(_seenModeToursKey, const []),
      ]),
    );
  }

  @visibleForTesting
  Future<void> resetForTest({
    bool hasSeenOnboarding = false,
    bool liquidGlassEnabled = true,
    bool hasSeenHomeTour = true,
    bool hasSeenGameTour = true,
    bool allModeToursSeen = true,
    HolidayEffectMode holidayEffectMode = HolidayEffectMode.auto,
  }) async {
    _soundEnabled = true;
    _hapticsEnabled = true;
    _autoPronounce = true;
    _speechRate = 0.5;
    _hasSeenOnboarding = hasSeenOnboarding;
    _musicEnabled = true;
    _selectedMusicId = 'sunny';
    _musicVolume = 0.30;
    _liquidGlassEnabled = liquidGlassEnabled;
    _hasSeenHomeTour = hasSeenHomeTour;
    _hasSeenGameTour = hasSeenGameTour;
    _seenModeTours = {};
    _suppressAutoModeToursForTest = allModeToursSeen;
    _holidayEffectMode = holidayEffectMode;
    notifyListeners();
  }
}
