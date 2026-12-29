import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Interactive 3-step First-Time Onboarding flow introducing new players
/// to English Connect's 10 modes, visual & voice pronunciation learning,
/// and quick avatar/nickname setup before entering [HomeScreen].
class OnboardingScreen extends StatefulWidget {
  /// When true (launched from Settings), finishing pops back instead of replacing root.
  final bool isReplay;

  const OnboardingScreen({super.key, this.isReplay = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();

  int _currentPage = 0;
  int _selectedAvatar = 0;
  bool _isFinishing = false;

  static const int _totalPages = 3;

  @override
  void initState() {
    super.initState();
    final stats = PlayerStatsService.instance;
    _selectedAvatar = stats.avatarIndex;
    if (stats.playerName.isNotEmpty && stats.playerName != 'Player') {
      _nameController.text = stats.playerName;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  String _currentLangCode(BuildContext context) {
    final easyLocale = EasyLocalization.of(context)?.locale;
    return (easyLocale ?? Localizations.maybeLocaleOf(context))?.languageCode ??
        'en';
  }

  Future<void> _setLocaleSafe(BuildContext context, Locale locale) async {
    final easy = EasyLocalization.of(context);
    if (easy != null) {
      await easy.setLocale(locale);
      if (mounted) setState(() {});
    }
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.animateToPage(
        _currentPage - 1,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _finishOnboarding() async {
    if (_isFinishing || !mounted) return;
    _isFinishing = true;

    final trimmedName = _nameController.text.trim();
    await PlayerStatsService.instance.updateProfile(
      name: trimmedName.isNotEmpty ? trimmedName : null,
      avatarIndex: _selectedAvatar,
    );
    await GameSettingsService.instance.setHasSeenOnboarding(true);

    if (!mounted) return;
    if (widget.isReplay && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(RouteNames.homeView, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = ResponsiveUi.of(context);
    final langCode = _currentLangCode(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: widget.isReplay,
        child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF07245C),
                Color(0xFF0E4D92),
                Color(0xFF00A89B),
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: ui.isDesktop ? 560 : 500,
                ),
                child: Column(
                  children: [
                    // Top Bar: Language Toggle + Skip
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        ui.horizontalPadding,
                        12,
                        ui.horizontalPadding,
                        4,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildLanguageToggle(context, langCode),
                          const SizedBox(width: 8),
                          if (_currentPage < _totalPages - 1)
                            Flexible(
                              child: TextButton(
                                onPressed: _finishOnboarding,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white.withValues(
                                    alpha: 0.92,
                                  ),
                                  minimumSize: const Size(56, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                child: Text(
                                  Strings.onboardingSkip,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            )
                          else
                            const SizedBox(width: 56, height: 44),
                        ],
                      ),
                    ),

                    // Pages
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        children: [
                          _buildWelcomePage(ui),
                          _buildVisualPronunciationPage(ui),
                          _buildProfileSetupPage(ui),
                        ],
                      ),
                    ),

                    // Bottom Indicator & Navigation CTA
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        ui.horizontalPadding,
                        8,
                        ui.horizontalPadding,
                        18,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_totalPages, (index) {
                              final active = index == _currentPage;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                width: active ? 28 : 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color:
                                      active
                                          ? const Color(0xFFFFD54F)
                                          : Colors.white.withValues(
                                            alpha: 0.35,
                                          ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              if (_currentPage > 0) ...[
                                Flexible(
                                  flex: 2,
                                  child: OutlinedButton(
                                    onPressed: _previousPage,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: BorderSide(
                                        color: Colors.white.withValues(
                                          alpha: 0.55,
                                        ),
                                        width: 1.5,
                                      ),
                                      minimumSize: const Size(76, 52),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: Text(
                                      Strings.onboardingBack,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                flex: 3,
                                child: ElevatedButton(
                                  onPressed: _nextPage,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFFD54F),
                                    foregroundColor: const Color(0xFF0A2458),
                                    elevation: 4,
                                    minimumSize: const Size(double.infinity, 52),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _currentPage == _totalPages - 1
                                              ? Strings.onboardingStart
                                              : Strings.onboardingNext,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        _currentPage == _totalPages - 1
                                            ? Icons.rocket_launch_rounded
                                            : Icons.arrow_forward_rounded,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildLanguageToggle(BuildContext context, String langCode) {
    final isVi = langCode == 'vi';
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLangChip(
            label: '🇻🇳 VI',
            selected: isVi,
            onTap: () => _setLocaleSafe(context, const Locale('vi')),
          ),
          _buildLangChip(
            label: '🇬🇧 EN',
            selected: !isVi,
            onTap: () => _setLocaleSafe(context, const Locale('en')),
          ),
        ],
      ),
    );
  }

  Widget _buildLangChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? const Color(0xFF0A2458) : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFFFFE57F),
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildWelcomePage(ResponsiveUi ui) {
    final iconSize = ui.isCompactPhone ? 104.0 : 124.0;
    const modeTags = [
      ('🔤', 'Word Connect'),
      ('🔎', 'Word Search 8×8'),
      ('🎤', 'What is this called?'),
      ('⚔️', 'PK Arena 1v1'),
      ('🐉', 'Boss Rush'),
      ('⚡', 'Speed Blitz'),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: ui.horizontalPadding,
        vertical: 12,
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.32),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF041230).withValues(alpha: 0.42),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23.5),
              child: Image.asset(
                'assets/icons/app_icon.png',
                width: iconSize,
                height: iconSize,
                fit: BoxFit.cover,
                errorBuilder:
                    (_, __, ___) => const ColoredBox(
                      color: Color(0xFF0E4D92),
                      child: Icon(
                        Icons.school_rounded,
                        size: 56,
                        color: Colors.white,
                      ),
                    ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildBadge(Strings.onboardingP1Badge),
          const SizedBox(height: 14),
          Text(
            Strings.onboardingP1Title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: ui.isCompactPhone ? 24 : 28,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            Strings.onboardingP1Desc,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.90),
              fontSize: 14.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children:
                modeTags
                    .map(
                      (item) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(item.$1, style: const TextStyle(fontSize: 15)),
                            const SizedBox(width: 6),
                            Text(
                              item.$2,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualPronunciationPage(ResponsiveUi ui) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: ui.horizontalPadding,
        vertical: 12,
      ),
      child: Column(
        children: [
          const SizedBox(height: 6),
          // Interactive-style preview card illustrating visual cue + voice pronunciation
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD54F),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.mic_rounded,
                        size: 16,
                        color: Color(0xFF0A2458),
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'What is this called?',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFF0A2458),
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFB74D), Color(0xFFFF8F00)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text('🦁', style: TextStyle(fontSize: 52)),
                ),
                const SizedBox(height: 12),
                const Text(
                  'LION  •  /ˈlaɪ.ən/',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sư tử  •  CEFR A1–C1',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildBadge(Strings.onboardingP2Badge),
          const SizedBox(height: 14),
          Text(
            Strings.onboardingP2Title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: ui.isCompactPhone ? 24 : 28,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            Strings.onboardingP2Desc,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.90),
              fontSize: 14.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSetupPage(ResponsiveUi ui) {
    const avatars = PlayerStatsService.availableAvatars;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: ui.horizontalPadding,
        vertical: 10,
      ),
      child: Column(
        children: [
          _buildBadge(Strings.onboardingP3Badge),
          const SizedBox(height: 12),
          Text(
            Strings.onboardingP3Title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: ui.isCompactPhone ? 23 : 27,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            Strings.onboardingP3Desc,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.90),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          // Avatar picker
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: List.generate(avatars.length, (index) {
              final selected = index == _selectedAvatar;
              return GestureDetector(
                onTap: () => setState(() => _selectedAvatar = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color:
                        selected
                            ? const Color(0xFFFFD54F).withValues(alpha: 0.28)
                            : Colors.white.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          selected
                              ? const Color(0xFFFFD54F)
                              : Colors.white.withValues(alpha: 0.25),
                      width: selected ? 3 : 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    avatars[index],
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          // Nickname input
          TextField(
            controller: _nameController,
            maxLength: PlayerStatsService.maxPlayerNameLength,
            style: const TextStyle(
              color: Color(0xFF0A2458),
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.96),
              counterStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
              ),
              prefixIcon: const Icon(
                Icons.person_rounded,
                color: Color(0xFF0E4D92),
              ),
              hintText: Strings.onboardingNameHint,
              hintStyle: const TextStyle(
                color: Color(0xFF6B7B93),
                fontWeight: FontWeight.w500,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Welcome starter gift pill
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFFFD54F).withValues(alpha: 0.55),
              ),
            ),
            child: Text(
              Strings.onboardingStarterGift,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFFE57F),
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
