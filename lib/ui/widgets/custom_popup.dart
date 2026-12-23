import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CustomPopup extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String titleText;
  final Color? titleColor;
  final String contentText;
  final IconData? contentIcon;
  final String? descriptionText;
  final String result;
  final String? textBtnleft;
  final String? textBtnRight;
  final int currentLevel;
  final int totalLevels;
  final VoidCallback? onBtnLeft;
  final VoidCallback onBtnRight;
  final VoidCallback? onContentIcon;

  const CustomPopup({
    super.key,
    this.icon,
    this.iconColor,
    required this.titleText,
    this.titleColor,
    required this.contentText,
    this.contentIcon,
    this.descriptionText,
    required this.result,
    this.textBtnleft,
    this.textBtnRight,
    required this.currentLevel,
    required this.totalLevels,
    this.onBtnLeft,
    required this.onBtnRight,
    this.onContentIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: LiquidGlassSurface(
          borderRadius: 28,
          blurSigma: 18,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: Icon(icon, color: iconColor, size: 30),
                    ),
                  Flexible(
                    child: Text(
                      titleText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: titleColor ?? theme.textColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      contentText,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.textColor, fontSize: 15),
                    ),
                  ),
                  if (contentIcon != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: InkWell(
                        onTap: onContentIcon,
                        borderRadius: BorderRadius.circular(20),
                        splashColor: theme.primaryColor,
                        child: Container(
                          margin: const EdgeInsets.all(6.0),
                          child: Icon(
                            contentIcon,
                            color: theme.iconColor,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (descriptionText != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    descriptionText!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.textColor,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (textBtnleft != null && onBtnLeft != null)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.buttonColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        onBtnLeft!();
                      },
                      child: Text(textBtnleft!),
                    ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.iconColor,
                      side: BorderSide(color: theme.iconColor, width: 1.8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      onBtnRight();
                    },
                    child: Text(textBtnRight ?? ''),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
