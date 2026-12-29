import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Bilingual in-app Privacy Policy & Terms of Service modal sheet
/// (works 100% offline and displays the public Store compliance URL).
class PrivacyPolicySheet extends StatelessWidget {
  static const String publicPolicyUrl =
      'https://vietcuong0508.github.io/EnglishConnectApp/landing/privacy.html';

  const PrivacyPolicySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => SmoothSheetShell(
            emoji: '🛡️',
            title: Strings.privacyPolicyTitle,
            maxWidth: 540,
            builder: (_) => const PrivacyPolicySheet(),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final isVi = Localizations.localeOf(context).languageCode == 'vi';
    final maxHeight = MediaQuery.of(context).size.height * 0.84;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 540, maxHeight: maxHeight),
          child: LiquidGlassSurface(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              borderRadius: 24,
              blurSigma: 24,
              tintColor: theme.cardColor,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.textColor.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.privacy_tip_outlined,
                        color: theme.iconColor,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          Strings.privacyPolicyTitle,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: theme.textColor,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: Strings.close,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          color: theme.textColor.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _section(
                            theme,
                            isVi
                                ? '1. Lưu trữ cục bộ ưu tiên quyền riêng tư'
                                : '1. Local-First Privacy Storage',
                            isVi
                                ? 'Tiến trình học (XP, chuỗi ngày, xu, thành tích, chủ đề tự tạo và cài đặt) được lưu trực tiếp trên thiết bị của bạn. English Connect không bán dữ liệu cá nhân và không theo dõi quảng cáo xuyên ứng dụng.'
                                : 'Your learning progress (XP, streaks, coins, achievements, custom topics, and settings) is stored locally on your device. English Connect does not sell personal data or perform cross-app ad tracking.',
                          ),
                          _section(
                            theme,
                            isVi
                                ? '2. Yêu cầu mạng HTTPS khi tra từ điển'
                                : '2. Optional HTTPS Dictionary Lookups',
                            isVi
                                ? 'Chỉ khi bạn tự thêm từ vựng mới, ứng dụng gửi từ tiếng Anh qua kết nối mã hóa HTTPS tới dịch vụ dịch/từ điển (Google Translate / MyMemory / DictionaryAPI / Datamuse) để gợi ý nghĩa tiếng Việt và phiên âm IPA.'
                                : 'Only when you add custom vocabulary, the app sends the typed English word over encrypted HTTPS to translation/dictionary services (Google Translate / MyMemory / DictionaryAPI / Datamuse) to suggest Vietnamese meanings and IPA phonetics.',
                          ),
                          _section(
                            theme,
                            isVi
                                ? '3. Quyền Micro & Nhận diện giọng nói (Tùy chọn)'
                                : '3. Optional Microphone & Speech Recognition',
                            isVi
                                ? 'Chế độ "What is this?" chỉ xin quyền Micro khi bạn bấm nút nói để chấm phát âm qua bộ nhận diện hệ thống (Android/iOS/Web Speech). Ứng dụng không ghi âm lưu trữ hay tải giọng nói lên máy chủ riêng.'
                                : '"What is this?" mode requests microphone permission only when you tap Speak to evaluate pronunciation via the OS/browser speech recognizer. Audio is never recorded or uploaded to our own servers.',
                          ),
                          _section(
                            theme,
                            isVi
                                ? '4. Quyền xóa dữ liệu & Điều khoản sử dụng'
                                : '4. Data Deletion & Terms of Use',
                            isVi
                                ? 'Bạn có thể xóa toàn bộ dữ liệu bất cứ lúc nào bằng cách gỡ cài đặt ứng dụng hoặc dùng chức năng đặt lại tiến trình trong Hồ sơ. Ứng dụng cung cấp miễn phí cho mục đích học tiếng Anh cá nhân.'
                                : 'You can delete all local data anytime by uninstalling the app or resetting your profile progress. The app is provided for personal English learning.',
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.textColor.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.borderColor.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    publicPolicyUrl,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: theme.textColor.withValues(
                                        alpha: 0.82,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copy URL',
                                  constraints: const BoxConstraints(
                                    minWidth: 40,
                                    minHeight: 40,
                                  ),
                                  icon: Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                    color: theme.iconColor,
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      const ClipboardData(
                                        text: publicPolicyUrl,
                                      ),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isVi
                                              ? 'Đã sao chép liên kết Chính sách quyền riêng tư'
                                              : 'Privacy Policy URL copied',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    );
  }

  Widget _section(ThemeColors theme, String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: theme.textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: theme.textColor.withValues(alpha: 0.82),
            ),
          ),
        ],
      ),
    );
  }
}
