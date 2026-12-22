import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/screens/game/game.dart';
import 'package:flutter/material.dart';

extension LevelProgressWidget on GameScreenState {
  Widget levelProgressWidget(
    GameViewModel viewModel,
    GlobalKey progressBarKey,
    BuildContext context,
    ThemeColors themeColor,
  ) {
    return Positioned(
      top: 20,
      left: 20,
      right: 20,
      child: InkWell(
        onTap: () {},
        child: Container(
          key: progressBarKey,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: themeColor.buttonColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${Strings.progress}: ${viewModel.currentLevel + 1}/${viewModel.words.length}",
              ),
              const SizedBox(width: 10),
              LinearProgressIndicator(
                minHeight: 10,
                value:
                    viewModel.words.isNotEmpty
                        ? (viewModel.currentLevel + 1) / viewModel.words.length
                        : 0.0,
                borderRadius: BorderRadius.circular(10),
                backgroundColor: themeColor.iconColor.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(themeColor.iconColor),
              ).expand(),
            ],
          ),
        ),
      ),
    );
  }
}

extension on Widget {
  Widget expand() => Expanded(child: this);
}
