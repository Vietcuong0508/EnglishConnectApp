import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeManager extends ChangeNotifier {
  static const _themeKey = 'selected_theme';

  static List<ThemeColors> get classicThemes => [
    BlueFreshTheme(),
    LemonPeachTheme(),
    CoralBreezeTheme(),
    CandySoftTheme(),
    NatureCalmTheme(),
  ];

  static List<ThemeColors> get holidayThemes => [
    ChristmasTheme(),
    LunarNewYearTheme(),
    NewYearTheme(),
    ValentineTheme(),
    MidAutumnTheme(),
    HalloweenTheme(),
  ];

  static List<ThemeColors> get allThemes => [
    ...classicThemes,
    ...holidayThemes,
  ];

  /// Returns the matching holiday color theme for a resolved [HolidayEffectMode],
  /// or `null` when [mode] resolves to [HolidayEffectMode.off].
  static ThemeColors? themeForHoliday(
    HolidayEffectMode mode, {
    DateTime? referenceDate,
  }) {
    final effective = mode.resolveEffective(referenceDate);
    switch (effective) {
      case HolidayEffectMode.christmas:
        return ChristmasTheme();
      case HolidayEffectMode.lunarNewYear:
        return LunarNewYearTheme();
      case HolidayEffectMode.newYear:
        return NewYearTheme();
      case HolidayEffectMode.valentine:
        return ValentineTheme();
      case HolidayEffectMode.midAutumn:
        return MidAutumnTheme();
      case HolidayEffectMode.halloween:
        return HalloweenTheme();
      case HolidayEffectMode.auto:
      case HolidayEffectMode.off:
        return null;
    }
  }

  ThemeColors _currentTheme = BlueFreshTheme(); // Mặc định

  ThemeColors get currentTheme => _currentTheme;

  // Đặt theme mới và lưu vào local bằng stable id (an toàn khi minify Web / obfuscate)
  Future<void> setTheme(ThemeColors theme) async {
    _currentTheme = theme;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, theme.id);
    } catch (e) {
      debugPrint('Failed to persist theme: $e');
    }
  }

  // Load theme từ local khi app khởi động
  Future<void> loadThemeFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedThemeKey = prefs.getString(_themeKey);
      _currentTheme = _getThemeByKey(savedThemeKey) ?? BlueFreshTheme();
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load theme: $e');
    }
  }

  // Trả về instance tương ứng từ stable id hoặc tên class cũ (migration)
  ThemeColors? _getThemeByKey(String? key) {
    switch (key) {
      case 'blue_fresh':
      case 'BlueFreshTheme':
        return BlueFreshTheme();
      case 'lemon_peach':
      case 'LemonPeachTheme':
        return LemonPeachTheme();
      case 'coral_breeze':
      case 'CoralBreezeTheme':
        return CoralBreezeTheme();
      case 'candy_soft':
      case 'CandySoftTheme':
        return CandySoftTheme();
      case 'nature_calm':
      case 'NatureCalmTheme':
        return NatureCalmTheme();
      case 'christmas':
      case 'ChristmasTheme':
        return ChristmasTheme();
      case 'lunar_new_year':
      case 'LunarNewYearTheme':
        return LunarNewYearTheme();
      case 'new_year':
      case 'NewYearTheme':
        return NewYearTheme();
      case 'valentine':
      case 'ValentineTheme':
        return ValentineTheme();
      case 'mid_autumn':
      case 'MidAutumnTheme':
        return MidAutumnTheme();
      case 'halloween':
      case 'HalloweenTheme':
        return HalloweenTheme();
      default:
        return null;
    }
  }
}
