import 'package:english_connect/core/utils/word_visual_helper.dart';
import 'package:flutter/material.dart';

enum WordVisualSize { compact, medium, large, hero }

/// Renders a vivid associative visual badge or real color orb for any vocabulary word.
class WordVisualCard extends StatelessWidget {
  final String word;
  final String? meaning;
  final WordVisualSize size;

  const WordVisualCard({
    super.key,
    required this.word,
    this.meaning,
    this.size = WordVisualSize.medium,
  });

  double get _dimension {
    switch (size) {
      case WordVisualSize.compact:
        return 38;
      case WordVisualSize.medium:
        return 54;
      case WordVisualSize.large:
        return 78;
      case WordVisualSize.hero:
        return 126;
    }
  }

  double get _fontSize {
    switch (size) {
      case WordVisualSize.compact:
        return 20;
      case WordVisualSize.medium:
        return 28;
      case WordVisualSize.large:
        return 42;
      case WordVisualSize.hero:
        return 68;
    }
  }

  double get _radius {
    switch (size) {
      case WordVisualSize.compact:
        return 11;
      case WordVisualSize.medium:
        return 15;
      case WordVisualSize.large:
        return 22;
      case WordVisualSize.hero:
        return 30;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visual = WordVisualHelper.forWord(word, meaning: meaning);
    final dim = _dimension;

    if (visual.isColorSwatch) {
      final isLight = visual.primaryColor.computeLuminance() > 0.78;
      return Container(
        width: dim,
        height: dim,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(visual.primaryColor, Colors.white, 0.22)!,
              visual.primaryColor,
              visual.secondaryColor,
            ],
          ),
          border: Border.all(
            color:
                isLight
                    ? Colors.black26
                    : Colors.white.withValues(alpha: 0.75),
            width: size == WordVisualSize.compact ? 1.5 : 2.2,
          ),
          boxShadow: [
            BoxShadow(
              color: visual.primaryColor.withValues(alpha: 0.35),
              blurRadius: size == WordVisualSize.compact ? 4 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: dim * 0.14,
              left: dim * 0.16,
              child: Container(
                width: dim * 0.28,
                height: dim * 0.16,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: isLight ? 0.45 : 0.38),
                  borderRadius: BorderRadius.circular(dim),
                ),
              ),
            ),
            if (visual.symbol != '🎨')
              Text(
                visual.symbol,
                style: TextStyle(fontSize: _fontSize * 0.72),
              ),
          ],
        ),
      );
    }

    if (visual.assetPath != null) {
      return Container(
        width: dim,
        height: dim,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              visual.primaryColor.withValues(alpha: 0.16),
              visual.secondaryColor.withValues(alpha: 0.24),
            ],
          ),
          border: Border.all(
            color: visual.primaryColor.withValues(alpha: 0.45),
            width: size == WordVisualSize.compact ? 1.4 : 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: visual.primaryColor.withValues(alpha: 0.22),
              blurRadius: size == WordVisualSize.compact ? 4 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            (_radius - (size == WordVisualSize.compact ? 1.4 : 2.0)).clamp(4, 30),
          ),
          child: Image.asset(
            visual.assetPath!,
            width: dim,
            height: dim,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            semanticLabel: word,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              final loaded = frame != null;
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (!loaded)
                    Center(
                      child: Icon(
                        Icons.auto_stories_rounded,
                        size: dim * 0.42,
                        color: visual.primaryColor.withValues(alpha: 0.45),
                      ),
                    ),
                  AnimatedOpacity(
                    opacity: loaded ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    child: child,
                  ),
                ],
              );
            },
            errorBuilder: (_, __, ___) => Center(
              child: Text(
                visual.symbol,
                style: TextStyle(fontSize: _fontSize, height: 1.05),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: dim,
      height: dim,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            visual.primaryColor.withValues(alpha: 0.18),
            visual.secondaryColor.withValues(alpha: 0.28),
          ],
        ),
        border: Border.all(
          color: visual.primaryColor.withValues(alpha: 0.45),
          width: size == WordVisualSize.compact ? 1.2 : 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: visual.primaryColor.withValues(alpha: 0.18),
            blurRadius: size == WordVisualSize.compact ? 4 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        visual.symbol,
        style: TextStyle(fontSize: _fontSize, height: 1.05),
      ),
    );
  }
}
