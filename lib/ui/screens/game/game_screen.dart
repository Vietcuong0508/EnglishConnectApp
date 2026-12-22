import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.topicName});
  final String? topicName;

  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late AnimationController _celebrationController;
  late AnimationController _shakeController;
  late Animation<double> _celebrationAnimation;
  late Animation<double> _shakeAnimation;
  late ConfettiController _leftController;
  late ConfettiController _rightController;

  // Kept in State instead of build() so the progress bar subtree is not recreated every frame.
  final GlobalKey _progressBarKey = GlobalKey();
  // Isolates pointer-move repaints to CustomPaint instead of rebuilding the whole Scaffold.
  final ValueNotifier<Offset?> _dragPositionNotifier = ValueNotifier<Offset?>(
    null,
  );

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _leftController = ConfettiController(duration: const Duration(seconds: 2));
    _rightController = ConfettiController(duration: const Duration(seconds: 2));
  }

  void _setupAnimations() {
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _celebrationAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _celebrationController, curve: Curves.elasticOut),
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 10.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticInOut),
    );
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    _shakeController.dispose();
    _leftController.dispose();
    _rightController.dispose();
    _dragPositionNotifier.dispose();
    super.dispose();
  }

  ({Offset center, double radius, double itemSize, double fontSize})
  _computeCircleMetrics(Size screenSize, int count) {
    final double itemSize;
    final double fontSize;
    if (count <= 4) {
      itemSize = 70.0;
      fontSize = 32.0;
    } else if (count <= 6) {
      itemSize = 60.0;
      fontSize = 28.0;
    } else {
      itemSize = 48.0;
      fontSize = 24.0;
    }

    // Reserve vertical space for top progress bar (~88px) and bottom prompt + AppBar (~150px).
    const double topBand = 88.0;
    const double bottomBand = 150.0;
    final double playableHeight = max(
      140.0,
      screenSize.height - topBand - bottomBand,
    );
    final double radiusFactor = count > 6 ? 0.35 : 0.28;
    final double preferredRadius =
        min(screenSize.width, screenSize.height) * radiusFactor;
    final double maxSafeRadius = max(
      40.0,
      min(screenSize.width, playableHeight) / 2 - itemSize / 2 - 12.0,
    );
    final double radius = min(preferredRadius, maxSafeRadius);
    final center = Offset(screenSize.width / 2, topBand + playableHeight / 2);

    return (
      center: center,
      radius: radius,
      itemSize: itemSize,
      fontSize: fontSize,
    );
  }

  bool _isInProgressBarArea(Offset position) {
    final box =
        _progressBarKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null) {
      final barPosition = box.localToGlobal(Offset.zero);
      return (barPosition & box.size).contains(position);
    }
    return false;
  }

  List<Widget> _buildLetterCircle(
    Size screenSize,
    ThemeColors themeColor,
    List<String> letters,
    Map<int, GlobalKey> keyMap,
    List<int> selectedIndexes,
  ) {
    final int count = letters.length;
    if (count == 0) return const [];

    final metrics = _computeCircleMetrics(screenSize, count);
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

  void _showSuccessPopup(String result, GameViewModel viewModel) {
    if (!mounted) return;
    _leftController.play();
    _rightController.play();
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
                descriptionText:
                    "${Strings.pronounce}: ${viewModel.currentWord?.pronunciation ?? ''}",
                currentLevel: viewModel.currentLevel + 1,
                totalLevels: viewModel.words.length,
                onBtnLeft: () {
                  viewModel.nextLevel();
                },
                onBtnRight: () {
                  viewModel.resetLevel();
                },
                textBtnleft:
                    viewModel.currentLevel < viewModel.words.length - 1
                        ? Strings.nextLevel
                        : null,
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

  void _showErrorPopup(String result, GameViewModel viewModel) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder:
          (_) => CustomPopup(
            titleText: "${Strings.tryAgain} !",
            titleColor: Colors.red,
            icon: Icons.close_rounded,
            iconColor: Colors.red,
            contentText: "${Strings.yourChoice}: ${result.toLowerCase()}",
            result: result,
            currentLevel: viewModel.currentLevel + 1,
            totalLevels: viewModel.words.length,
            onBtnRight: () {
              viewModel.resetLevel();
            },
            textBtnRight: Strings.tryAgain,
          ),
    );
  }

  void _showSuggestPopup(String result, GameViewModel viewModel) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder:
          (_) => CustomPopup(
            titleText: Strings.suggest,
            contentText: Strings.pronounce,
            contentIcon: Icons.volume_up_rounded,
            result: result,
            currentLevel: viewModel.currentLevel + 1,
            totalLevels: viewModel.words.length,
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
    final screenSize = MediaQuery.sizeOf(context);
    final themeColor = context.watch<ThemeManager>().currentTheme;

    return BaseView<GameViewModel>(
      onViewModelReady: (viewModel) async {
        await viewModel.initGame(widget.topicName);
      },
      builder: (context, viewModel, _) {
        if (viewModel.isLoading) {
          return Container(
            decoration: BoxDecoration(gradient: themeColor.backgroundGradient),
            child: const Center(child: CircularProgressIndicator()),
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
                  child: Text(
                    Strings.pleaseEnterFullInformation,
                    style: TextStyle(color: themeColor.textColor, fontSize: 16),
                  ),
                ),
              ),
            ],
          );
        }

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
                  "${Strings.level} ${viewModel.currentLevel + 1}/${viewModel.words.length}",
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.lightbulb_rounded),
                    onPressed:
                        viewModel.currentWord != null
                            ? () => _showSuggestPopup(
                              viewModel.currentWord!.word,
                              viewModel,
                            )
                            : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_previous),
                    onPressed:
                        viewModel.currentLevel > 0
                            ? () => viewModel.previousLevel()
                            : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () {
                      _dragPositionNotifier.value = null;
                      viewModel.resetLevel();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next),
                    onPressed:
                        viewModel.currentLevel < viewModel.words.length - 1
                            ? () => viewModel.nextLevel()
                            : null,
                  ),
                ],
              ),
              body: SizedBox(
                width: screenSize.width,
                height: screenSize.height,
                child: Listener(
                  onPointerDown: (details) {
                    if (_isInProgressBarArea(details.position)) return;
                  },
                  onPointerMove: (details) {
                    if (_isInProgressBarArea(details.position)) return;
                    final localPosition = details.localPosition;
                    final count = viewModel.letters.length;

                    for (int i = 0; i < count; i++) {
                      if (viewModel.selectedIndexes.contains(i)) continue;
                      final key = viewModel.keyMap[i];
                      final box =
                          key?.currentContext?.findRenderObject() as RenderBox?;
                      if (box != null) {
                        final position = box.localToGlobal(Offset.zero);
                        final rect = position & box.size;

                        if (rect.contains(details.position)) {
                          final metrics = _computeCircleMetrics(
                            screenSize,
                            count,
                          );
                          final angle = (-pi / 2) + (2 * pi / count) * i;
                          final letterCenter = Offset(
                            metrics.center.dx + metrics.radius * cos(angle),
                            metrics.center.dy + metrics.radius * sin(angle),
                          );

                          HapticFeedback.selectionClick();
                          setState(() {
                            viewModel.selectedIndexes.add(i);
                            viewModel.points.add(letterCenter);
                          });
                          _dragPositionNotifier.value = localPosition;
                          return;
                        }
                      }
                    }
                    _dragPositionNotifier.value = localPosition;
                  },
                  onPointerUp: (details) {
                    if (_isInProgressBarArea(details.position)) return;

                    final String result = viewModel.getSelectedWord();

                    if (viewModel.isCorrectAnswer()) {
                      viewModel.playSoundCorrect();
                      _celebrationController.forward().then((_) {
                        if (!mounted) return;
                        _celebrationController.reset();
                        _showSuccessPopup(result, viewModel);
                      });
                    } else if (viewModel.selectedIndexes.isNotEmpty) {
                      viewModel.playSoundWrong();
                      _shakeController.forward().then((_) {
                        if (!mounted) return;
                        _shakeController.reset();
                      });
                      _showErrorPopup(result, viewModel);
                    }
                    _dragPositionNotifier.value = null;
                  },
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: RepaintBoundary(
                            child: ValueListenableBuilder<Offset?>(
                              valueListenable: _dragPositionNotifier,
                              builder: (_, dragPosition, __) {
                                return CustomPaint(
                                  painter: PathPainter(
                                    List<Offset>.unmodifiable(viewModel.points),
                                    dragPosition,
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
                        screenSize,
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
                      Positioned(
                        width: screenSize.width,
                        bottom: 40,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                            ),
                            child: Text(
                              viewModel.currentWord == null
                                  ? ''
                                  : "${Strings.connectTheWord}: ${viewModel.currentWord!.meaning}",
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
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
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
