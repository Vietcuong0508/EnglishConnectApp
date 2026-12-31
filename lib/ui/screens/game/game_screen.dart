import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.topicName, this.difficulty});
  final String? topicName;
  final WordDifficulty? difficulty;

  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late AnimationController _celebrationController;
  late AnimationController _shakeController;
  late AnimationController _retractController;
  late Animation<double> _celebrationAnimation;
  late Animation<double> _shakeAnimation;
  late Animation<double> _retractAnimation;
  late ConfettiController _leftController;
  late ConfettiController _rightController;

  final GlobalKey _progressBarKey = GlobalKey();
  final GlobalKey _controlsBarKey = GlobalKey();
  final GlobalKey _promptCardKey = GlobalKey();
  final GlobalKey _actionsRowKey = GlobalKey();
  final GlobalKey _wheelAreaKey = GlobalKey();
  final ValueNotifier<Offset?> _dragPositionNotifier = ValueNotifier<Offset?>(
    null,
  );

  List<Offset> _retractPoints = const [];
  Offset? _retractDragEnd;
  bool _isDragging = false;
  bool _isEvaluating = false;
  bool _tourScheduled = false;
  bool _tourRunning = false;
  int? _pointerDownTileIndex;
  Offset? _pointerDownPosition;
  Size? _lastBodySize;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _leftController = ConfettiController(duration: const Duration(seconds: 2));
    _rightController = ConfettiController(duration: const Duration(seconds: 2));
  }

  void _maybeScheduleGameTour(GameViewModel viewModel) {
    if (_tourScheduled ||
        _tourRunning ||
        viewModel.words.isEmpty ||
        GameSettingsService.instance.hasSeenGameTour) {
      return;
    }
    _tourScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted ||
          _tourRunning ||
          GameSettingsService.instance.hasSeenGameTour) {
        return;
      }
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      await _startGameTour();
    });
  }

  Future<void> _startGameTour() async {
    if (_tourRunning || !mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    _tourRunning = true;
    try {
      final palette = ModeSpotlightTheme.of(GameModeType.classic);
      await CoachMarkOverlay.show(
        context,
        accentColor: palette.accentColor,
        haloColor: palette.haloColor,
        steps: [
          CoachMarkStep(
            targetKey: _promptCardKey,
            emoji: '🖼️',
            title: Strings.tourGamePromptTitle,
            description: Strings.tourGamePromptDesc,
            spotlightPadding: 8,
          ),
          CoachMarkStep(
            targetKey: _wheelAreaKey,
            emoji: '🔤',
            title: Strings.tourGameWheelTitle,
            description: Strings.tourGameWheelDesc,
            isCircle: true,
            spotlightPadding: 10,
            visualDemo: const AnimatedWordConnectDemo(),
          ),
          CoachMarkStep(
            targetKey: _actionsRowKey,
            emoji: '💡',
            title: Strings.tourGameActionsTitle,
            description: Strings.tourGameActionsDesc,
            spotlightPadding: 8,
          ),
        ],
        onComplete: () {
          GameSettingsService.instance.setHasSeenGameTour(true);
        },
      );
    } finally {
      _tourRunning = false;
    }
  }

  void _setupAnimations() {
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );
    _retractController = AnimationController(
      duration: const Duration(milliseconds: 240),
      vsync: this,
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _retractPoints = const [];
        _retractDragEnd = null;
      }
    });
    _celebrationAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _celebrationController, curve: Curves.elasticOut),
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 10.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticInOut),
    );
    _retractAnimation = CurvedAnimation(
      parent: _retractController,
      curve: Curves.easeInOutCubic,
    );
  }

  void _triggerSmoothCancel(GameViewModel viewModel) {
    if (viewModel.points.isNotEmpty) {
      _retractPoints = List<Offset>.of(viewModel.points);
      _retractDragEnd = _dragPositionNotifier.value;
      _retractController.forward(from: 0.0);
    }
    _dragPositionNotifier.value = null;
    viewModel.clearSelection();
  }

  void _stopRetractAnimation() {
    if (_retractController.isAnimating || _retractPoints.isNotEmpty) {
      _retractController.stop();
      _retractController.reset();
      _retractPoints = const [];
      _retractDragEnd = null;
    }
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    _shakeController.dispose();
    _retractController.dispose();
    _leftController.dispose();
    _rightController.dispose();
    _dragPositionNotifier.dispose();
    super.dispose();
  }

  ({Offset center, double radius, double itemSize, double fontSize})
  _computeCircleMetrics(Size bodySize, int count) {
    final double itemSize;
    final double fontSize;
    if (count <= 4) {
      itemSize = 68.0;
      fontSize = 30.0;
    } else if (count <= 6) {
      itemSize = 58.0;
      fontSize = 26.0;
    } else {
      itemSize = 46.0;
      fontSize = 22.0;
    }

    // Reserve bands for top HUD + live answer slots (~136px) and bottom controls + prompt (~152px).
    const double topBand = 136.0;
    const double bottomBand = 152.0;
    final double playableHeight = max(
      140.0,
      bodySize.height - topBand - bottomBand,
    );
    final double radiusFactor = count > 6 ? 0.36 : 0.30;
    final double preferredRadius =
        min(bodySize.width, playableHeight) * radiusFactor;
    final double maxSafeRadius = max(
      42.0,
      min(bodySize.width - 32.0, playableHeight) / 2 - itemSize / 2 - 8.0,
    );
    final double radius = min(preferredRadius, maxSafeRadius);
    final center = Offset(bodySize.width / 2, topBand + playableHeight / 2);

    return (
      center: center,
      radius: radius,
      itemSize: itemSize,
      fontSize: fontSize,
    );
  }

  Offset _letterCenterAt(Size bodySize, int count, int index) {
    final metrics = _computeCircleMetrics(bodySize, count);
    final angle = (-pi / 2) + (2 * pi / count) * index;
    return Offset(
      metrics.center.dx + metrics.radius * cos(angle),
      metrics.center.dy + metrics.radius * sin(angle),
    );
  }

  bool _isInKeyArea(GlobalKey key, Offset globalPosition) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box != null) {
      final pos = box.localToGlobal(Offset.zero);
      return (pos & box.size).contains(globalPosition);
    }
    return false;
  }

  bool _isInIgnoredArea(Offset globalPosition) {
    return _isInKeyArea(_progressBarKey, globalPosition) ||
        _isInKeyArea(_controlsBarKey, globalPosition);
  }

  int? _hitTestTileIndex(
    GameViewModel viewModel,
    Offset globalPosition, {
    double radiusScale = 0.60,
  }) {
    int? bestIdx;
    double bestDist = double.infinity;
    for (int i = 0; i < viewModel.letters.length; i++) {
      final key = viewModel.keyMap[i];
      final box = key?.currentContext?.findRenderObject() as RenderBox?;
      if (box != null) {
        final pos = box.localToGlobal(Offset.zero);
        final center = Offset(
          pos.dx + box.size.width / 2,
          pos.dy + box.size.height / 2,
        );
        final hitRadius = box.size.width * radiusScale;
        final dist = (globalPosition - center).distance;
        if (dist <= hitRadius && dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
        }
      }
    }
    return bestIdx;
  }

  List<Widget> _buildLetterCircle(
    Size bodySize,
    ThemeColors themeColor,
    List<String> letters,
    Map<int, GlobalKey> keyMap,
    List<int> selectedIndexes,
  ) {
    final int count = letters.length;
    if (count == 0) return const [];

    final metrics = _computeCircleMetrics(bodySize, count);
    final selectedSet = selectedIndexes.toSet();

    return List.generate(count, (i) {
      final key = keyMap.putIfAbsent(i, GlobalKey.new);
      return letterCircleWidget(
        letters[i],
        i,
        count,
        metrics.center,
        metrics.radius,
        metrics.itemSize,
        metrics.fontSize,
        selected: selectedSet.contains(i),
        celebrationAnimation: _celebrationAnimation,
        shakeAnimation: _shakeAnimation,
        keyWidget: key,
        backgroundColor: themeColor.primaryColor,
        textColor: themeColor.textColor,
      );
    });
  }

  Widget _buildWordPreviewSlots(
    GameViewModel viewModel,
    ThemeColors themeColor,
  ) {
    final targetLength = viewModel.targetPlayableWord.length;
    final selectedWord = viewModel.getSelectedWord().toUpperCase();
    final double slotSize = targetLength > 9 ? 28 : (targetLength > 6 ? 34 : 40);

    return Positioned(
      top: 66,
      left: 16,
      right: 16,
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: List.generate(targetLength, (i) {
            final hasChar = i < selectedWord.length;
            final char = hasChar ? selectedWord[i] : '';
            final isHinted = i < viewModel.revealedHintCount;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 170),
              curve: Curves.easeOutCubic,
              width: slotSize,
              height: slotSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    hasChar
                        ? (isHinted
                            ? Colors.amber.shade100
                            : themeColor.cardColor)
                        : Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color:
                      hasChar
                          ? themeColor.borderColor
                          : themeColor.borderColor.withValues(alpha: 0.35),
                  width: hasChar ? 2 : 1.2,
                ),
                boxShadow:
                    hasChar
                        ? [
                          BoxShadow(
                            color: themeColor.shadowColor.withValues(
                              alpha: 0.25,
                            ),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]
                        : null,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder:
                    (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.65, end: 1.0).animate(
                          anim,
                        ),
                        child: child,
                      ),
                    ),
                child: Text(
                  char,
                  key: ValueKey<String>('$i-$char'),
                  style: TextStyle(
                    fontSize: slotSize * 0.52,
                    fontWeight: FontWeight.bold,
                    color: themeColor.textColor,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildControlsAndPrompt(
    GameViewModel viewModel,
    Size bodySize,
    ThemeColors themeColor,
  ) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 18,
      child: Column(
        key: _controlsBarKey,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            key: _actionsRowKey,
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionChipButton(
                icon: Icons.shuffle_rounded,
                label: Strings.shuffle,
                themeColor: themeColor,
                onTap: () {
                  _stopRetractAnimation();
                  _dragPositionNotifier.value = null;
                  viewModel.shuffleLetters();
                },
              ),
              _ActionChipButton(
                icon: Icons.tips_and_updates_rounded,
                label: Strings.revealLetter,
                themeColor: themeColor,
                onTap: () => _handleRevealHint(viewModel, bodySize),
              ),
              _ActionChipButton(
                icon: Icons.volume_up_rounded,
                label: Strings.pronounce,
                themeColor: themeColor,
                onTap: () => viewModel.speakWord(),
              ),
              if (viewModel.selectedIndexes.isNotEmpty)
                _ActionChipButton(
                  icon: Icons.backspace_outlined,
                  label: Strings.clear,
                  themeColor: themeColor,
                  onTap: () => _triggerSmoothCancel(viewModel),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            key: _promptCardKey,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (viewModel.currentWord != null) ...[
                  WordVisualCard(
                    word: viewModel.currentWord!.word,
                    meaning: viewModel.currentWord!.meaning,
                    size: WordVisualSize.medium,
                  ),
                  const SizedBox(width: 12),
                ],
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (viewModel.currentWord != null)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: viewModel.currentWord!.difficulty.color,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                viewModel.currentWord!.difficulty.cefrLabel,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          Flexible(
                            child: Text(
                              viewModel.currentWord == null
                                  ? ''
                                  : "${Strings.connectTheWord}: ${viewModel.currentWord!.meaning}",
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    blurRadius: 2,
                                    color: Colors.black45,
                                    offset: Offset(1, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Strings.tapOrDragHint,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleRevealHint(GameViewModel viewModel, Size bodySize) async {
    if (_isEvaluating) return;
    final count = viewModel.letters.length;
    if (count == 0) return;

    final revealed = viewModel.revealNextLetter(
      (index) => _letterCenterAt(bodySize, count, index),
    );
    if (revealed && viewModel.isCorrectAnswer()) {
      await _evaluateSubmission(viewModel);
    }
  }

  Future<void> _evaluateSubmission(GameViewModel viewModel) async {
    if (_isEvaluating) return;
    final String result = viewModel.getSelectedWord();
    final targetLength = viewModel.targetPlayableWord.length;
    if (result.isEmpty || targetLength == 0 || result.length < targetLength) {
      return;
    }

    _isEvaluating = true;
    try {
      if (viewModel.isCorrectAnswer()) {
        viewModel.playSoundCorrect();
        final earnedXp = await viewModel.handleCorrectAnswer();
        if (!mounted) return;
        await _celebrationController.forward();
        if (!mounted) return;
        _celebrationController.reset();
        _showSuccessPopup(
          viewModel.currentWord?.word ?? result,
          earnedXp,
          viewModel,
        );
      } else {
        viewModel.playSoundWrong();
        await viewModel.handleWrongAnswer();
        if (!mounted) return;
        _shakeController.forward().then((_) {
          if (!mounted) return;
          _shakeController.reset();
        });
        _showErrorPopup(result, viewModel);
      }
    } finally {
      _isEvaluating = false;
    }
  }

  void _showSuccessPopup(String result, int earnedXp, GameViewModel viewModel) {
    if (!mounted) return;
    _leftController.play();
    _rightController.play();

    final isLast = viewModel.isLastLevel;
    final pronunciation = viewModel.currentWord?.pronunciation ?? '';
    final example = viewModel.currentWord?.example ?? '';
    final xpSuffix = earnedXp > 0 ? '  •  +$earnedXp ${Strings.xp}' : '';
    final baseDesc =
        pronunciation.isNotEmpty
            ? "${Strings.pronounce}: $pronunciation$xpSuffix"
            : (earnedXp > 0
                ? "${Strings.earnedXp}: +$earnedXp ${Strings.xp}"
                : '');
    final fullDesc =
        example.isNotEmpty
            ? (baseDesc.isNotEmpty ? '$baseDesc\n"$example"' : '"$example"')
            : (baseDesc.isNotEmpty ? baseDesc : null);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => Stack(
            children: [
              CustomPopup(
                result: result,
                titleText: Strings.excellent,
                contentText: "${Strings.theExactWord}: $result",
                descriptionText: fullDesc,
                contentIcon: Icons.volume_up_rounded,
                onContentIcon: () => viewModel.speakWord(),
                currentLevel: viewModel.currentLevel + 1,
                totalLevels: viewModel.words.length,
                onBtnLeft: () async {
                  if (isLast) {
                    await viewModel.completeRound();
                    if (mounted) {
                      _showRoundCompleteDialog(viewModel);
                    }
                  } else {
                    viewModel.nextLevel();
                  }
                },
                onBtnRight: () {
                  viewModel.resetLevel();
                },
                textBtnleft: isLast ? Strings.finishRound : Strings.nextLevel,
                textBtnRight: Strings.tryAgain,
              ),
              FireworksEffect(
                leftController: _leftController,
                rightController: _rightController,
              ),
            ],
          ),
    );
  }

  void _showRoundCompleteDialog(GameViewModel viewModel) {
    if (!mounted) return;
    final theme = context.read<ThemeManager>().currentTheme;
    _leftController.play();
    _rightController.play();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Stack(
          children: [
            AlertDialog(
              backgroundColor: theme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Column(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 8),
                  Text(
                    Strings.roundCompleteTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.textColor,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Strings.roundCompleteSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.textColor.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _SummaryMetric(
                        emoji: '⭐',
                        value: '+${viewModel.sessionScore}',
                        label: Strings.xp,
                        textColor: theme.textColor,
                      ),
                      _SummaryMetric(
                        emoji: '✅',
                        value:
                            '${viewModel.sessionSolvedCount}/${viewModel.words.length}',
                        label: Strings.wordsSolved,
                        textColor: theme.textColor,
                      ),
                      _SummaryMetric(
                        emoji: '🔥',
                        value: '${viewModel.sessionBestStreak}',
                        label: Strings.bestStreak,
                        textColor: theme.textColor,
                      ),
                    ],
                  ),
                ],
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.buttonColor,
                    side: BorderSide(color: theme.buttonColor, width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    if (mounted) {
                      Navigator.pop(context);
                    }
                  },
                  child: Text(Strings.backHome),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.buttonColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    viewModel.initGame(
                      widget.topicName,
                      difficulty: widget.difficulty,
                    );
                  },
                  child: Text(Strings.newRound),
                ),
              ],
            ),
            FireworksEffect(
              leftController: _leftController,
              rightController: _rightController,
            ),
          ],
        );
      },
    );
  }

  void _showErrorPopup(String result, GameViewModel viewModel) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder:
          (_) => CustomPopup(
            titleText: "${Strings.tryAgain}!",
            titleColor: Colors.red,
            icon: Icons.close_rounded,
            iconColor: Colors.red,
            contentText: "${Strings.yourChoice}: ${result.toLowerCase()}",
            result: result,
            currentLevel: viewModel.currentLevel + 1,
            totalLevels: viewModel.words.length,
            onBtnRight: () {
              viewModel.clearSelection();
            },
            textBtnRight: Strings.tryAgain,
          ),
    );
  }

  void _showSuggestPopup(
    String result,
    GameViewModel viewModel,
    Size bodySize,
  ) {
    if (!mounted) return;
    final ipa = viewModel.currentWord?.pronunciation ?? '';
    showDialog(
      context: context,
      builder:
          (_) => CustomPopup(
            titleText: Strings.suggest,
            contentText:
                ipa.isNotEmpty
                    ? "${Strings.pronounce}: $ipa"
                    : Strings.pronounce,
            contentIcon: Icons.volume_up_rounded,
            result: result,
            currentLevel: viewModel.currentLevel + 1,
            totalLevels: viewModel.words.length,
            textBtnleft: Strings.revealLetter,
            onBtnLeft: () => _handleRevealHint(viewModel, bodySize),
            onBtnRight: () {},
            onContentIcon: () async {
              await viewModel.speakWord();
            },
            textBtnRight: Strings.close,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = context.watch<ThemeManager>().currentTheme;

    return BaseView<GameViewModel>(
      onViewModelReady: (viewModel) async {
        await viewModel.initGame(
          widget.topicName,
          difficulty: widget.difficulty,
        );
      },
      builder: (context, viewModel, _) {
        if (viewModel.isLoading) {
          return ScreenLoadingView(
            emoji: '🎯',
            title: widget.topicName ?? Strings.modeClassicTitle,
            fullScreen: true,
          );
        }

        if (viewModel.words.isEmpty) {
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: themeColor.backgroundGradient,
                ),
              ),
              Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(backgroundColor: Colors.transparent),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 64,
                          color: themeColor.iconColor,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          Strings.emptyTopicMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: themeColor.textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        _maybeScheduleGameTour(viewModel);

        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: themeColor.backgroundGradient,
              ),
            ),
            Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                centerTitle: true,
                backgroundColor: Colors.transparent,
                title: Text(
                  widget.topicName != null &&
                          widget.topicName!.trim().isNotEmpty
                      ? "${widget.topicName!} • ${Strings.level} ${viewModel.currentLevel + 1}/${viewModel.words.length}"
                      : "${Strings.level} ${viewModel.currentLevel + 1}/${viewModel.words.length}",
                ),
                actions: [
                  IconButton(
                    tooltip: Strings.howToPlay,
                    icon: const Icon(Icons.help_outline_rounded),
                    onPressed:
                        () => ModeGuideSheet.show(
                          context,
                          GameModeType.classic,
                          onStartInteractiveTour: _startGameTour,
                        ),
                  ),
                  IconButton(
                    tooltip: Strings.suggest,
                    icon: const Icon(Icons.lightbulb_rounded),
                    onPressed:
                        viewModel.currentWord != null
                            ? () => _showSuggestPopup(
                              viewModel.currentWord!.word,
                              viewModel,
                              _lastBodySize ?? MediaQuery.sizeOf(context),
                            )
                            : null,
                  ),
                  IconButton(
                    tooltip: Strings.onboardingBack,
                    icon: const Icon(Icons.skip_previous),
                    onPressed:
                        viewModel.currentLevel > 0
                            ? () {
                              _dragPositionNotifier.value = null;
                              viewModel.previousLevel();
                            }
                            : null,
                  ),
                  IconButton(
                    tooltip: Strings.tryAgain,
                    icon: const Icon(Icons.refresh),
                    onPressed: () {
                      _dragPositionNotifier.value = null;
                      viewModel.resetLevel();
                    },
                  ),
                  IconButton(
                    tooltip: Strings.nextLevel,
                    icon: const Icon(Icons.skip_next),
                    onPressed:
                        viewModel.currentLevel < viewModel.words.length - 1
                            ? () {
                              _dragPositionNotifier.value = null;
                              viewModel.nextLevel();
                            }
                            : null,
                  ),
                ],
              ),
              body: LayoutBuilder(
                builder: (context, constraints) {
                  final bodySize = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  _lastBodySize = bodySize;
                  final wheelMetrics = _computeCircleMetrics(
                    bodySize,
                    max(1, viewModel.letters.length),
                  );
                  final wheelDiameter =
                      wheelMetrics.radius * 2 + wheelMetrics.itemSize;

                  return Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (details) {
                      if (_isEvaluating || _isInIgnoredArea(details.position)) {
                        return;
                      }
                      _stopRetractAnimation();
                      _isDragging = false;
                      _pointerDownPosition = details.position;
                      _pointerDownTileIndex = _hitTestTileIndex(
                        viewModel,
                        details.position,
                      );
                    },
                    onPointerCancel: (_) {
                      final wasDragging = _isDragging;
                      _isDragging = false;
                      _pointerDownPosition = null;
                      _pointerDownTileIndex = null;
                      if (wasDragging &&
                          viewModel.selectedIndexes.length <
                              viewModel.targetPlayableWord.length) {
                        _triggerSmoothCancel(viewModel);
                      } else {
                        _dragPositionNotifier.value = null;
                      }
                    },
                    onPointerMove: (details) {
                      if (_isEvaluating || _isInIgnoredArea(details.position)) {
                        return;
                      }
                      final downPos = _pointerDownPosition;
                      if (downPos == null) return;

                      if (!_isDragging &&
                          (details.position - downPos).distance > 8) {
                        _stopRetractAnimation();
                        _isDragging = true;
                        // Start a fresh drag gesture from the initial tile if touched.
                        if (_pointerDownTileIndex != null) {
                          final startIdx = _pointerDownTileIndex!;
                          if (!viewModel.selectedIndexes.contains(startIdx)) {
                            final center = _letterCenterAt(
                              bodySize,
                              viewModel.letters.length,
                              startIdx,
                            );
                            if (GameSettingsService.instance.hapticsEnabled) {
                              HapticFeedback.selectionClick();
                            }
                            setState(() {
                              viewModel.selectedIndexes.add(startIdx);
                              viewModel.points.add(center);
                            });
                          }
                        }
                      }

                      if (!_isDragging) return;

                      final localPosition = details.localPosition;
                      // Slightly tighter core radius for backtracking avoids edge bounce;
                      // generous outer magnetic radius makes forward connecting effortless.
                      final backtrackIdx = _hitTestTileIndex(
                        viewModel,
                        details.position,
                        radiusScale: 0.48,
                      );
                      if (backtrackIdx != null &&
                          viewModel.selectedIndexes.length >= 2 &&
                          viewModel.selectedIndexes[
                                  viewModel.selectedIndexes.length - 2] ==
                              backtrackIdx) {
                        if (GameSettingsService.instance.hapticsEnabled) {
                          HapticFeedback.selectionClick();
                        }
                        setState(() {
                          viewModel.selectedIndexes.removeLast();
                          if (viewModel.points.isNotEmpty) {
                            viewModel.points.removeLast();
                          }
                        });
                      } else {
                        final hitIdx = _hitTestTileIndex(
                          viewModel,
                          details.position,
                          radiusScale: 0.62,
                        );
                        if (hitIdx != null &&
                            !viewModel.selectedIndexes.contains(hitIdx)) {
                          final letterCenter = _letterCenterAt(
                            bodySize,
                            viewModel.letters.length,
                            hitIdx,
                          );
                          if (GameSettingsService.instance.hapticsEnabled) {
                            HapticFeedback.selectionClick();
                          }
                          setState(() {
                            viewModel.selectedIndexes.add(hitIdx);
                            viewModel.points.add(letterCenter);
                          });
                        }
                      }
                      _dragPositionNotifier.value = localPosition;
                    },
                    onPointerUp: (details) async {
                      if (_isInIgnoredArea(details.position)) {
                        final wasDragging = _isDragging;
                        _pointerDownPosition = null;
                        _pointerDownTileIndex = null;
                        _isDragging = false;
                        if (wasDragging &&
                            viewModel.selectedIndexes.length <
                                viewModel.targetPlayableWord.length) {
                          _triggerSmoothCancel(viewModel);
                        } else {
                          _dragPositionNotifier.value = null;
                        }
                        return;
                      }

                      final wasDragging = _isDragging;
                      final tappedTile = _pointerDownTileIndex;
                      _isDragging = false;
                      _pointerDownPosition = null;
                      _pointerDownTileIndex = null;

                      if (wasDragging) {
                        // Evaluate only when every letter is connected; releasing early
                        // smoothly retracts & clears the ribbon with zero penalty.
                        if (viewModel.targetPlayableWord.isNotEmpty &&
                            viewModel.selectedIndexes.length ==
                                viewModel.targetPlayableWord.length) {
                          _dragPositionNotifier.value = null;
                          await _evaluateSubmission(viewModel);
                        } else if (viewModel.selectedIndexes.isNotEmpty) {
                          _triggerSmoothCancel(viewModel);
                        } else {
                          _dragPositionNotifier.value = null;
                        }
                      } else if (tappedTile != null) {
                        _dragPositionNotifier.value = null;
                        // Tap-to-select mode for effortless mobile/desktop play!
                        final letterCenter = _letterCenterAt(
                          bodySize,
                          viewModel.letters.length,
                          tappedTile,
                        );
                        viewModel.tapLetter(tappedTile, letterCenter);
                        if (viewModel.targetPlayableWord.isNotEmpty &&
                            viewModel.selectedIndexes.length ==
                                viewModel.targetPlayableWord.length) {
                          await _evaluateSubmission(viewModel);
                        }
                      } else {
                        _dragPositionNotifier.value = null;
                      }
                    },
                    child: Stack(
                      children: [
                        Positioned(
                          left: wheelMetrics.center.dx - wheelDiameter / 2,
                          top: wheelMetrics.center.dy - wheelDiameter / 2,
                          width: wheelDiameter,
                          height: wheelDiameter,
                          child: IgnorePointer(
                            child: SizedBox.expand(key: _wheelAreaKey),
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: Listenable.merge([
                                  _dragPositionNotifier,
                                  _retractController,
                                ]),
                                builder: (_, __) {
                                  final isRetracting =
                                      viewModel.points.isEmpty &&
                                      _retractPoints.isNotEmpty &&
                                      _retractController.isAnimating;
                                  final activePoints =
                                      isRetracting
                                          ? _retractPoints
                                          : List<Offset>.unmodifiable(
                                            viewModel.points,
                                          );
                                  final activeDrag =
                                      isRetracting
                                          ? _retractDragEnd
                                          : _dragPositionNotifier.value;
                                  return CustomPaint(
                                    painter: PathPainter(
                                      activePoints,
                                      activeDrag,
                                      retractProgress:
                                          isRetracting
                                              ? _retractAnimation.value
                                              : 0.0,
                                      lineColor: themeColor.primaryColor,
                                      shadowColor: themeColor.shadowColor,
                                      dotColor: themeColor.primaryColor
                                          .withValues(alpha: 0.5),
                                      dotBorderColor: themeColor.primaryColor,
                                    ),
                                    size: Size.infinite,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        ..._buildLetterCircle(
                          bodySize,
                          themeColor,
                          viewModel.letters,
                          viewModel.keyMap,
                          viewModel.selectedIndexes,
                        ),
                        levelProgressWidget(
                          viewModel,
                          _progressBarKey,
                          context,
                          themeColor,
                        ),
                        _buildWordPreviewSlots(viewModel, themeColor),
                        _buildControlsAndPrompt(
                          viewModel,
                          bodySize,
                          themeColor,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final ThemeColors themeColor;
  final VoidCallback onTap;

  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.themeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      borderRadius: 20,
      enableBackdropBlur: false,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: themeColor.iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: themeColor.textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  final Color textColor;

  const _SummaryMetric({
    required this.emoji,
    required this.value,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: textColor.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}
