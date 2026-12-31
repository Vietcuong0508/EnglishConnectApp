import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/coach_mark_overlay.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:flutter/material.dart';

/// Distinct, non-colliding signature color theme for each of the 11 game modes
/// spaced evenly around the 360° hue wheel so no two modes ever look duplicate.
class ModeSpotlightTheme {
  final String storageKey;
  final Color accentColor;
  final Color haloColor;

  const ModeSpotlightTheme({
    required this.storageKey,
    required this.accentColor,
    required this.haloColor,
  });

  /// Canonical palette map for every [GameModeType].
  static const Map<GameModeType, ModeSpotlightTheme> all = {
    // 0° Crimson Red
    GameModeType.bossRush: ModeSpotlightTheme(
      storageKey: 'boss_rush',
      accentColor: Color(0xFFDC2626),
      haloColor: Color(0xFFF87171),
    ),
    // 21° Blazing Orange
    GameModeType.speedBlitz: ModeSpotlightTheme(
      storageKey: 'speed_blitz',
      accentColor: Color(0xFFEA580C),
      haloColor: Color(0xFFFB923C),
    ),
    // 45° Imperial Amber Gold
    GameModeType.keywordChain: ModeSpotlightTheme(
      storageKey: 'keyword_chain',
      accentColor: Color(0xFFCA8A04),
      haloColor: Color(0xFFFDE047),
    ),
    // 84° Olive Lime
    GameModeType.sentenceBuilder: ModeSpotlightTheme(
      storageKey: 'sentence_builder',
      accentColor: Color(0xFF65A30D),
      haloColor: Color(0xFFA3E635),
    ),
    // 142° Lush Emerald Green
    GameModeType.wordle: ModeSpotlightTheme(
      storageKey: 'wordle',
      accentColor: Color(0xFF15803D),
      haloColor: Color(0xFF4ADE80),
    ),
    // 175° Caribbean Teal
    GameModeType.matchPairs: ModeSpotlightTheme(
      storageKey: 'match_pairs',
      accentColor: Color(0xFF0D9488),
      haloColor: Color(0xFF2DD4BF),
    ),
    // 200° Cerulean Cyan
    GameModeType.wordSearch: ModeSpotlightTheme(
      storageKey: 'word_search',
      accentColor: Color(0xFF0284C7),
      haloColor: Color(0xFF38BDF8),
    ),
    // 221° Royal Cobalt Blue
    GameModeType.classic: ModeSpotlightTheme(
      storageKey: 'classic',
      accentColor: Color(0xFF2563EB),
      haloColor: Color(0xFF60A5FA),
    ),
    // 243° Deep Indigo
    GameModeType.listening: ModeSpotlightTheme(
      storageKey: 'listening',
      accentColor: Color(0xFF4F46E5),
      haloColor: Color(0xFF818CF8),
    ),
    // 271° Electric Violet Purple
    GameModeType.pkArena: ModeSpotlightTheme(
      storageKey: 'pk_arena',
      accentColor: Color(0xFF9333EA),
      haloColor: Color(0xFFC084FC),
    ),
    // 330° Hot Magenta Rose
    GameModeType.speakPicture: ModeSpotlightTheme(
      storageKey: 'speak_picture',
      accentColor: Color(0xFFDB2777),
      haloColor: Color(0xFFF472B6),
    ),
  };

  static ModeSpotlightTheme of(GameModeType mode) => all[mode]!;

  /// Returns the tailored 60fps animated spotlight demo widget for [mode].
  static Widget demoFor(GameModeType mode) {
    final palette = of(mode);
    switch (mode) {
      case GameModeType.wordSearch:
        return AnimatedWordSearchDemo(accent: palette.accentColor);
      case GameModeType.keywordChain:
        return AnimatedKeywordChainDemo(accent: palette.accentColor);
      case GameModeType.speakPicture:
        return AnimatedSpeakChallengeDemo(accent: palette.accentColor);
      case GameModeType.pkArena:
        return AnimatedPkArenaDemo(accent: palette.accentColor);
      case GameModeType.bossRush:
        return AnimatedBossRushDemo(accent: palette.accentColor);
      case GameModeType.sentenceBuilder:
        return AnimatedSentenceBuilderDemo(accent: palette.accentColor);
      case GameModeType.matchPairs:
        return AnimatedMatchPairsDemo(accent: palette.accentColor);
      case GameModeType.wordle:
        return AnimatedWordleDemo(accent: palette.accentColor);
      case GameModeType.speedBlitz:
        return AnimatedSpeedBlitzDemo(accent: palette.accentColor);
      case GameModeType.listening:
        return AnimatedListeningDemo(accent: palette.accentColor);
      case GameModeType.classic:
        return const AnimatedWordConnectDemo();
    }
  }
}

/// Centralized launcher that displays a color-matched animated [CoachMarkOverlay]
/// spotlight tour for any [GameModeType] and persists completion in [GameSettingsService].
class ModeSpotlightLauncher {
  static ({String emoji, String title, String s1, String s2, String s3})
  _copyFor(GameModeType mode) {
    switch (mode) {
      case GameModeType.wordSearch:
        return (
          emoji: '🔍',
          title: Strings.modeWordSearchTitle,
          s1: 'guide_word_search_s1'.tr(),
          s2: 'guide_word_search_s2'.tr(),
          s3: 'guide_word_search_s3'.tr(),
        );
      case GameModeType.keywordChain:
        return (
          emoji: '🔑',
          title: Strings.modeKeywordChainTitle,
          s1: 'guide_keyword_chain_s1'.tr(),
          s2: 'guide_keyword_chain_s2'.tr(),
          s3: 'guide_keyword_chain_s3'.tr(),
        );
      case GameModeType.speakPicture:
        return (
          emoji: '🎙️',
          title: Strings.modeSpeakTitle,
          s1: 'guide_speak_s1'.tr(),
          s2: 'guide_speak_s2'.tr(),
          s3: 'guide_speak_s3'.tr(),
        );
      case GameModeType.pkArena:
        return (
          emoji: '⚔️',
          title: Strings.modePkTitle,
          s1: 'guide_pk_s1'.tr(),
          s2: 'guide_pk_s2'.tr(),
          s3: 'guide_pk_s3'.tr(),
        );
      case GameModeType.bossRush:
        return (
          emoji: '🐉',
          title: Strings.modeBossTitle,
          s1: 'guide_boss_s1'.tr(),
          s2: 'guide_boss_s2'.tr(),
          s3: 'guide_boss_s3'.tr(),
        );
      case GameModeType.sentenceBuilder:
        return (
          emoji: '✍️',
          title: Strings.modeSentenceTitle,
          s1: 'guide_sentence_s1'.tr(),
          s2: 'guide_sentence_s2'.tr(),
          s3: 'guide_sentence_s3'.tr(),
        );
      case GameModeType.matchPairs:
        return (
          emoji: '🃏',
          title: Strings.modeMatchTitle,
          s1: 'guide_match_s1'.tr(),
          s2: 'guide_match_s2'.tr(),
          s3: 'guide_match_s3'.tr(),
        );
      case GameModeType.wordle:
        return (
          emoji: '🧩',
          title: Strings.modeWordleTitle,
          s1: 'guide_wordle_s1'.tr(),
          s2: 'guide_wordle_s2'.tr(),
          s3: 'guide_wordle_s3'.tr(),
        );
      case GameModeType.speedBlitz:
        return (
          emoji: '⚡',
          title: Strings.modeBlitzTitle,
          s1: 'guide_blitz_s1'.tr(),
          s2: 'guide_blitz_s2'.tr(),
          s3: 'guide_blitz_s3'.tr(),
        );
      case GameModeType.listening:
        return (
          emoji: '🎧',
          title: Strings.modeListeningTitle,
          s1: 'guide_listening_s1'.tr(),
          s2: 'guide_listening_s2'.tr(),
          s3: 'guide_listening_s3'.tr(),
        );
      case GameModeType.classic:
        return (
          emoji: '🎯',
          title: Strings.modeClassicTitle,
          s1: Strings.tourGamePromptDesc,
          s2: Strings.tourGameWheelDesc,
          s3: Strings.tourGameActionsDesc,
        );
    }
  }

  /// Launches the 3-step animated spotlight tour for [mode] targeting real
  /// live screen controls ([step1Key], [step2Key], [step3Key]).
  static Future<void> showForMode(
    BuildContext context, {
    required GameModeType mode,
    required GlobalKey step1Key,
    required GlobalKey step2Key,
    required GlobalKey step3Key,
    bool step2Circle = false,
    bool step3Circle = false,
    bool markSeen = true,
  }) async {
    final palette = ModeSpotlightTheme.of(mode);
    final copy = _copyFor(mode);

    final steps = <CoachMarkStep>[
      CoachMarkStep(
        targetKey: step1Key,
        emoji: copy.emoji,
        title: copy.title,
        description: copy.s1,
        spotlightPadding: 8,
        accentColor: palette.accentColor,
        haloColor: palette.haloColor,
      ),
      CoachMarkStep(
        targetKey: step2Key,
        emoji: copy.emoji,
        title: 'spotlight_step_play'.tr(),
        description: copy.s2,
        isCircle: step2Circle,
        spotlightPadding: 8,
        visualDemo: ModeSpotlightTheme.demoFor(mode),
        accentColor: palette.accentColor,
        haloColor: palette.haloColor,
      ),
      CoachMarkStep(
        targetKey: step3Key,
        emoji: '✨',
        title: 'spotlight_step_master'.tr(),
        description: copy.s3,
        isCircle: step3Circle,
        spotlightPadding: 8,
        accentColor: palette.accentColor,
        haloColor: palette.haloColor,
      ),
    ];

    await CoachMarkOverlay.show(
      context,
      steps: steps,
      accentColor: palette.accentColor,
      haloColor: palette.haloColor,
      onComplete:
          markSeen
              ? () => GameSettingsService.instance.setModeTourSeen(
                palette.storageKey,
                true,
              )
              : null,
    );
  }
}

/// Reusable State mixin providing race-free first-visit auto-scheduling and
/// 1-tap replay of color-matched animated spotlight tours for any game mode.
mixin ModeSpotlightMixin<T extends StatefulWidget> on State<T> {
  final GlobalKey spotlightStep1Key = GlobalKey();
  final GlobalKey spotlightStep2Key = GlobalKey();
  final GlobalKey spotlightStep3Key = GlobalKey();

  bool _modeTourScheduled = false;
  bool _modeTourRunning = false;

  void scheduleModeSpotlightOnce(
    GameModeType mode, {
    bool step2Circle = false,
    bool step3Circle = false,
  }) {
    final storageKey = ModeSpotlightTheme.of(mode).storageKey;
    if (_modeTourScheduled ||
        _modeTourRunning ||
        GameSettingsService.instance.hasSeenModeTour(storageKey)) {
      return;
    }
    _modeTourScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 420));
      if (!mounted ||
          _modeTourRunning ||
          GameSettingsService.instance.hasSeenModeTour(storageKey)) {
        return;
      }
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      await launchModeSpotlight(
        mode,
        step2Circle: step2Circle,
        step3Circle: step3Circle,
      );
    });
  }

  Future<void> launchModeSpotlight(
    GameModeType mode, {
    bool step2Circle = false,
    bool step3Circle = false,
  }) async {
    if (_modeTourRunning || !mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    _modeTourRunning = true;
    try {
      await ModeSpotlightLauncher.showForMode(
        context,
        mode: mode,
        step1Key: spotlightStep1Key,
        step2Key: spotlightStep2Key,
        step3Key: spotlightStep3Key,
        step2Circle: step2Circle,
        step3Circle: step3Circle,
      );
    } finally {
      _modeTourRunning = false;
    }
  }
}

/// 1. Word Search Demo: animated crossing diagonal + horizontal capsules ("đè chữ").
class AnimatedWordSearchDemo extends StatefulWidget {
  final Color accent;
  const AnimatedWordSearchDemo({super.key, required this.accent});

  @override
  State<AnimatedWordSearchDemo> createState() => _AnimatedWordSearchDemoState();
}

class _AnimatedWordSearchDemoState extends State<AnimatedWordSearchDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const grid = [
      ['C', 'O', 'P', 'R'],
      ['B', 'A', 'R', 'T'],
      ['M', 'N', 'T', 'E'],
    ];
    return RepaintBoundary(
      child: Container(
        height: 82,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = _ctrl.value;
            final diagSteps = (t * 4.2).clamp(0.0, 3.0);
            final crossOn = t > 0.52;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 112,
                  height: 64,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(3, (r) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(4, (c) {
                          final isDiag = r == c && r < diagSteps;
                          final isHoriz = crossOn && r == 1 && c >= 1 && c <= 3;
                          final isShared = isDiag && isHoriz;
                          final bg =
                              isShared
                                  ? Colors.deepPurple.shade500
                                  : isDiag
                                  ? widget.accent
                                  : isHoriz
                                  ? Colors.teal.shade500
                                  : Colors.white.withValues(alpha: 0.85);
                          final fg =
                              (isDiag || isHoriz)
                                  ? Colors.white
                                  : Colors.blueGrey.shade800;
                          return Container(
                            width: 24,
                            height: 19,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              grid[r][c],
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: fg,
                              ),
                            ),
                          );
                        }),
                      );
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _miniTag('↘ CAT', widget.accent),
                    const SizedBox(height: 5),
                    _miniTag(
                      '→ ART',
                      crossOn
                          ? Colors.teal.shade600
                          : Colors.blueGrey.shade400,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _miniTag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.55)),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w900,
        color: color,
      ),
    ),
  );
}

/// 2. Keyword Chain Demo: staggered rows lighting up a golden vertical keyword column.
class AnimatedKeywordChainDemo extends StatefulWidget {
  final Color accent;
  const AnimatedKeywordChainDemo({super.key, required this.accent});

  @override
  State<AnimatedKeywordChainDemo> createState() =>
      _AnimatedKeywordChainDemoState();
}

class _AnimatedKeywordChainDemoState extends State<AnimatedKeywordChainDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const rows = [
      (offset: 0, word: 'SKY', anchor: 1), // K
      (offset: 0, word: 'PEN', anchor: 1), // E
      (offset: 1, word: 'YES', anchor: 0), // Y
    ];
    return RepaintBoundary(
      child: Container(
        height: 84,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.34)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final solvedCount = (_ctrl.value * 4).floor().clamp(0, 3);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(3, (r) {
                    final row = rows[r];
                    final solved = r < solvedCount;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (row.offset > 0) SizedBox(width: row.offset * 24.0),
                        ...List.generate(row.word.length, (i) {
                          final isKeyCol = i == row.anchor;
                          final bg =
                              solved && isKeyCol
                                  ? widget.accent
                                  : solved
                                  ? const Color(0xFF10B981)
                                  : isKeyCol
                                  ? widget.accent.withValues(alpha: 0.22)
                                  : Colors.white.withValues(alpha: 0.85);
                          return Container(
                            width: 21,
                            height: 20,
                            margin: const EdgeInsets.only(right: 3),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color:
                                    isKeyCol
                                        ? widget.accent
                                        : Colors.black12,
                                width: isKeyCol ? 1.6 : 1,
                              ),
                            ),
                            child: Text(
                              solved ? row.word[i] : '',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  }),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: widget.accent.withValues(
                      alpha: solvedCount == 3 ? 0.95 : 0.16,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.vpn_key_rounded,
                        size: 14,
                        color: solvedCount == 3 ? Colors.white : widget.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'KEY',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                          color:
                              solvedCount == 3 ? Colors.white : widget.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 3. Speak Picture Demo: pulsing voice rings + accuracy bar.
class AnimatedSpeakChallengeDemo extends StatefulWidget {
  final Color accent;
  const AnimatedSpeakChallengeDemo({super.key, required this.accent});

  @override
  State<AnimatedSpeakChallengeDemo> createState() =>
      _AnimatedSpeakChallengeDemoState();
}

class _AnimatedSpeakChallengeDemoState extends State<AnimatedSpeakChallengeDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = _ctrl.value;
            final wave = 0.5 + 0.5 * math.sin(t * math.pi * 2);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accent,
                    boxShadow: [
                      BoxShadow(
                        color: widget.accent.withValues(alpha: 0.35 + wave * 0.35),
                        blurRadius: 8 + wave * 10,
                        spreadRadius: wave * 4,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.mic_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '"It is called Apple!"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: widget.accent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(7, (i) {
                          final h =
                              8 +
                              14 *
                                  (0.5 +
                                      0.5 *
                                          math.sin(t * math.pi * 4 + i * 0.8));
                          return Container(
                            width: 4,
                            height: h,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              color: widget.accent,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 4. PK Arena 1v1 Demo: live racing score bars (YOU vs BOT).
class AnimatedPkArenaDemo extends StatefulWidget {
  final Color accent;
  const AnimatedPkArenaDemo({super.key, required this.accent});

  @override
  State<AnimatedPkArenaDemo> createState() => _AnimatedPkArenaDemoState();
}

class _AnimatedPkArenaDemoState extends State<AnimatedPkArenaDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = Curves.easeInOut.transform(_ctrl.value);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _raceBar('YOU', 0.45 + 0.50 * t, widget.accent),
                const SizedBox(height: 8),
                _raceBar('BOT', 0.35 + 0.30 * t, Colors.blueGrey.shade500),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _raceBar(String label, double ratio, Color color) => Row(
    children: [
      SizedBox(
        width: 34,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 9,
            backgroundColor: color.withValues(alpha: 0.16),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ),
    ],
  );
}

/// 5. Boss Rush Demo: Boss HP bar taking animated critical damage.
class AnimatedBossRushDemo extends StatefulWidget {
  final Color accent;
  const AnimatedBossRushDemo({super.key, required this.accent});

  @override
  State<AnimatedBossRushDemo> createState() => _AnimatedBossRushDemoState();
}

class _AnimatedBossRushDemoState extends State<AnimatedBossRushDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final hp = (1.0 - _ctrl.value * 0.85).clamp(0.15, 1.0);
            final crit = _ctrl.value > 0.45 && _ctrl.value < 0.75;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 16,
                          color: widget.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'BOSS HP',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: widget.accent,
                          ),
                        ),
                      ],
                    ),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 120),
                      opacity: crit ? 1.0 : 0.25,
                      child: Text(
                        'CRIT! -35',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: hp,
                    minHeight: 10,
                    backgroundColor: widget.accent.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(widget.accent),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 6. Sentence Builder Demo: word chip snapping smoothly into sentence blank.
class AnimatedSentenceBuilderDemo extends StatefulWidget {
  final Color accent;
  const AnimatedSentenceBuilderDemo({super.key, required this.accent});

  @override
  State<AnimatedSentenceBuilderDemo> createState() =>
      _AnimatedSentenceBuilderDemoState();
}

class _AnimatedSentenceBuilderDemoState
    extends State<AnimatedSentenceBuilderDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final filled = _ctrl.value > 0.45;
            return Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.center,
                spacing: 6,
                children: [
                  const Text(
                    'An',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          filled
                              ? widget.accent
                              : Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: widget.accent, width: 1.5),
                    ),
                    child: Text(
                      filled ? 'apple' : '_____',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: filled ? Colors.white : widget.accent,
                      ),
                    ),
                  ),
                  const Text(
                    'a day!',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 7. Match Pairs Demo: visual & word tiles pairing up and turning emerald.
class AnimatedMatchPairsDemo extends StatefulWidget {
  final Color accent;
  const AnimatedMatchPairsDemo({super.key, required this.accent});

  @override
  State<AnimatedMatchPairsDemo> createState() => _AnimatedMatchPairsDemoState();
}

class _AnimatedMatchPairsDemoState extends State<AnimatedMatchPairsDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = _ctrl.value;
            final firstPicked = t > 0.2;
            final matched = t > 0.55;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _tile('Sun', firstPicked || matched, matched),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    matched ? Icons.check_circle_rounded : Icons.link_rounded,
                    color: matched ? const Color(0xFF10B981) : widget.accent,
                    size: 20,
                  ),
                ),
                _tile('Mặt trời', matched, matched),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tile(String label, bool active, bool matched) => AnimatedContainer(
    duration: const Duration(milliseconds: 160),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color:
          matched
              ? const Color(0xFF10B981)
              : active
              ? widget.accent
              : Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: matched ? const Color(0xFF059669) : widget.accent,
      ),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w900,
        color: (active || matched) ? Colors.white : widget.accent,
      ),
    ),
  );
}

/// 8. Wordle Demo: tiles flipping sequentially into Green / Gold / Slate feedback.
class AnimatedWordleDemo extends StatefulWidget {
  final Color accent;
  const AnimatedWordleDemo({super.key, required this.accent});

  @override
  State<AnimatedWordleDemo> createState() => _AnimatedWordleDemoState();
}

class _AnimatedWordleDemoState extends State<AnimatedWordleDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const letters = ['P', 'L', 'A', 'N', 'T'];
    final colors = [
      widget.accent,
      const Color(0xFFD97706),
      Colors.blueGrey.shade500,
      widget.accent,
      widget.accent,
    ];
    return RepaintBoundary(
      child: Container(
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final revealed = (_ctrl.value * 6.5).floor();
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(letters.length, (i) {
                final on = i < revealed;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 34,
                  height: 36,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? colors[i] : Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: on ? colors[i] : widget.accent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    letters[i],
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: on ? Colors.white : Colors.blueGrey.shade800,
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

/// 9. Speed Blitz Demo: fast countdown bar + rising x2/x3 combo multiplier.
class AnimatedSpeedBlitzDemo extends StatefulWidget {
  final Color accent;
  const AnimatedSpeedBlitzDemo({super.key, required this.accent});

  @override
  State<AnimatedSpeedBlitzDemo> createState() => _AnimatedSpeedBlitzDemoState();
}

class _AnimatedSpeedBlitzDemoState extends State<AnimatedSpeedBlitzDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final mult = _ctrl.value < 0.35 ? 1 : (_ctrl.value < 0.7 ? 2 : 3);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bolt_rounded, size: 16, color: widget.accent),
                        const SizedBox(width: 4),
                        Text(
                          '60s BLITZ',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: widget.accent,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: widget.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'x$mult COMBO',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: 1.0 - _ctrl.value * 0.7,
                    minHeight: 8,
                    backgroundColor: widget.accent.withValues(alpha: 0.18),
                    valueColor: AlwaysStoppedAnimation<Color>(widget.accent),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 10. Listening Quiz Demo: pulsing audio speaker waves selecting the right answer.
class AnimatedListeningDemo extends StatefulWidget {
  final Color accent;
  const AnimatedListeningDemo({super.key, required this.accent});

  @override
  State<AnimatedListeningDemo> createState() => _AnimatedListeningDemoState();
}

class _AnimatedListeningDemoState extends State<AnimatedListeningDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.30)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = _ctrl.value;
            final pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2);
            final picked = t > 0.52;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accent,
                    boxShadow: [
                      BoxShadow(
                        color: widget.accent.withValues(alpha: 0.28 + pulse * 0.35),
                        blurRadius: 6 + pulse * 8,
                        spreadRadius: pulse * 3,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: widget.accent,
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color:
                        picked
                            ? const Color(0xFF10B981)
                            : Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: picked ? const Color(0xFF059669) : widget.accent,
                    ),
                  ),
                  child: Text(
                    picked ? 'Ocean ✓' : 'Ocean',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: picked ? Colors.white : widget.accent,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
