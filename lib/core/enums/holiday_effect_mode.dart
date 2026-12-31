/// Holiday & seasonal ambient visual effects supported across Home & Splash screens.
enum HolidayEffectMode {
  auto,
  christmas,
  lunarNewYear,
  newYear,
  valentine,
  midAutumn,
  halloween,
  off;

  String get storageKey => name;

  String get emoji {
    switch (this) {
      case HolidayEffectMode.auto:
        return '✨';
      case HolidayEffectMode.christmas:
        return '❄️';
      case HolidayEffectMode.lunarNewYear:
        return '🌸';
      case HolidayEffectMode.newYear:
        return '🎆';
      case HolidayEffectMode.valentine:
        return '💖';
      case HolidayEffectMode.midAutumn:
        return '🏮';
      case HolidayEffectMode.halloween:
        return '🎃';
      case HolidayEffectMode.off:
        return '🚫';
    }
  }

  String label({required bool isVietnamese}) {
    switch (this) {
      case HolidayEffectMode.auto:
        return isVietnamese ? 'Tự động' : 'Auto';
      case HolidayEffectMode.christmas:
        return isVietnamese ? 'Giáng Sinh' : 'Christmas';
      case HolidayEffectMode.lunarNewYear:
        return isVietnamese ? 'Tết Hoa Đào' : 'Lunar New Year';
      case HolidayEffectMode.newYear:
        return isVietnamese ? 'Năm Mới' : 'New Year';
      case HolidayEffectMode.valentine:
        return 'Valentine';
      case HolidayEffectMode.midAutumn:
        return isVietnamese ? 'Trung Thu' : 'Mid-Autumn';
      case HolidayEffectMode.halloween:
        return 'Halloween';
      case HolidayEffectMode.off:
        return isVietnamese ? 'Tắt' : 'Off';
    }
  }

  /// Resolves [HolidayEffectMode.auto] into the active holiday for [date]
  /// (defaults to `DateTime.now()`). Non-auto modes return themselves unchanged.
  HolidayEffectMode resolveEffective([DateTime? date]) {
    if (this != HolidayEffectMode.auto) return this;
    final d = date ?? DateTime.now();
    final m = d.month;
    final day = d.day;

    // Christmas season: Dec 1 – Dec 26
    if (m == 12 && day <= 26) return HolidayEffectMode.christmas;
    // New Year celebration: Dec 27 – Jan 10
    if ((m == 12 && day >= 27) || (m == 1 && day <= 10)) {
      return HolidayEffectMode.newYear;
    }
    // Valentine's week: Feb 10 – Feb 16
    if (m == 2 && day >= 10 && day <= 16) return HolidayEffectMode.valentine;
    // Lunar New Year / Spring blossom season: Jan 15 – Feb 28
    if ((m == 1 && day >= 15) || m == 2) {
      return HolidayEffectMode.lunarNewYear;
    }
    // Mid-Autumn lantern season: Sep 1 – Oct 5
    if (m == 9 || (m == 10 && day <= 5)) {
      return HolidayEffectMode.midAutumn;
    }
    // Halloween season: Oct 20 – Nov 2
    if ((m == 10 && day >= 20) || (m == 11 && day <= 2)) {
      return HolidayEffectMode.halloween;
    }
    return HolidayEffectMode.off;
  }

  static HolidayEffectMode fromStorageKey(String? raw) {
    if (raw == null || raw.isEmpty) return HolidayEffectMode.auto;
    for (final mode in HolidayEffectMode.values) {
      if (mode.name == raw) return mode;
    }
    return HolidayEffectMode.auto;
  }
}
