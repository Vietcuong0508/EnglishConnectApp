// theme_helper.dart
import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Builds a responsive, ergonomic Material theme with guaranteed >= 48dp touch
/// targets across phones, tablets, and desktop screens, supporting both
/// Liquid Glass frosted translucency and classic solid styling.
ThemeData createThemeFrom(ThemeColors theme, {bool liquidGlass = true}) {
  final glassBorder = BorderSide(
    color:
        liquidGlass
            ? Colors.white.withValues(alpha: 0.70)
            : theme.borderColor.withValues(alpha: 0.45),
    width: 1.4,
  );

  return ThemeData(
    primaryColor: theme.primaryColor,
    cardColor:
        liquidGlass
            ? theme.cardColor.withValues(alpha: 0.74)
            : theme.cardColor,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    iconTheme: IconThemeData(color: theme.iconColor, size: 24),
    textTheme: TextTheme(bodyMedium: TextStyle(color: theme.textColor)),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: theme.textColor,
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor:
          liquidGlass
              ? theme.cardColor.withValues(alpha: 0.88)
              : theme.cardColor,
      elevation: liquidGlass ? 10 : 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(liquidGlass ? 26 : 20),
        side: glassBorder,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side:
            liquidGlass
                ? BorderSide(color: Colors.white.withValues(alpha: 0.35))
                : BorderSide.none,
      ),
    ),
    cardTheme: CardThemeData(
      color:
          liquidGlass
              ? theme.cardColor.withValues(alpha: 0.68)
              : theme.cardColor,
      elevation: liquidGlass ? 0 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(liquidGlass ? 20 : 14),
        side: glassBorder,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor:
          liquidGlass
              ? Colors.white.withValues(alpha: 0.56)
              : theme.cardColor.withValues(alpha: 0.94),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: glassBorder,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: glassBorder,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: theme.iconColor, width: 1.8),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: theme.primaryColor,
      foregroundColor: theme.onSurfaceColor(theme.primaryColor),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.primaryColor,
        foregroundColor: theme.onSurfaceColor(theme.primaryColor),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(liquidGlass ? 18 : 14),
          side:
              liquidGlass
                  ? BorderSide(color: Colors.white.withValues(alpha: 0.45))
                  : BorderSide.none,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(liquidGlass ? 18 : 14),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor:
          liquidGlass
              ? Colors.white.withValues(alpha: 0.36)
              : theme.cardColor.withValues(alpha: 0.9),
      side: glassBorder,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
    colorScheme: ColorScheme.fromSwatch().copyWith(
      primary: theme.primaryColor,
      secondary: theme.buttonColor,
    ),
  );
}
