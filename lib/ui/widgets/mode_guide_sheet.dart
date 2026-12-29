import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/coach_mark_overlay.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum GameModeType {
  classic,
  speedBlitz,
  listening,
  wordle,
  matchPairs,
  pkArena,
  speakPicture,
  wordSearch,
  keywordChain,
  sentenceBuilder,
  bossRush,
}

/// Interactive, illustrated How-to-Play guide modal for all 10 game modes.
class ModeGuideSheet extends StatelessWidget {
  final GameModeType mode;
  final VoidCallback? onStartInteractiveTour;

  const ModeGuideSheet({
    super.key,
    required this.mode,
    this.onStartInteractiveTour,
  });

  static Future<void> show(
    BuildContext context,
    GameModeType mode, {
    VoidCallback? onStartInteractiveTour,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => SmoothSheetShell(
            emoji: '📖',
            title: Strings.guideTitle,
            maxWidth: 560,
            builder:
                (_) => ModeGuideSheet(
                  mode: mode,
                  onStartInteractiveTour: onStartInteractiveTour,
                ),
          ),
    );
  }

  /// Displays a tabbed overview sheet so users can browse guides for all 10 modes from Home.
  static Future<void> showAllModes(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => SmoothSheetShell(
            emoji: '📖',
            title: Strings.guideAllModesTitle,
            maxWidth: 620,
            builder: (_) => const _AllModesGuideSheet(),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final ui = ResponsiveUi.of(context);
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: LiquidGlassSurface(
            margin: const EdgeInsets.fromLTRB(12, 16, 12, 12),
            borderRadius: 28,
            blurSigma: 18,
            child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 36),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: theme.textColor.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: Strings.close,
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: theme.textColor.withValues(
                          alpha: 0.08,
                        ),
                        foregroundColor: theme.textColor,
                        minimumSize: const Size(44, 44),
                        padding: EdgeInsets.zero,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ModeGuideContent(mode: mode, theme: theme),
                if (onStartInteractiveTour != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(0, ui.buttonHeight - 4),
                      foregroundColor: _accentFor(mode, theme),
                      side: BorderSide(
                        color: _accentFor(mode, theme).withValues(alpha: 0.55),
                        width: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      onStartInteractiveTour!.call();
                    },
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 19),
                    label: Text(
                      Strings.replayInteractiveTour,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  height: ui.buttonHeight,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentFor(mode, theme),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      Strings.guideGotIt,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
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

  static Color _accentFor(GameModeType mode, ThemeColors theme) {
    switch (mode) {
      case GameModeType.classic:
        return theme.iconColor;
      case GameModeType.speedBlitz:
        return Colors.deepOrange.shade600;
      case GameModeType.listening:
        return Colors.indigo.shade600;
      case GameModeType.wordle:
        return Colors.green.shade600;
      case GameModeType.matchPairs:
        return Colors.teal.shade600;
      case GameModeType.pkArena:
        return Colors.purple.shade700;
      case GameModeType.speakPicture:
        return Colors.pink.shade600;
      case GameModeType.wordSearch:
        return Colors.blue.shade600;
      case GameModeType.keywordChain:
        return Colors.amber.shade700;
      case GameModeType.sentenceBuilder:
        return Colors.amber.shade800;
      case GameModeType.bossRush:
        return Colors.red.shade700;
    }
  }
}

class _AllModesGuideSheet extends StatefulWidget {
  const _AllModesGuideSheet();

  @override
  State<_AllModesGuideSheet> createState() => _AllModesGuideSheetState();
}

class _AllModesGuideSheetState extends State<_AllModesGuideSheet> {
  GameModeType _selected = GameModeType.bossRush;

  String _chipLabel(GameModeType mode) {
    switch (mode) {
      case GameModeType.bossRush:
        return '🐉 ${Strings.modeBossShort}';
      case GameModeType.speakPicture:
        return '🎙️ ${Strings.modeSpeakShort}';
      case GameModeType.pkArena:
        return '⚔️ ${Strings.modePkShort}';
      case GameModeType.wordSearch:
        return '🔍 ${Strings.modeWordSearchShort}';
      case GameModeType.keywordChain:
        return '🔑 ${Strings.keywordColumnLabel}';
      case GameModeType.sentenceBuilder:
        return '✍️ ${Strings.modeSentenceShort}';
      case GameModeType.matchPairs:
        return '🃏 ${Strings.modeMatchShort}';
      case GameModeType.wordle:
        return '🧩 ${Strings.modeWordleShort}';
      case GameModeType.speedBlitz:
        return '⚡ ${Strings.modeBlitzShort}';
      case GameModeType.listening:
        return '🎧 ${Strings.modeListeningShort}';
      case GameModeType.classic:
        return '🎯 ${Strings.modeClassicTitle}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: LiquidGlassSurface(
          margin: const EdgeInsets.fromLTRB(12, 32, 12, 12),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.86,
          ),
          borderRadius: 28,
          blurSigma: 18,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: theme.textColor.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    Icon(Icons.menu_book_rounded, color: theme.iconColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        Strings.guideAllModesTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.textColor,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: Strings.close,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final mode in const [
                      GameModeType.bossRush,
                      GameModeType.speakPicture,
                      GameModeType.pkArena,
                      GameModeType.wordSearch,
                      GameModeType.keywordChain,
                      GameModeType.sentenceBuilder,
                      GameModeType.matchPairs,
                      GameModeType.wordle,
                      GameModeType.speedBlitz,
                      GameModeType.listening,
                      GameModeType.classic,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_chipLabel(mode)),
                          selected: _selected == mode,
                          onSelected: (_) => setState(() => _selected = mode),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: _ModeGuideContent(mode: _selected, theme: theme),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _ModeGuideContent extends StatelessWidget {
  final GameModeType mode;
  final ThemeColors theme;

  const _ModeGuideContent({required this.mode, required this.theme});

  ({
    String emoji,
    String title,
    List<String> steps,
    String tip,
    Color accent,
  })
  _meta() {
    switch (mode) {
      case GameModeType.classic:
        return (
          emoji: '🎯',
          title: Strings.modeClassicTitle,
          steps: [
            'guide_classic_s1'.tr(),
            'guide_classic_s2'.tr(),
            'guide_classic_s3'.tr(),
          ],
          tip: 'guide_classic_tip'.tr(),
          accent: theme.iconColor,
        );
      case GameModeType.speedBlitz:
        return (
          emoji: '⚡',
          title: Strings.modeBlitzTitle,
          steps: [
            'guide_blitz_s1'.tr(),
            'guide_blitz_s2'.tr(),
            'guide_blitz_s3'.tr(),
          ],
          tip: 'guide_blitz_tip'.tr(),
          accent: Colors.deepOrange.shade600,
        );
      case GameModeType.listening:
        return (
          emoji: '🎧',
          title: Strings.modeListeningTitle,
          steps: [
            'guide_listening_s1'.tr(),
            'guide_listening_s2'.tr(),
            'guide_listening_s3'.tr(),
          ],
          tip: 'guide_listening_tip'.tr(),
          accent: Colors.indigo.shade600,
        );
      case GameModeType.wordle:
        return (
          emoji: '🧩',
          title: Strings.modeWordleTitle,
          steps: [
            'guide_wordle_s1'.tr(),
            'guide_wordle_s2'.tr(),
            'guide_wordle_s3'.tr(),
          ],
          tip: 'guide_wordle_tip'.tr(),
          accent: Colors.green.shade600,
        );
      case GameModeType.matchPairs:
        return (
          emoji: '🃏',
          title: Strings.modeMatchTitle,
          steps: [
            'guide_match_s1'.tr(),
            'guide_match_s2'.tr(),
            'guide_match_s3'.tr(),
          ],
          tip: 'guide_match_tip'.tr(),
          accent: Colors.teal.shade600,
        );
      case GameModeType.pkArena:
        return (
          emoji: '⚔️',
          title: Strings.modePkTitle,
          steps: [
            'guide_pk_s1'.tr(),
            'guide_pk_s2'.tr(),
            'guide_pk_s3'.tr(),
          ],
          tip: 'guide_pk_tip'.tr(),
          accent: Colors.purple.shade700,
        );
      case GameModeType.speakPicture:
        return (
          emoji: '🎙️',
          title: Strings.modeSpeakTitle,
          steps: [
            'guide_speak_s1'.tr(),
            'guide_speak_s2'.tr(),
            'guide_speak_s3'.tr(),
          ],
          tip: 'guide_speak_tip'.tr(),
          accent: Colors.pink.shade600,
        );
      case GameModeType.wordSearch:
        return (
          emoji: '🔍',
          title: Strings.modeWordSearchTitle,
          steps: [
            'guide_word_search_s1'.tr(),
            'guide_word_search_s2'.tr(),
            'guide_word_search_s3'.tr(),
          ],
          tip: 'guide_word_search_tip'.tr(),
          accent: Colors.blue.shade600,
        );
      case GameModeType.keywordChain:
        return (
          emoji: '🔑',
          title: Strings.modeKeywordChainTitle,
          steps: [
            'guide_keyword_chain_s1'.tr(),
            'guide_keyword_chain_s2'.tr(),
            'guide_keyword_chain_s3'.tr(),
          ],
          tip: 'guide_keyword_chain_tip'.tr(),
          accent: Colors.amber.shade700,
        );
      case GameModeType.sentenceBuilder:
        return (
          emoji: '✍️',
          title: Strings.modeSentenceTitle,
          steps: [
            'guide_sentence_s1'.tr(),
            'guide_sentence_s2'.tr(),
            'guide_sentence_s3'.tr(),
          ],
          tip: 'guide_sentence_tip'.tr(),
          accent: Colors.amber.shade800,
        );
      case GameModeType.bossRush:
        return (
          emoji: '🐉',
          title: Strings.modeBossTitle,
          steps: [
            'guide_boss_s1'.tr(),
            'guide_boss_s2'.tr(),
            'guide_boss_s3'.tr(),
          ],
          tip: 'guide_boss_tip'.tr(),
          accent: Colors.red.shade700,
        );
    }
  }

  Widget _buildVisualDemo(Color accent) {
    switch (mode) {
      case GameModeType.speakPicture:
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            _miniPill('🔥 What is this called?', Colors.pink.shade600),
            _miniPill('🎙️ "Apple"', Colors.purple.shade700),
            _miniPill('✅ 100%', Colors.green.shade700),
          ],
        );
      case GameModeType.wordSearch:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _miniTile('C', Colors.blue.shade600),
            _miniTile('A', Colors.blue.shade600),
            _miniTile('T', Colors.blue.shade600),
            _miniTile('X', Colors.blueGrey.shade300),
            const SizedBox(width: 8),
            const Text('🐱', style: TextStyle(fontSize: 22)),
          ],
        );
      case GameModeType.keywordChain:
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            _miniTile('S', Colors.teal.shade500),
            _miniTile('U', Colors.amber.shade700),
            _miniTile('N', Colors.teal.shade500),
            const SizedBox(width: 6),
            _miniPill('🔑 ${Strings.keywordColumnLabel}', Colors.amber.shade800),
          ],
        );
      case GameModeType.sentenceBuilder:
        return _miniPill(
          '🍎 "An [ apple ] a day..."',
          Colors.amber.shade900,
        );
      case GameModeType.bossRush:
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            _miniPill('🐉 HP 1000', Colors.red.shade700),
            _miniPill('💥 CRIT x2', Colors.amber.shade800),
            _miniPill('🎁 +120 🪙', Colors.green.shade700),
          ],
        );
      case GameModeType.wordle:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _miniTile('A', Colors.green.shade600),
            _miniTile('P', Colors.amber.shade700),
            _miniTile('P', Colors.green.shade600),
            _miniTile('L', Colors.blueGrey.shade500),
            _miniTile('E', Colors.green.shade600),
          ],
        );
      case GameModeType.matchPairs:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _miniPill('🔊 Apple', accent),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Icon(Icons.compare_arrows_rounded, color: accent),
            ),
            _miniPill('🍎 Quả táo', Colors.green.shade600),
          ],
        );
      case GameModeType.pkArena:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _miniPill('🦊 420', Colors.indigo),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                'VS',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Colors.deepOrange,
                ),
              ),
            ),
            _miniPill('🦉 380', Colors.purple),
          ],
        );
      case GameModeType.speedBlitz:
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            _miniPill('⏱️ 60s', Colors.deepOrange),
            _miniPill('🔥 x3', Colors.amber.shade800),
            _miniPill('+2s', Colors.green.shade700),
          ],
        );
      case GameModeType.listening:
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            _miniPill('🔊 Audio', Colors.indigo),
            _miniPill('🐢 0.6x', Colors.teal),
            _miniPill('❤️❤️❤️', Colors.red.shade600),
          ],
        );
      case GameModeType.classic:
        return const AnimatedWordConnectDemo();
    }
  }

  Widget _miniTile(String ch, Color bg) {
    return Container(
      width: 34,
      height: 34,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        ch,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  Widget _miniPill(String text, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bg.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: bg,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = _meta();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                m.accent.withValues(alpha: 0.18),
                m.accent.withValues(alpha: 0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: m.accent.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(m.emoji, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      m.title,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: theme.textColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildVisualDemo(m.accent),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(m.steps.length, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: m.accent,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    m.steps[i],
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: theme.textColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.amber.shade700.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('💡', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Strings.guideTipLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.tip,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: theme.textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
