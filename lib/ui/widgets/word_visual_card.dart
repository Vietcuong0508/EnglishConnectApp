import 'package:english_connect/core/utils/word_visual_helper.dart';
import 'package:flutter/material.dart';

enum WordVisualSize { compact, medium, large }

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
        return 36;
      case WordVisualSize.medium:
        return 52;
      case WordVisualSize.large:
        return 74;
    }
  }

  double get _fontSize {
    switch (size) {
      case WordVisualSize.compact:
        return 19;
      case WordVisualSize.medium:
        return 27;
      case WordVisualSize.large:
        return 38;
    }
  }

  double get _radius {
    switch (size) {
      case WordVisualSize.compact:
        return 10;
      case WordVisualSize.medium:
        return 15;
      case WordVisualSize.large:
        return 22;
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
