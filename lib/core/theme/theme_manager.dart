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

  // Đặt theme mới và lưu vào local
  Future<void> setTheme(ThemeColors theme) async {
    _currentTheme = theme;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, theme.runtimeType.toString());
  }

  // Load theme từ local khi app khởi động
  Future<void> loadThemeFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final savedThemeName = prefs.getString(_themeKey);

    _currentTheme = _getThemeByName(savedThemeName) ?? BlueFreshTheme();
    notifyListeners();
  }

  // Xoay vòng themes
  void switchTheme() {
    final list = allThemes;
    final currentIndex = list.indexWhere(
      (t) => t.runtimeType == _currentTheme.runtimeType,
    );
    final next = list[(currentIndex + 1) % list.length];
    setTheme(next);
  }

  // Trả về instance tương ứng từ tên class (chuỗi)
  ThemeColors? _getThemeByName(String? name) {
    switch (name) {
      case 'BlueFreshTheme':
        return BlueFreshTheme();
      case 'LemonPeachTheme':
        return LemonPeachTheme();
      case 'CoralBreezeTheme':
        return CoralBreezeTheme();
      case 'CandySoftTheme':
        return CandySoftTheme();
      case 'NatureCalmTheme':
        return NatureCalmTheme();
      case 'ChristmasTheme':
        return ChristmasTheme();
      case 'LunarNewYearTheme':
        return LunarNewYearTheme();
      case 'NewYearTheme':
        return NewYearTheme();
      case 'ValentineTheme':
        return ValentineTheme();
      case 'MidAutumnTheme':
        return MidAutumnTheme();
      case 'HalloweenTheme':
        return HalloweenTheme();
      default:
        return null;
    }
  }
}
