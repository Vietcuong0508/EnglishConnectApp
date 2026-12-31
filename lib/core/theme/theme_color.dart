import 'package:english_connect/core/enums/holiday_effect_mode.dart';
import 'package:flutter/material.dart';

abstract class ThemeColors {
  /// Stable storage identifier safe under dart2js minification & `--obfuscate`.
  String get id;
  String get name;
  String get nameVi => name;
  String displayName({required bool isVietnamese}) =>
      isVietnamese ? nameVi : name;
  String get emoji => '🎨';
  bool get isHoliday => false;
  HolidayEffectMode? get linkedHoliday => null;
  Color get primaryColor;
  Color get buttonColor;
  Color get borderColor;
  Color get iconColor;
  Color get textColor;
  Color get shadowColor;
  Color get cardColor;

  /// Accessible foreground color (dark [textColor] or crisp white) on [surface].
  Color onSurfaceColor(Color surface) =>
      surface.computeLuminance() > 0.42 ? textColor : Colors.white;

  RadialGradient get backgroundGradient;
}

// 🌊 1. Blue Fresh Theme
class BlueFreshTheme extends ThemeColors {
  @override
  String get id => "blue_fresh";
  @override
  String get name => "Blue Fresh";
  @override
  String get emoji => "🌊";
  @override
  Color get primaryColor => const Color(0xFF4FC3F7);
  @override
  Color get buttonColor => const Color(0xFF26C6DA);
  @override
  Color get borderColor => const Color(0xFF6C63FF);
  @override
  Color get iconColor => const Color(0xFF7C83FD);
  @override
  Color get textColor => const Color(0xFF37474F);
  @override
  Color get shadowColor => const Color(0x406C63FF);
  @override
  Color get cardColor => const Color(0xFFE0F7FA);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.3),
    radius: 1.0,
    colors: [
      Color.fromARGB(255, 255, 253, 154), // yellow center
      Color.fromARGB(255, 128, 251, 232), // teal edge
    ],
    stops: [0.0, 1.0],
  );
}

// 🍋 2. Lemon Peach Theme
class LemonPeachTheme extends ThemeColors {
  @override
  String get id => "lemon_peach";
  @override
  String get name => "Lemon Peach";
  @override
  String get emoji => "🍋";
  @override
  Color get primaryColor => const Color(0xFFFFF176); // Lemon
  @override
  Color get buttonColor => const Color(0xFFFFCC80); // Peach
  @override
  Color get borderColor => const Color(0xFFFFB74D);
  @override
  Color get iconColor => const Color(0xFFF57C00);
  @override
  Color get textColor => const Color(0xFF4E342E);
  @override
  Color get shadowColor => const Color(0x40F57C00);
  @override
  Color get cardColor => const Color(0xFFFFF8E1);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.3),
    radius: 1.0,
    colors: [
      Color.fromARGB(255, 255, 253, 154), // yellow center
      Color.fromARGB(255, 128, 251, 232), // teal edge
    ],
    stops: [0.0, 1.0],
  );
}

// 🌺 3. Coral Breeze Theme
class CoralBreezeTheme extends ThemeColors {
  @override
  String get id => "coral_breeze";
  @override
  String get name => "Coral Breeze";
  @override
  String get emoji => "🌺";
  @override
  Color get primaryColor => const Color(0xFFFF8A65); // Coral
  @override
  Color get buttonColor => const Color(0xFFFFAB91);
  @override
  Color get borderColor => const Color(0xFFEF5350);
  @override
  Color get iconColor => const Color(0xFFD84315);
  @override
  Color get textColor => const Color(0xFF3E2723);
  @override
  Color get shadowColor => const Color(0x40D84315);
  @override
  Color get cardColor => const Color(0xFFFFEBEE);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.3),
    radius: 1.0,
    colors: [
      Color.fromARGB(255, 255, 253, 154), // yellow center
      Color.fromARGB(255, 128, 251, 232), // teal edge
    ],
    stops: [0.0, 1.0],
  );
}

// 🍬 4. Candy Soft Theme
class CandySoftTheme extends ThemeColors {
  @override
  String get id => "candy_soft";
  @override
  String get name => "Candy Soft";
  @override
  String get emoji => "🍬";
  @override
  Color get primaryColor => const Color(0xFFE1BEE7); // Light purple
  @override
  Color get buttonColor => const Color(0xFFF8BBD0); // Pink
  @override
  Color get borderColor => const Color(0xFFCE93D8);
  @override
  Color get iconColor => const Color(0xFFAB47BC);
  @override
  Color get textColor => const Color(0xFF4A148C);
  @override
  Color get shadowColor => const Color(0x404A148C);
  @override
  Color get cardColor => const Color(0xFFF3E5F5);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.3),
    radius: 1.0,
    colors: [
      Color.fromARGB(255, 255, 253, 154), // yellow center
      Color.fromARGB(255, 128, 251, 232), // teal edge
    ],
    stops: [0.0, 1.0],
  );
}

// 🍃 5. Nature Calm Theme
class NatureCalmTheme extends ThemeColors {
  @override
  String get id => "nature_calm";
  @override
  String get name => "Nature Calm";
  @override
  String get emoji => "🍃";
  @override
  Color get primaryColor => const Color(0xFFA5D6A7); // Green
  @override
  Color get buttonColor => const Color(0xFF80CBC4); // Aqua
  @override
  Color get borderColor => const Color(0xFF4DB6AC);
  @override
  Color get iconColor => const Color(0xFF00796B);
  @override
  Color get textColor => const Color(0xFF263238);
  @override
  Color get shadowColor => const Color(0x4000796B);
  @override
  Color get cardColor => const Color(0xFFE8F5E9);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.3),
    radius: 1.0,
    colors: [
      Color.fromARGB(255, 255, 253, 154), // yellow center
      Color.fromARGB(255, 128, 251, 232), // teal edge
    ],
    stops: [0.0, 1.0],
  );
}

// 🎄 6. Christmas Noel Theme
class ChristmasTheme extends ThemeColors {
  @override
  String get id => "christmas";
  @override
  String get name => "Christmas";
  @override
  String get nameVi => "Noel Giáng Sinh";
  @override
  String get emoji => "🎄";
  @override
  bool get isHoliday => true;
  @override
  HolidayEffectMode? get linkedHoliday => HolidayEffectMode.christmas;
  @override
  Color get primaryColor => const Color(0xFFD32F2F);
  @override
  Color get buttonColor => const Color(0xFF1B8A5A);
  @override
  Color get borderColor => const Color(0xFFE53935);
  @override
  Color get iconColor => const Color(0xFFB71C1C);
  @override
  Color get textColor => const Color(0xFF163527);
  @override
  Color get shadowColor => const Color(0x401B8A5A);
  @override
  Color get cardColor => const Color(0xFFFFF8F5);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.2),
    radius: 1.15,
    colors: [
      Color(0xFFFFF7D6), // Warm Christmas starlight
      Color(0xFFB2EBF2), // Winter frost
      Color(0xFFA7F3D0), // Holly pine glow
    ],
    stops: [0.0, 0.55, 1.0],
  );
}

// 🌸 7. Lunar New Year (Tết) Theme
class LunarNewYearTheme extends ThemeColors {
  @override
  String get id => "lunar_new_year";
  @override
  String get name => "Lunar New Year";
  @override
  String get nameVi => "Tết Nguyên Đán";
  @override
  String get emoji => "🌸";
  @override
  bool get isHoliday => true;
  @override
  HolidayEffectMode? get linkedHoliday => HolidayEffectMode.lunarNewYear;
  @override
  Color get primaryColor => const Color(0xFFD84315);
  @override
  Color get buttonColor => const Color(0xFFF59E0B);
  @override
  Color get borderColor => const Color(0xFFE53935);
  @override
  Color get iconColor => const Color(0xFFC62828);
  @override
  Color get textColor => const Color(0xFF4A1414);
  @override
  Color get shadowColor => const Color(0x40D84315);
  @override
  Color get cardColor => const Color(0xFFFFF8E1);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.2),
    radius: 1.15,
    colors: [
      Color(0xFFFFF59D), // Hoa Mai gold
      Color(0xFFFFD6A5), // Warm spring lantern
      Color(0xFFFFCDD2), // Hoa Đào peach blossom
    ],
    stops: [0.0, 0.52, 1.0],
  );
}

// 🎆 8. New Year Gala Theme
class NewYearTheme extends ThemeColors {
  @override
  String get id => "new_year";
  @override
  String get name => "New Year Gala";
  @override
  String get nameVi => "Pháo Hoa Năm Mới";
  @override
  String get emoji => "🎆";
  @override
  bool get isHoliday => true;
  @override
  HolidayEffectMode? get linkedHoliday => HolidayEffectMode.newYear;
  @override
  Color get primaryColor => const Color(0xFF3949AB);
  @override
  Color get buttonColor => const Color(0xFFEAB308);
  @override
  Color get borderColor => const Color(0xFF5C6BC0);
  @override
  Color get iconColor => const Color(0xFF283593);
  @override
  Color get textColor => const Color(0xFF1A2347);
  @override
  Color get shadowColor => const Color(0x403949AB);
  @override
  Color get cardColor => const Color(0xFFF3F6FF);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.2),
    radius: 1.15,
    colors: [
      Color(0xFFFEF08A), // Champagne firework spark
      Color(0xFFBAE6FD), // Starlit sky
      Color(0xFFA5B4FC), // Gala indigo glow
    ],
    stops: [0.0, 0.55, 1.0],
  );
}

// 💖 9. Valentine Rose Theme
class ValentineTheme extends ThemeColors {
  @override
  String get id => "valentine";
  @override
  String get name => "Valentine Rose";
  @override
  String get nameVi => "Valentine Ngọt Ngào";
  @override
  String get emoji => "💖";
  @override
  bool get isHoliday => true;
  @override
  HolidayEffectMode? get linkedHoliday => HolidayEffectMode.valentine;
  @override
  Color get primaryColor => const Color(0xFFEC407A);
  @override
  Color get buttonColor => const Color(0xFFF06292);
  @override
  Color get borderColor => const Color(0xFFE91E63);
  @override
  Color get iconColor => const Color(0xFFC2185B);
  @override
  Color get textColor => const Color(0xFF4A1230);
  @override
  Color get shadowColor => const Color(0x40EC407A);
  @override
  Color get cardColor => const Color(0xFFFFF0F5);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.2),
    radius: 1.15,
    colors: [
      Color(0xFFFFF1F2), // Soft rose pearl
      Color(0xFFFECDD3), // Romantic blush
      Color(0xFFFBCFE8), // Sweet sakura pink
    ],
    stops: [0.0, 0.52, 1.0],
  );
}

// 🏮 10. Mid-Autumn Moon Theme
class MidAutumnTheme extends ThemeColors {
  @override
  String get id => "mid_autumn";
  @override
  String get name => "Mid-Autumn Moon";
  @override
  String get nameVi => "Đêm Trăng Trung Thu";
  @override
  String get emoji => "🏮";
  @override
  bool get isHoliday => true;
  @override
  HolidayEffectMode? get linkedHoliday => HolidayEffectMode.midAutumn;
  @override
  Color get primaryColor => const Color(0xFFEF6C00);
  @override
  Color get buttonColor => const Color(0xFFFFA726);
  @override
  Color get borderColor => const Color(0xFFFB8C00);
  @override
  Color get iconColor => const Color(0xFFD84315);
  @override
  Color get textColor => const Color(0xFF3D2407);
  @override
  Color get shadowColor => const Color(0x40EF6C00);
  @override
  Color get cardColor => const Color(0xFFFFF8E6);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.2),
    radius: 1.15,
    colors: [
      Color(0xFFFDE68A), // Full harvest moon
      Color(0xFFFED7AA), // Warm sky lantern
      Color(0xFFC7D2FE), // Autumn night sky
    ],
    stops: [0.0, 0.50, 1.0],
  );
}

// 🎃 11. Halloween Night Theme
class HalloweenTheme extends ThemeColors {
  @override
  String get id => "halloween";
  @override
  String get name => "Halloween Night";
  @override
  String get nameVi => "Đêm Hội Halloween";
  @override
  String get emoji => "🎃";
  @override
  bool get isHoliday => true;
  @override
  HolidayEffectMode? get linkedHoliday => HolidayEffectMode.halloween;
  @override
  Color get primaryColor => const Color(0xFFF97316);
  @override
  Color get buttonColor => const Color(0xFF8B5CF6);
  @override
  Color get borderColor => const Color(0xFF7C3AED);
  @override
  Color get iconColor => const Color(0xFF6D28D9);
  @override
  Color get textColor => const Color(0xFF2B1347);
  @override
  Color get shadowColor => const Color(0x407C3AED);
  @override
  Color get cardColor => const Color(0xFFF7F0FF);

  @override
  RadialGradient get backgroundGradient => const RadialGradient(
    center: Alignment(0, 1.2),
    radius: 1.15,
    colors: [
      Color(0xFFFDBA74), // Pumpkin lantern glow
      Color(0xFFE9D5FF), // Mystic mist
      Color(0xFFC4B5FD), // Enchanted twilight
    ],
    stops: [0.0, 0.52, 1.0],
  );
}
