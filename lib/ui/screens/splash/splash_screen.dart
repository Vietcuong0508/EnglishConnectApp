import 'dart:async';

import 'package:english_connect/app_route.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/holiday_effect_overlay.dart';
import 'package:english_connect/ui/widgets/release_notes_sheet.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Animated launch splash screen displaying the English Connect icon and title
/// before seamlessly replacing itself with [HomeScreen] at the root of the stack.
class SplashScreen extends StatefulWidget {
  final Duration displayDuration;

  const SplashScreen({
    super.key,
    this.displayDuration = const Duration(milliseconds: 1450),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _contentFade;
  late final Animation<Offset> _textSlide;
  Timer? _navigationTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.displayDuration,
    )..forward();

    _logoScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );
    _contentFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    // Pre-warm local topic data & Home Rive background silently during splash.
    unawaited(LocalTopicStorage.loadTopics().then((_) {}, onError: (_) {}));
    unawaited(HomeBackgroundPreloader.preload());
    _navigationTimer = Timer(widget.displayDuration, _goNext);
  }

  Future<void> _goNext() async {
    if (_hasNavigated || !mounted) return;
    // Never trigger root transition if another route is already above Splash.
    final isTopRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (!isTopRoute) return;

    _hasNavigated = true;
    _navigationTimer?.cancel();

    final targetRoute =
        GameSettingsService.instance.hasSeenOnboarding
            ? RouteNames.homeView
            : RouteNames.onboardingView;

    if (targetRoute == RouteNames.homeView &&
        HomeBackgroundPreloader.cachedFile == null) {
      try {
        await HomeBackgroundPreloader.preload().timeout(
          const Duration(milliseconds: 500),
        );
      } catch (_) {}
      if (!mounted) return;
    }

    Navigator.of(context).pushNamedAndRemoveUntil(targetRoute, (_) => false);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = ResponsiveUi.of(context);
    final double iconSize = ui.isCompactPhone ? 116 : 136;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: false,
        child: Scaffold(
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _goNext,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF07245C),
                    Color(0xFF0E4D92),
                    Color(0xFF00B4A6),
                  ],
                  stops: [0.0, 0.52, 1.0],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (kIsWeb)
                    // Pre-warm CanvasKit's lazy Noto Color Emoji woff2 subsets
                    // during the 1.45s splash so avatars & emoji badges render
                    // cleanly on frame 0 without tofu boxes on Home/Onboarding.
                    const Positioned(
                      left: 0,
                      top: 0,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: Opacity(
                            opacity: 0.01,
                            child: Text(
                              '🦊🦉🐼🦁🐨🦄🐸🚀🪙🔥👑✨💡🎵🎯🏆🎨🍎🐶🚗⚽🌍📚🎧🧩🃏⚔🎙🔍✍🐉🛍⚙👤🇬🇧🇻🇳',
                              style: TextStyle(fontSize: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: HolidayEffectOverlay(
                      mode: GameSettingsService.instance.holidayEffectMode,
                      showTopGarland: false,
                    ),
                  ),
                  SafeArea(
                    child: SizedBox.expand(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: ui.horizontalPadding + 8,
                          vertical: 24,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Spacer(flex: 3),
                            FadeTransition(
                              opacity: _contentFade,
                              child: ScaleTransition(
                                scale: _logoScale,
                                child: Container(
                                  width: iconSize,
                                  height: iconSize,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF041230)
                                            .withValues(alpha: 0.45),
                                        blurRadius: 32,
                                        offset: const Offset(0, 14),
                                      ),
                                      BoxShadow(
                                        color: const Color(0xFFFFD54F)
                                            .withValues(alpha: 0.22),
                                        blurRadius: 24,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.30),
                                      width: 2.5,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(25.5),
                                    child: Image.asset(
                                      'assets/icons/app_icon.png',
                                      width: iconSize,
                                      height: iconSize,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: const Color(0xFF0E4D92),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.school_rounded,
                                          color: Colors.white,
                                          size: 56,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            FadeTransition(
                              opacity: _contentFade,
                              child: SlideTransition(
                                position: _textSlide,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      Strings.appName,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: ui.isCompactPhone ? 28 : 32,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                        shadows: const [
                                          Shadow(
                                            color: Color(0x45000000),
                                            blurRadius: 10,
                                            offset: Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 300),
                                      child: Text(
                                        Strings.welcomeSubtitle,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.88),
                                          fontSize: 14,
                                          height: 1.35,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            SizedBox(
                              width: 184,
                              child: AnimatedBuilder(
                                animation: _controller,
                                builder: (context, _) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: _controller.value.clamp(0.08, 1.0),
                                      minHeight: 6,
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Color(0xFFFFD54F),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const Spacer(flex: 3),
                            Text(
                              ReleaseNotesSheet.currentVersion,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
