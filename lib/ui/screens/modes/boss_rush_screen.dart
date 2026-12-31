import 'dart:async';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/widgets/ad_banner_placeholder.dart';
import 'package:english_connect/ui/widgets/firework_effect.dart';
import 'package:english_connect/ui/widgets/game_juice_fx.dart';
import 'package:english_connect/ui/widgets/mode_guide_sheet.dart';
import 'package:english_connect/ui/widgets/mode_spotlight_demos.dart';
import 'package:english_connect/ui/widgets/word_visual_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

enum _BossSkillType { visual, audio, sentence, blitz }

class _BossStageData {
  final WordModel target;
  final List<WordModel> options;
  final _BossSkillType skill;

  const _BossStageData({
    required this.target,
    required this.options,
    required this.skill,
  });
}

/// Signature Special Mode: Boss Rush Survival Tower!
/// 10 hybrid stages rotating across Visual ("What is this?"), Audio, Sentence Context,
/// and Speed attacks with Boss HP bar, Critical x2 hits, Shield Auto-Revive, and Treasure Chest.
class BossRushScreen extends StatefulWidget {
  final String? topicName;
  final WordDifficulty? difficulty;

  const BossRushScreen({super.key, this.topicName, this.difficulty});

  @override
  State<BossRushScreen> createState() => _BossRushScreenState();
}

class _BossRushScreenState extends State<BossRushScreen>
    with ModeSpotlightMixin<BossRushScreen> {
  static const int _totalStages = 10;
  static const int _maxHearts = 3;

  final Random _random = Random();
  final RandomWordService _wordService = RandomWordService();
  final FlutterTts _tts = FlutterTts();
  late ConfettiController _leftConfetti;
  late ConfettiController _rightConfetti;

  Timer? _stageTimer;
  Timer? _advanceTimer;

  bool _isLoading = true;
  bool _isFinished = false;
  bool _defeatedBoss = false;
  bool _locked = false;
  bool _usedAutoShield = false;
  bool _lastHitWasCrit = false;
  bool _showShieldBanner = false;

  List<_BossStageData> _stages = [];
  int _stageIndex = 0;
  int _hearts = _maxHearts;
  int _combo = 0;
  int _critCount = 0;
  int _bossHp = _totalStages * 100;
  int _remainingMs = 12000;
  int _stageDurationMs = 12000;
  final ValueNotifier<double> _timeProgressNotifier = ValueNotifier<double>(1.0);
  final JuiceBurstController _juiceController = JuiceBurstController();
  int _bossHitShake = 0;
  int _wrongShake = 0;
  int? _selectedOption;

  int _rewardCoins = 0;
  int _rewardXp = 0;

  _BossStageData? get _currentStage =>
      _stages.isNotEmpty && _stageIndex < _stages.length
          ? _stages[_stageIndex]
          : null;

  ({String emoji, String name, Color color}) get _currentBossMeta {
    if (_stageIndex >= 9) {
      return (emoji: '🐉', name: 'Lexicon Dragon', color: Colors.red.shade700);
    }
    if (_stageIndex >= 6) {
      return (emoji: '🦾', name: 'Cyber Titan', color: Colors.deepPurple.shade700);
    }
    if (_stageIndex >= 3) {
      return (emoji: '🧙‍♂️', name: 'Word Warlock', color: Colors.indigo.shade700);
    }
    return (emoji: '🐺', name: 'Shadow Wolf', color: Colors.deepOrange.shade700);
  }

  @override
  void initState() {
    super.initState();
    _leftConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _rightConfetti = ConfettiController(duration: const Duration(seconds: 2));
    _startTower();
  }

  @override
  void dispose() {
    _stageTimer?.cancel();
    _advanceTimer?.cancel();
    _timeProgressNotifier.dispose();
    _juiceController.dispose();
    _tts.stop().catchError((_) => null);
    _leftConfetti.dispose();
    _rightConfetti.dispose();
    super.dispose();
  }

  Future<void> _startTower() async {
    _stageTimer?.cancel();
    _advanceTimer?.cancel();

    setState(() {
      _isLoading = true;
      _isFinished = false;
      _defeatedBoss = false;
      _locked = false;
      _usedAutoShield = false;
      _lastHitWasCrit = false;
      _showShieldBanner = false;
      _stageIndex = 0;
      _hearts = _maxHearts;
      _combo = 0;
      _critCount = 0;
      _bossHp = _totalStages * 100;
      _selectedOption = null;
      _rewardCoins = 0;
      _rewardXp = 0;
    });

    var pool = await _wordService.getWordPool(
      topicName: widget.topicName,
      difficulty: widget.difficulty,
    );
    if (pool.length < 12) {
      pool = await _wordService.getWordPool();
    }

    // Build 10 escalating stages (easy -> medium -> hard if no fixed difficulty)
    final easy =
        pool.where((w) => w.difficulty == WordDifficulty.easy).toList()
          ..shuffle(_random);
    final med =
        pool.where((w) => w.difficulty == WordDifficulty.medium).toList()
          ..shuffle(_random);
    final hard =
        pool.where((w) => w.difficulty == WordDifficulty.hard).toList()
          ..shuffle(_random);
    final allShuffled = List<WordModel>.from(pool)..shuffle(_random);

    final targets = <WordModel>[];
    final usedWords = <String>{};

    void addFrom(List<WordModel> source, int count) {
      for (final w in source) {
        if (targets.length >= _totalStages || count <= 0) break;
        if (usedWords.add(w.word.toLowerCase())) {
          targets.add(w);
          count--;
        }
      }
    }

    addFrom(easy, 3);
    addFrom(med, 4);
    addFrom(hard, 3);
    addFrom(allShuffled, _totalStages - targets.length);

    final stages = <_BossStageData>[];
    const skills = _BossSkillType.values;

    for (int i = 0; i < targets.length; i++) {
      final target = targets[i];
      var skill = skills[i % skills.length];
      if (skill == _BossSkillType.sentence &&
          (target.example ?? '').trim().isEmpty) {
        skill = _BossSkillType.visual;
      }

      final distractors = <WordModel>[];
      final used = <String>{
        target.word.trim().toLowerCase(),
        target.meaning.trim().toLowerCase(),
      };
      final candidates = List<WordModel>.from(pool)..shuffle(_random);
      for (final c in candidates) {
        if (distractors.length >= 3) break;
        final wKey = c.word.trim().toLowerCase();
        final mKey = c.meaning.trim().toLowerCase();
        if (mKey.isNotEmpty && !used.contains(wKey) && !used.contains(mKey)) {
          used.add(wKey);
          used.add(mKey);
          distractors.add(c);
        }
      }
      final options = [target, ...distractors]..shuffle(_random);
      stages.add(_BossStageData(target: target, options: options, skill: skill));
    }

    if (!mounted) return;
    _stages = stages;
    setState(() => _isLoading = false);
    if (_stages.isNotEmpty) {
      _beginStage(0);
    }
  }

  void _beginStage(int idx) {
    _stageTimer?.cancel();
    _advanceTimer?.cancel();
    if (idx < 0 || idx >= _stages.length) return;

    final isBossRage = idx == 2 || idx == 5 || idx == 8 || idx == 9;
    final duration = isBossRage ? 9000 : 12000;
    _stageDurationMs = duration;
    _remainingMs = duration;
    _timeProgressNotifier.value = 1.0;

    setState(() {
      _stageIndex = idx;
      _selectedOption = null;
      _locked = false;
      _lastHitWasCrit = false;
      _showShieldBanner = false;
    });

    final stage = _currentStage;
    if (stage != null && stage.skill == _BossSkillType.audio) {
      _speakText(stage.target.word);
    }

    _stageTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _isFinished || _locked) return;
      if (_remainingMs <= 100) {
        _remainingMs = 0;
        _timeProgressNotifier.value = 0.0;
        _handleWrong();
      } else {
        _remainingMs -= 100;
        _timeProgressNotifier.value =
            (_remainingMs / _stageDurationMs).clamp(0.0, 1.0);
      }
    });
  }

  Future<void> _speakText(String text, {bool slow = false}) async {
    if (text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage('en-US');
      final baseRate = GameSettingsService.instance.speechRate;
      await _tts.setSpeechRate(
        slow ? (baseRate * 0.6).clamp(0.2, 0.45) : baseRate,
      );
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> _playFeedback(bool correct) {
    return SoundEffectsService.instance.playFeedback(correct: correct);
  }

  String _maskedSentence(WordModel w) {
    final ex = (w.example ?? '').trim();
    final escaped = RegExp.escape(w.word.trim());
    return ex.replaceFirst(RegExp(escaped, caseSensitive: false), '_______');
  }

  Future<void> _onPickOption(int idx) async {
    final stage = _currentStage;
    if (_locked || _isFinished || stage == null) return;

    _stageTimer?.cancel();
    final isCorrect = stage.options[idx].word == stage.target.word;
    setState(() {
      _locked = true;
      _selectedOption = idx;
    });

    if (isCorrect) {
      _playFeedback(true);
      final elapsedMs = _stageDurationMs - _remainingMs;
      final isCrit = elapsedMs <= 3000 || _combo >= 2;
      setState(() {
        _combo++;
        _bossHitShake++;
        _lastHitWasCrit = isCrit;
        if (isCrit) _critCount++;
        _bossHp = (_bossHp - 100).clamp(0, _totalStages * 100);
      });
      _juiceController.burst(
        label: isCrit ? '💥 CRIT! -100 (+5 🪙)' : '⚔️ -100 HP',
        color: isCrit ? Colors.amber.shade700 : const Color(0xFFDC2626),
        alignment: const Alignment(0, -0.42),
      );

      await PlayerStatsService.instance.recordCorrectWord(
        stage.target.word,
        difficulty: stage.target.difficulty,
      );
      if (isCrit) {
        await MonetizationService.instance.addCoins(5);
      }
      if (!mounted) return;

      _advanceTimer?.cancel();
      _advanceTimer = Timer(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        if (_stageIndex >= _stages.length - 1) {
          _finishTower(victory: true);
        } else {
          _beginStage(_stageIndex + 1);
        }
      });
    } else {
      await _handleWrong();
    }
  }

  Future<void> _handleWrong() async {
    _stageTimer?.cancel();
    _playFeedback(false);
    await PlayerStatsService.instance.recordWrongAttempt();

    int nextHearts = _hearts - 1;
    bool shieldTriggered = false;

    // Real Shop synergy: consume 1 Streak Freeze Shield to auto-revive once!
    if (nextHearts <= 0 &&
        !_usedAutoShield &&
        MonetizationService.instance.streakFreezes > 0) {
      final consumed = await MonetizationService.instance.consumeStreakFreeze();
      if (consumed) {
        _usedAutoShield = true;
        nextHearts = 1;
        shieldTriggered = true;
      }
    }

    if (!mounted) return;
    setState(() {
      _locked = true;
      _combo = 0;
      _wrongShake++;
      _hearts = nextHearts.clamp(0, _maxHearts);
      _showShieldBanner = shieldTriggered;
    });
    _juiceController.burst(
      label: shieldTriggered ? '🛡️ SHIELD!' : '💔 -1 ❤️',
      color: shieldTriggered ? Colors.teal.shade600 : Colors.red.shade700,
      alignment: const Alignment(0, -0.25),
      showParticles: shieldTriggered,
    );

    _advanceTimer = Timer(
      Duration(milliseconds: shieldTriggered ? 1600 : 1050),
      () {
        if (!mounted) return;
        if (_hearts <= 0) {
          _finishTower(victory: false);
        } else if (_stageIndex >= _stages.length - 1) {
          _finishTower(victory: true);
        } else {
          _beginStage(_stageIndex + 1);
        }
      },
    );
  }

  Future<void> _finishTower({required bool victory}) async {
    _stageTimer?.cancel();
    _advanceTimer?.cancel();
    if (_isFinished) return;

    final cleared = victory ? _stages.length : _stageIndex;
    final reward = await PlayerStatsService.instance.recordBossRushFinished(
      stagesCleared: cleared,
      defeatedFinalBoss: victory,
    );
    if (!mounted) return;

    setState(() {
      _defeatedBoss = victory;
      _rewardCoins = reward.coins;
      _rewardXp = reward.xp;
      _isFinished = true;
    });

    if (victory) {
      _leftConfetti.play();
      _rightConfetti.play();
    }
  }

  String _skillBanner(_BossSkillType skill) {
    switch (skill) {
      case _BossSkillType.visual:
        return Strings.bossSkillVisual;
      case _BossSkillType.audio:
        return Strings.bossSkillAudio;
      case _BossSkillType.sentence:
        return Strings.bossSkillSentence;
      case _BossSkillType.blitz:
        return Strings.bossSkillBlitz;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final ui = ResponsiveUi.of(context);

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: theme.backgroundGradient),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            centerTitle: true,
            title: Text(Strings.modeBossTitle),
            actions: [
              IconButton(
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed:
                    () => ModeGuideSheet.show(
                      context,
                      GameModeType.bossRush,
                      onStartInteractiveTour:
                          () => launchModeSpotlight(GameModeType.bossRush),
                    ),
              ),
              IconButton(
                tooltip: Strings.playAgain,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _startTower,
              ),
            ],
          ),
          body: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child:
                  _isLoading
                      ? ScreenLoadingView(
                        key: const ValueKey('loading'),
                        emoji: '🐉',
                        title: Strings.modeBossTitle,
                      )
                      : _isFinished
                      ? KeyedSubtree(
                        key: const ValueKey('summary'),
                        child: _buildResult(theme),
                      )
                      : KeyedSubtree(
                        key: const ValueKey('play'),
                        child: _buildBattle(theme, ui),
                      ),
            ),
          ),
        ),
        FireworksEffect(
          leftController: _leftConfetti,
          rightController: _rightConfetti,
        ),
        JuiceBurstOverlay(controller: _juiceController),
      ],
    );
  }

  Widget _buildBattle(ThemeColors theme, ResponsiveUi ui) {
    final stage = _currentStage;
    if (stage == null) return const SizedBox.shrink();
    scheduleModeSpotlightOnce(GameModeType.bossRush);
    final boss = _currentBossMeta;
    final hpFraction = (_bossHp / (_totalStages * 100)).clamp(0.0, 1.0);
    final isMeaningOptions = stage.skill == _BossSkillType.blitz;

    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ui.contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  ui.horizontalPadding,
                  4,
                  ui.horizontalPadding,
                  12,
                ),
                child: Column(
                  children: [
                    // Boss HUD Card (recoils on hit + smoothly drains HP)
                    JuiceShake(
                      trigger: _bossHitShake,
                      amplitude: 7.5,
                      child: Container(
                        key: spotlightStep1Key,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              boss.color,
                              Color.lerp(boss.color, Colors.black, 0.35)!,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: boss.color.withValues(alpha: 0.38),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  boss.emoji,
                                  style: const TextStyle(fontSize: 34),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${boss.name} • ${Strings.bossStage} ${_stageIndex + 1}/$_totalStages',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      JuiceSmoothProgressBar(
                                        value: hpFraction,
                                        minHeight: 9,
                                        backgroundColor: Colors.white24,
                                        color: const Color(0xFFFACC15),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(width: 10),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(_maxHearts, (i) {
                                  return Icon(
                                    i < _hearts
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color:
                                        i < _hearts
                                            ? Colors.redAccent.shade100
                                            : Colors.white30,
                                    size: 20,
                                  );
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: ValueListenableBuilder<double>(
                              valueListenable: _timeProgressNotifier,
                              builder: (_, fraction, __) {
                                return LinearProgressIndicator(
                                  minHeight: 5,
                                  value: fraction,
                                  backgroundColor: Colors.white24,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    fraction < 0.3
                                        ? Colors.redAccent
                                        : Colors.cyanAccent,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),

                    if (_lastHitWasCrit)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '💥 ${Strings.bossCrit} (+5 🪙)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),

                    if (_showShieldBanner)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade700,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            Strings.bossShieldSaved,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 12),

                    // Dynamic Hybrid Challenge Prompt Card
                    JuiceShake(
                      key: spotlightStep3Key,
                      trigger: _wrongShake,
                      child: JuiceCardSwitcher(
                        child: Container(
                          key: ValueKey<int>(_stageIndex),
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: LiquidGlassSurface.decoration(
                            context,
                            theme,
                            borderRadius: 22,
                            borderColor: boss.color.withValues(alpha: 0.45),
                            borderWidth: 1.8,
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: boss.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _skillBanner(stage.skill),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: boss.color,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildPromptBySkill(stage, theme, ui),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4 Ergonomic Options
                    Expanded(
                      child: ListView.separated(
                        key: spotlightStep2Key,
                        itemCount: stage.options.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final opt = stage.options[idx];
                          final isTarget = opt.word == stage.target.word;
                          final isSelected = _selectedOption == idx;

                          Color bg = theme.cardColor.withValues(alpha: 0.96);
                          Color border = theme.borderColor.withValues(
                            alpha: 0.4,
                          );
                          if (_locked && isTarget) {
                            bg = Colors.green.shade50;
                            border = Colors.green.shade600;
                          } else if (_locked && isSelected) {
                            bg = Colors.red.shade50;
                            border = Colors.red.shade600;
                          }

                          return Material(
                            color: bg,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _locked ? null : () => _onPickOption(idx),
                              child: Container(
                                constraints: BoxConstraints(
                                  minHeight: ui.buttonHeight + 4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: border,
                                    width:
                                        _locked && (isTarget || isSelected)
                                            ? 2.2
                                            : 1.4,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    if (isMeaningOptions ||
                                        stage.skill == _BossSkillType.audio) ...[
                                      WordVisualCard(
                                        word: opt.word,
                                        meaning: opt.meaning,
                                        size: WordVisualSize.compact,
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: Text(
                                        isMeaningOptions
                                            ? opt.meaning
                                            : opt.word,
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.bold,
                                          color: theme.textColor,
                                        ),
                                      ),
                                    ),
                                    if (_locked && isTarget)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: Colors.green.shade700,
                                      )
                                    else if (_locked && isSelected)
                                      Icon(
                                        Icons.cancel_rounded,
                                        color: Colors.red.shade700,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const AdBannerPlaceholder(),
      ],
    );
  }

  Widget _buildPromptBySkill(
    _BossStageData stage,
    ThemeColors theme,
    ResponsiveUi ui,
  ) {
    switch (stage.skill) {
      case _BossSkillType.visual:
        return Column(
          children: [
            WordVisualCard(
              word: stage.target.word,
              meaning: stage.target.meaning,
              size: WordVisualSize.large,
            ),
            const SizedBox(height: 8),
            Text(
              stage.target.meaning,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ui.fontSize(18),
                fontWeight: FontWeight.bold,
                color: theme.textColor,
              ),
            ),
          ],
        );
      case _BossSkillType.audio:
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo.shade600,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _speakText(stage.target.word),
              icon: const Icon(Icons.volume_up_rounded),
              label: Text(Strings.listenAgain),
            ),
            OutlinedButton.icon(
              onPressed: () => _speakText(stage.target.word, slow: true),
              icon: const Text('🐢'),
              label: Text(Strings.listenSlow),
            ),
          ],
        );
      case _BossSkillType.sentence:
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                WordVisualCard(
                  word: stage.target.word,
                  meaning: stage.target.meaning,
                  size: WordVisualSize.compact,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    stage.target.meaning,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.textColor.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '“${_maskedSentence(stage.target)}”',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ui.fontSize(17),
                fontWeight: FontWeight.w700,
                color: theme.textColor,
              ),
            ),
          ],
        );
      case _BossSkillType.blitz:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                stage.target.word,
                style: TextStyle(
                  fontSize: ui.fontSize(28),
                  fontWeight: FontWeight.w900,
                  color: theme.textColor,
                ),
              ),
            ),
            IconButton(
              tooltip: Strings.pronounce,
              icon: const Icon(Icons.volume_up_rounded),
              onPressed: () => _speakText(stage.target.word),
            ),
          ],
        );
    }
  }

  Widget _buildResult(ThemeColors theme) {
    final accent = _defeatedBoss ? Colors.amber.shade800 : Colors.red.shade700;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: LiquidGlassSurface.decoration(context, theme, borderRadius: 24, borderColor: accent, borderWidth: 2.2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _defeatedBoss ? '🐉🏆🎁' : '💔⚔️',
                style: const TextStyle(fontSize: 50),
              ),
              const SizedBox(height: 8),
              Text(
                _defeatedBoss ? Strings.bossVictory : Strings.bossDefeat,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _badge(
                    '${Strings.bossStage} ${_defeatedBoss ? _totalStages : _stageIndex}/$_totalStages',
                    Colors.indigo,
                  ),
                  _badge('💥 $_critCount Crit', Colors.deepOrange),
                  _badge('🪙 +$_rewardCoins', Colors.amber.shade800),
                  _badge('✨ +$_rewardXp XP', Colors.green.shade700),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(Strings.backHome),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _startTower,
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(Strings.playAgain),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
