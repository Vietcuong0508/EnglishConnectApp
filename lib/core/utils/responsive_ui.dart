import 'package:flutter/material.dart';

/// Device-adaptive sizing & ergonomic touch-target metrics for phones (including
/// compact 360px devices), tablets, and desktop web browsers.
class ResponsiveUi {
  final double width;
  final double height;

  const ResponsiveUi._(this.width, this.height);

  factory ResponsiveUi.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return ResponsiveUi._(size.width, size.height);
  }

  /// Compact phones (e.g. iPhone SE / 360px Android)
  bool get isCompactPhone => width < 380;

  /// Standard smartphones
  bool get isPhone => width < 600;

  /// Tablets / foldables / small laptops
  bool get isTablet => width >= 600 && width < 1024;

  /// Large desktop screens
  bool get isDesktop => width >= 1024;

  /// Short viewport height (landscape phones / compact devices)
  bool get isShortScreen => height < 680;

  /// Comfortable horizontal page padding
  double get horizontalPadding => isCompactPhone ? 12 : (isPhone ? 16 : 24);

  /// Max centered content column width
  double get contentMaxWidth => isDesktop ? 820 : (isTablet ? 700 : 620);

  /// Guaranteed accessible touch target (>= 48dp per Material 3 & Apple HIG)
  double get minTouchTarget => isTablet || isDesktop ? 52 : 48;

  /// Standard action button height
  double get buttonHeight => isCompactPhone ? 48 : (isPhone ? 52 : 56);

  /// Main circular Play button on HomeScreen
  double get playButtonSize =>
      isCompactPhone || isShortScreen ? 96 : (isPhone ? 114 : 132);

  /// Corner dock circular buttons on HomeScreen
  double get dockButtonSize => isCompactPhone ? 48 : (isPhone ? 52 : 58);

  /// Top bar circular icon buttons
  double get topIconButtonSize => isCompactPhone ? 44 : 48;

  /// Number of columns for card grids (e.g. GameModesScreen)
  int get modeGridColumns => width >= 760 ? 2 : 1;

  /// Scale factor for headings
  double fontSize(double base) {
    if (isCompactPhone) return (base * 0.92).clamp(11, 40);
    if (isTablet || isDesktop) return (base * 1.06).clamp(12, 48);
    return base;
  }
}
