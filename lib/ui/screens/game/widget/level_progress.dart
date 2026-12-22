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
      top: 10,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Container(
            key: progressBarKey,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: themeColor.buttonColor.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: themeColor.shadowColor.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Text(
                  "${viewModel.currentLevel + 1}/${viewModel.words.length}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: themeColor.textColor,
                  ),
                ),
                const SizedBox(width: 10),
                LinearProgressIndicator(
                  minHeight: 9,
                  value:
                      viewModel.words.isNotEmpty
                          ? (viewModel.currentLevel + 1) /
                              viewModel.words.length
                          : 0.0,
                  borderRadius: BorderRadius.circular(10),
                  backgroundColor: themeColor.iconColor.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    themeColor.iconColor,
                  ),
                ).expand(),
                const SizedBox(width: 10),
                _HudPill(
                  icon: Icons.star_rounded,
                  iconColor: Colors.amber.shade700,
                  text: "${viewModel.sessionScore}",
                  textColor: themeColor.textColor,
                ),
                if (viewModel.sessionCurrentStreak > 0) ...[
                  const SizedBox(width: 6),
                  _HudPill(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: Colors.deepOrange,
                    text: "${viewModel.sessionCurrentStreak}",
                    textColor: themeColor.textColor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HudPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;
  final Color textColor;

  const _HudPill({
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

extension on Widget {
  Widget expand() => Expanded(child: this);
}
