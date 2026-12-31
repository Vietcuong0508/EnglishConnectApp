import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:english_connect/ui/widgets/screen_loading_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Bilingual Liquid Glass modal displaying full v1.2.6 Update Notes (features & fixes).
class ReleaseNotesSheet extends StatelessWidget {
  static const String currentVersion = 'v1.2.6';

  const ReleaseNotesSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => SmoothSheetShell(
            emoji: '✨',
            title: Strings.updateNotesTitle,
            maxWidth: 560,
            builder: (_) => const ReleaseNotesSheet(),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final isVi =
        (Localizations.maybeLocaleOf(context)?.languageCode ?? 'en') == 'vi';
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.82;

    final sections =
        isVi
            ? const [
              (
                '🪄 Spotlight 11 Màu Riêng, Chuỗi Từ Khóa & Đè Chữ Đa Trục (Mới v1.2.6)',
                [
                  'Hướng dẫn động Spotlight cho toàn bộ 11 chế độ chơi với 11 tông màu Accent + Halo tách biệt trên vòng màu 360° (không trùng lặp), kèm 10 demo hoạt hình 60fps, tự động chạy lần đầu và xem lại 1 chạm từ nút ?.',
                  'Ra mắt chế độ thứ 11 — Chuỗi Từ Khóa (Keyword Chain): giải chuỗi nhiều từ hàng ngang giao cắt để mở dần cột Từ Khóa dọc vàng kim (3 cấp độ 4–8 chữ), hỗ trợ gợi ý từng hàng và đoán sớm cột Từ Khóa nhận thưởng lớn.',
                  'Nâng cấp Truy Tìm Từ (Word Search) đa trục ngang / dọc / chéo có đè chữ chia sẻ ký tự thông minh cùng dải chọn bán trong suốt giúp dễ đọc giao điểm.',
                  'Tối ưu hiển thị Splash, thanh trạng thái sáng/tối, chuyển toàn bộ HUD/Loading sang icon vector sắc nét hết lỗi ô vuông emoji trên Web và thêm hiệu ứng tải ảnh mượt mà.',
                ],
              ),
              (
                '🚀 Chuẩn phát hành Store Giai đoạn 1 & Truy tìm từ 3 cấp độ (v1.2.5)',
                [
                  'Nhận diện giọng nói native trên Android/iOS (speech_to_text) cho chế độ luyện nói What is this?, bổ sung đầy đủ quyền micro & iOS PrivacyInfo.xcprivacy.',
                  'Khóa an toàn gói mua IAP demo (ẩn gói tiền thật cho đến khi gắn Google Play Billing / StoreKit, kèm nút Khôi phục giao dịch chuẩn Apple), bổ sung trang Chính sách quyền riêng tư ngay trong Cài đặt và trình bắt lỗi toàn cục ErrorReportingService.',
                  'Nâng cấp toàn diện chế độ Truy tìm từ (Word Search): thao tác kéo chống cướp cuộn + hút góc 8 hướng mượt mà, 3 cấp độ 8×8 / 9×9 / 10×10 có từ đặt ngược & chữ nhiễu mồi nhử, giới hạn lượt gợi ý, đồng hồ bấm giờ và chuỗi Combo thưởng XP.',
                ],
              ),
              (
                '🛡️ Kiểm thử toàn diện, Bảo mật, Tối ưu 60fps & WCAG AA (v1.2.4)',
                [
                  'Bảo mật & ổn định lõi: vá chống giả mạo IP rate-limit & CORS trên Cloud Function, sửa mã hóa kép URL từ điển phát âm, khắc phục lỗi tràn số Daily Wordle giữa Web và Mobile, chống mất chủ đề khi JSON lỗi và chống double-tap/race condition trong âm thanh BGM, Web Speech & mua vật phẩm.',
                  'Sửa lưu Theme bằng mã định danh cố định (không còn bị reset về Blue Fresh khi build release Web/APK minify), nâng cấp API RadioGroup mới của Flutter và sửa toàn bộ lỗi tương phản khi tắt Liquid Glass.',
                  'Tối ưu hiệu năng 60fps & nhẹ máy: tách lớp Hiệu ứng Ngày Lễ lên trên kính mờ, bỏ BackdropFilter lặp trong ListView Shop/Profile, gộp shadow Web & dọn sạch 8 gói thừa cùng 61KB dữ liệu chết.',
                  'Nâng chuẩn Accessibility WCAG 2.2 AA cho App, Web và Landing Page (cho phép zoom, WAI-ARIA Tabs điều hướng phím, ảnh Hero WebP nhẹ hơn 89% và sửa lỗi đổi bài nhạc trên Landing).',
                ],
              ),
              (
                '💎 Kính Lỏng Quang Học 7 Lớp có Chiều Sâu 3D (v1.2.3)',
                [
                  'Tái thiết kế toàn bộ LiquidGlassSurface từ lớp pha màu trong suốt phẳng thành hệ thống Kính Lỏng Quang Học 7 Lớp (lấy cảm hứng iOS 26 / visionOS) mượt 60fps trên cả Web & Android.',
                  'Bổ sung khúc xạ tăng độ rực màu nền (ImageFilter.compose + TileMode.clamp), vòm phản chiếu cong 3D (Meniscus Dome), vệt sáng lưỡi liềm giọt pha lê cho nút tròn Play/Nhạc/Cài đặt và ánh sáng hắt ngược đáy kính (Caustic Bounce).',
                  'Thay viền trắng đều bằng viền vát định hướng tán sắc lăng kính nhẹ (trắng rực góc trên-trái, ánh băng lam & tím nhạt ở khúc cua) kết hợp rãnh bóng trong tạo độ dày vật lý ~3mm cho mọi nút, thẻ game và thanh Dock vuốt trượt.',
                ],
              ),
              (
                '🎶 Nhạc AI & 6 Bộ Theme Màu Theo Ngày Lễ (v1.2.2)',
                [
                  'Bổ sung 5 bản nhạc AI phối khí đa nhạc cụ riêng cho từng dịp lễ (🌸 Tết Xuân đàn tranh & sáo trúc, 🎆 Pháo Hoa Năm Mới, 🏮 Đêm Trăng Trung Thu, 💖 Giai Điệu Valentine Rhodes & đàn hạc, 🎃 Vũ Điệu Halloween) — nâng tổng kho lên 13 bản nhạc không bản quyền có gắn nhãn AI.',
                  'Ra mắt 6 bộ Theme màu ngày lễ riêng biệt (Noel Giáng Sinh 🎄, Tết Nguyên Đán 🌸, Pháo Hoa Năm Mới 🎆, Valentine Ngọt Ngào 💖, Đêm Trăng Trung Thu 🏮, Đêm Hội Halloween 🎃) trong popup chọn Theme Liquid Glass hoàn toàn mới.',
                  'Thêm nút "✨ Đồng bộ Theme & Nhạc AI theo lễ" 1 chạm trong Cài đặt giúp đổi đồng bộ cả Màu giao diện + Hiệu ứng rơi + Nhạc AI theo đúng ngày lễ đang chọn.',
                ],
              ),
              (
                '🎄 Khôi phục nền động Big Ben, Hiệu ứng Ngày Lễ & Kéo nối chữ Landing (v1.2.1)',
                [
                  'Khôi phục 100% hoạt ảnh động nền Big Ben trên Trang chủ (gắn controller SimpleAnimation trực tiếp trong onInit của Rive và sửa lỗi cờ ẩn tạm thời trong HomeBackgroundPreloader).',
                  'Ra mắt bộ Hiệu ứng theo Ngày Lễ 60fps tự động theo lịch (❄️ Tuyết rơi & dây đèn Giáng Sinh, 🌸 Hoa đào/Hoa mai Tết, 🎆 Pháo hoa Năm Mới, 🏮 Đèn lồng Trung Thu, 💖 Valentine, 🎃 Halloween) — có thể chọn xem trước hoặc bật/tắt ngay trong Cài đặt.',
                  'Khôi phục đầy đủ thao tác kéo trượt nối từ trực tiếp trên các ô chữ của khung chơi thử Landing Page (hỗ trợ cả quay lui ô chữ) đồng thời giữ nguyên thao tác vuốt cuộn trang mượt mà trên điện thoại.',
                ],
              ),
              (
                '🔥 Thử thách luyện nói "What is this called?", Hình ảnh & 480 Từ CEFR (v1.2.0)',
                [
                  'Đổi tên & làm mới chế độ phát âm theo thử thách hot "What is this called?" kèm huy hiệu 🔥 VOICE CHALLENGE, giọng hỏi/đáp chuẩn ("What is this called?" → "It is called...") và chấm điểm câu trả lời tự nhiên.',
                  'Bổ sung bộ 11 ảnh minh họa AI 3D sắc nét sát từng nghĩa từ (apple, avocado, pineapple, durian, submarine, helicopter, compass, volcano, dolphin, flamingo, chameleon) và ưu tiên hiển thị ngay đầu màn chơi.',
                  'Mở rộng kho từ vựng chuẩn CEFR A1–C1 từ 300 lên 480 từ duy nhất qua 16 chủ đề (thêm Nature, Home, School, Health, Sports, Clothes) với 100% hình ảnh liên tưởng sát nghĩa, IPA & câu ví dụ.',
                  'Tối ưu trang giới thiệu sản phẩm: sửa lỗi chặn cuộn trang ở khung chơi thử trên điện thoại, bỏ chữ Demo ở nút bản Web và thêm ghi chú minh bạch trải nghiệm Web so với App Android.',
                ],
              ),
              (
                '🛡️ Sửa lỗi mở link từ Messenger / Zalo bị đè hướng dẫn (v1.1.5)',
                [
                  'Chuẩn hóa đường dẫn URL chứa tham số theo dõi từ app thứ 3 (?fbclid=..., ?zarsrc=..., ?utm_...) trong AppRouter và bổ sung onGenerateInitialRoutes luôn tạo duy nhất 1 màn khởi đầu — chấm dứt lỗi HomeScreen & hướng dẫn Spotlight bật trước SplashScreen rồi đè lên màn Chào người mới.',
                  'Khóa an toàn ModalRoute.isCurrent trên SplashScreen, HomeScreen, GameScreen và dùng pushNamedAndRemoveUntil để ngăn tuyệt đối việc chồng đè màn hình.',
                ],
              ),
              (
                '🎬 Không còn màn trắng Home & Loading mượt cho mọi Popup (v1.1.4)',
                [
                  'Tải trước file hoạt ảnh nền Big Ben (HomeBackgroundPreloader) ngay trong lúc chạy Splash Screen + phủ nền gradient và màn chắn Loading trên Trang chủ tới khi hoạt ảnh Rive khởi tạo xong hoàn toàn — xóa sạch khoảng trắng nhấp nháy khi vào Home.',
                  'Bổ sung SmoothSheetShell (màn Loading 3 pha riêng) cho các popup Chọn nhạc, Hướng dẫn chơi (từng chế độ & tất cả chế độ) và Ghi chú cập nhật: trượt lên 60fps rồi mới dựng ngầm kính mờ phía sau trước khi hiện ra, hết khựng trên Web.',
                ],
              ),
              (
                '⚡ Tối ưu khung hình Web & Loading chờ tải xong hẳn (v1.1.3)',
                [
                  'Nâng cấp SmoothRouteShell theo cơ chế màn chắn 3 pha (Stack + RouteReadinessScope): màn mới được dựng, tải xong toàn bộ dữ liệu bất đồng bộ và vẽ đủ 2 khung hình GPU phía sau màn Loading trước khi tắt màn Loading mượt mà — loại bỏ hiện tượng khựng khung hình trên Web.',
                  'Tối ưu bán kính làm mờ BackdropFilter của Liquid Glass trên Web (CanvasKit) để giảm ~75% tải GPU trong khi vẫn giữ trọn hiệu ứng kính mờ sang trọng.',
                ],
              ),
              (
                '🚀 Màn hình Loading & Đóng Popup dễ hơn (v1.1.2)',
                [
                  'Bổ sung Màn hình Loading riêng biệt (ScreenLoadingView + SmoothRouteShell) cho tất cả màn chuyển cảnh & 10 chế độ chơi.',
                  'Thêm nút Đóng (✕) ở góc trên, nút Đóng/Xong ở cuối popup chọn nhạc và hỗ trợ chạm ra ngoài vùng tối để đóng nhanh mọi popup (Chọn nhạc, Hướng dẫn, Ghi chú cập nhật).',
                  'Tải trước dữ liệu chủ đề ngay trong lúc hiện Splash Screen để vào màn nhanh hơn.',
                ],
              ),
              (
                '🪄 Hướng dẫn động Spotlight (v1.1.1)',
                [
                  'Tự động soi sáng từng nút thật trên Trang chủ (5 bước) và màn Nối từ (3 bước) cho người chơi mới với vòng halo phát sáng, mũi tên chỉ hướng & bong bóng Liquid Glass.',
                  'Tích hợp mô phỏng chuyển động trực quan: tự vẽ đường ngón tay vuốt nối chữ C → A → T và vuốt trượt thanh Bottom Dock ngay trong hướng dẫn.',
                  'Xem lại Hướng dẫn động bất cứ lúc nào trong Cài đặt hoặc nút (?) khi đang chơi; sửa giới hạn chiều cao hộp hướng dẫn trên màn nhỏ 360px.',
                ],
              ),
              (
                '✨ Giao diện & Trải nghiệm',
                [
                  'Nâng cấp giao diện Liquid Glass trong suốt toàn ứng dụng (có công tắc bật/tắt trong Cài đặt).',
                  'Thiết kế Trang chủ gọn thoáng hơn: nút Khám phá ngắn gọn + thanh Bottom vuốt trượt mượt mà.',
                  'Chuẩn hóa tên English Connect, bộ icon Big Ben E–C mới, Splash Screen 3 lớp & màn chào người mới 3 bước.',
                ],
              ),
              (
                '🎵 Nhạc nền không bản quyền',
                [
                  'Bổ sung 8 bản nhạc vui nhộn (gồm 2 bài Giáng Sinh 🎄❄️, nhạc AI Synthwave 🌆, Quán Cà Phê Lo-Fi ☕…).',
                  'Đổi bài & chỉnh âm lượng chỉ với 1 chạm ngay trên Trang chủ; tự tạm dừng khi thoát nền hoặc thu âm phát âm.',
                  'Thêm cờ kiểm tra ẩn gọn toàn bộ giao diện quảng cáo khi chưa gắn Ads SDK.',
                ],
              ),
              (
                '⚡ Tối ưu hiệu năng & Sửa lỗi',
                [
                  'Sửa triệt để lỗi vuốt quay lại ở màn hình chính & ngăn cướp cử chỉ kéo cạnh trái trong game.',
                  'Sửa lỗi tiêu đề link Web hiển thị app_name và dính icon Flutter cũ.',
                  'Tối ưu 60fps: tạm dừng Rive khi rời Home, tách timer bằng ValueNotifier, gộp AudioPlayer dùng chung & sửa toàn bộ lỗi tràn khung trên màn hình 360px.',
                ],
              ),
            ]
            : const [
              (
                '🪄 11-Color Spotlights, Keyword Chain & Multi-Axis Overlaps (New v1.2.6)',
                [
                  'Custom-colored animated Spotlight guides for all 11 game modes using 11 distinct hue-separated accent & halo palettes across the 360° color wheel (zero collisions), paired with 10 bespoke 60fps animated demos, automatic first-visit launch & 1-tap ? replay.',
                  'Brand-new 11th mode — Keyword Chain: solve staggered horizontal clues to unlock a glowing vertical golden Keyword column across 3 tiers (4–8 letters), with row hints and early Keyword guessing bonuses.',
                  'Multi-Axis Crossing Word Search: horizontal, vertical & diagonal words now actively intersect and share letters with translucent hollow-stroked crossing capsules.',
                  'Polished Splash & status bar contrast, replaced emoji HUD/loading chrome with crisp vector icons (zero Web tofu boxes), and added smooth image fade-in placeholders.',
                ],
              ),
              (
                '🚀 Phase 1 Store Readiness & 3-Tier Word Search (v1.2.5)',
                [
                  'Native Android & iOS voice recognition (speech_to_text) for "What is this?" pronunciation mode, complete with microphone permissions & Apple PrivacyInfo.xcprivacy.',
                  'Store-safe IAP feature gate (hides demo real-money cards until real Play Billing / StoreKit is connected, plus Apple-required Restore Purchases), in-app & public Privacy Policy, and global ErrorReportingService boundary.',
                  'Word Search overhaul: zero-scroll-hijack eager dragging with 8-way angle snapping, 3 progressive tiers (8×8 / 9×9 / 10×10) featuring reversed words & decoy fillers, limited hint quota, live timer & combo bonus XP.',
                ],
              ),
              (
                '🛡️ Full-Stack Audit, Security, 60fps & WCAG 2.2 AA (v1.2.4)',
                [
                  'Security & Core Reliability: hardened Cloud Functions CORS/IP rate limiting, fixed double URL encoding in dictionary lookups, eliminated JS MAX_SAFE_INTEGER Daily Wordle divergence between Web & Mobile, made local topic JSON parsing fault-tolerant, and closed BGM/Web Speech/economy race conditions.',
                  'Minification-Safe Themes & Modern Flutter APIs: persisted themes via explicit stable IDs (never resetting on minified Web/APK builds), migrated deprecated Radio widgets to RadioGroup, and fixed AppBar/button contrast when Liquid Glass is OFF.',
                  '60fps Performance & Asset Slimming: moved HolidayEffectOverlay above glass layers, removed per-scroll BackdropFilters in Shop/Profile, optimized CoachMark & Web glass shadows, and pruned 8 unused packages + 61KB dead data.',
                  'WCAG 2.2 AA Accessibility: enabled Web pinch-to-zoom & prefers-reduced-motion, added WAI-ARIA keyboard tabs & skip link on Landing Page, compressed Hero artwork by 89% (WebP), and fixed Landing audio fallback.',
                ],
              ),
              (
                '💎 7-Layer Optical 3D Liquid Glass Engine (v1.2.3)',
                [
                  'Re-engineered LiquidGlassSurface from flat translucent color mixing into a 7-layer optical Liquid Glass engine inspired by iOS 26 / visionOS at 60fps on both Web & Android.',
                  'Added vibrance-boosted backdrop refraction (ImageFilter.compose + TileMode.clamp), curved 3D meniscus specular domes, spherical dewdrop crescent catchlights on Play/Music/Settings orbs, and lower internal caustic bounce.',
                  'Replaced uniform white outlines with an anisotropic prismatic rim (bright top-left peak, ice-cyan & lavender chromatic dispersion, warm exit bounce) plus recessed inner bevel thickness across all cards, modals, and the Swipeable Glass Dock.',
                ],
              ),
              (
                '🎶 Holiday AI Soundtracks & 6 Seasonal Themes (v1.2.2)',
                [
                  'Composed 5 new multi-instrument Holiday AI soundtracks (🌸 Tết Spring Zither & Flute, 🎆 New Year Celebration, 🏮 Mid-Autumn Lanterns, 💖 Valentine Serenade, 🎃 Spooky Playful Waltz) — expanding the library to 13 royalty-free tracks with AI badges.',
                  'Launched 6 bespoke Seasonal Holiday Themes (Christmas 🎄, Lunar New Year 🌸, New Year Gala 🎆, Valentine Rose 💖, Mid-Autumn Moon 🏮, Halloween Night 🎃) in a redesigned Liquid Glass Theme Picker.',
                  'Added a 1-tap "✨ Sync Matching Holiday Theme & AI Music" action in Settings to apply matching Theme + Particles + AI Soundtrack together.',
                ],
              ),
              (
                '🎄 Restored Big Ben Animation, Holiday Effects & Landing Drag-Connect (v1.2.1)',
                [
                  'Fixed frozen Home Big Ben Rive background by explicitly attaching SimpleAnimation in onInit and preventing transient preload failures from hiding Rive.',
                  'Added a 60fps Seasonal & Holiday Effects engine (❄️ Christmas snow & fairy lights, 🌸 Lunar New Year blossoms, 🎆 New Year fireworks, 🏮 Mid-Autumn lanterns, 💖 Valentine hearts, 🎃 Halloween) with Auto calendar detection and manual picker/off switch in Settings.',
                  'Restored smooth touch & mouse drag-to-connect (with backtracking) directly from letter tiles on the Landing Page preview while preserving unobstructed vertical mobile scrolling everywhere else.',
                ],
              ),
              (
                '🔥 Viral "What is this called?" Mode, AI Art & 480 CEFR Words (v1.2.0)',
                [
                  'Rebranded the voice speaking mode to the viral "What is this called?" speaking challenge with a 🔥 VOICE CHALLENGE badge, spoken "What is this called?" / "It is called..." prompts, and natural phrase scoring.',
                  'Added 11 studio-grade meaning-accurate 3D AI flashcard illustrations (apple, avocado, pineapple, durian, submarine, helicopter, compass, volcano, dolphin, flamingo, chameleon) prioritized first in speaking sessions.',
                  'Expanded BuiltInVocabulary from 300 to 480 unique CEFR A1–C1 words across 16 topics (+Nature, Home, School, Health, Sports, Clothes) with 100% explicit visual mapping, IPA, and natural example sentences.',
                  'Polished the Product Landing Page: fixed blocked vertical scrolling on the mobile mini-game preview, removed "Demo" from Web CTAs, and added a transparent Web vs Android App experience note.',
                ],
              ),
              (
                '🛡️ Fixed Messenger / Zalo In-App Browser Overlay Bug (v1.1.5)',
                [
                  'Normalized third-party tracking URLs (?fbclid=..., ?zarsrc=..., ?utm_...) in AppRouter and added onGenerateInitialRoutes returning a single root route — preventing HomeScreen & CoachMarkOverlay from appearing ahead of SplashScreen or overlapping OnboardingScreen.',
                  'Added strict ModalRoute.isCurrent guards on SplashScreen, HomeScreen, and GameScreen plus pushNamedAndRemoveUntil clean stack transitions.',
                ],
              ),
              (
                '🎬 Zero Home White Flash & Smooth Popup Loading Curtains (v1.1.4)',
                [
                  'Preloaded and cached the Home Big Ben Rive animation during SplashScreen (HomeBackgroundPreloader), added a themed gradient base + ScreenLoadingView ready curtain on HomeScreen so a blank white frame can never flash before the animation appears.',
                  'Wrapped Music Picker, How-to-Play Guides (single & all modes), and Update Notes popups in SmoothSheetShell — sliding up at 60fps with a compact loading card while pre-rendering frosted glass content invisibly behind the curtain.',
                ],
              ),
              (
                '⚡ Zero-Stutter Web Frames & True Post-Load Curtain (v1.1.3)',
                [
                  'Upgraded SmoothRouteShell to a 3-phase Stack + RouteReadinessScope curtain: destination screens mount, complete all async loading, and paint 2 settled GPU frames invisibly behind the opaque Loading Screen before it fades away — eliminating Web frame stutter.',
                  'Tuned Liquid Glass BackdropFilter blur radius on Flutter Web (CanvasKit) to cut GPU blur work by ~75% while preserving crisp frosted glass aesthetics.',
                ],
              ),
              (
                '🚀 Smooth Loading Screens & Easy Popup Close (v1.1.2)',
                [
                  'Added dedicated lightweight Loading Screens (ScreenLoadingView + SmoothRouteShell) across all pushed routes and all 10 game modes.',
                  'Added a top-right Close (✕) button, a bottom Close button, and tap-outside-to-dismiss backdrop support on the Music Picker and all modal sheets.',
                  'Pre-warmed local topics silently during SplashScreen for faster screen entry.',
                ],
              ),
              (
                '🪄 Interactive Spotlight Coach-Marks (v1.1.1)',
                [
                  'First-time animated spotlight walkthroughs on Home (5 steps) and Classic Word Connect (3 steps) with glowing halo cutouts, bouncing pointer arrows & Liquid Glass tooltips.',
                  'Built-in live visual play demos showing an animated finger connecting C → A → T and gliding across the swipeable Bottom Dock.',
                  'Replay the Interactive Spotlight Tour anytime from Settings or the in-game (?) Guide sheet; constrained modal height cleanly on compact 360px phones.',
                ],
              ),
              (
                '✨ Liquid Glass UI & Experience',
                [
                  'App-wide frosted Liquid Glass surfaces with an instant ON/OFF toggle in Settings.',
                  'Cleaner Home screen with a concise Explore button and an interactive swipeable bottom dock.',
                  'Standardized English Connect branding, custom Big Ben E–C icons, 3-layer Splash Screen & 3-step First-Time Onboarding.',
                ],
              ),
              (
                '🎵 Royalty-Free Background Music',
                [
                  '8 built-in cheerful tracks including 2 Christmas songs 🎄❄️, AI Neon Synthwave 🌆, Rainy Café Lo-Fi ☕ & more.',
                  '1-tap track switcher & volume control right from Home; auto-pauses in background and during voice recording.',
                  'Centralized adsEnabled flag keeping all ad banners & ad store cards hidden until a real Ads SDK is enabled.',
                ],
              ),
              (
                '⚡ Performance & Bug Fixes',
                [
                  'Fixed Home root swipe-back bug and prevented edge-swipe gesture conflicts during drag games.',
                  'Fixed Web page title showing raw "app_name" and stale cached Flutter favicon.',
                  'Boosted FPS: off-screen Rive pausing, ValueNotifier timer scoping, shared SFX player, and zero-overflow compact 360px phone layouts.',
                ],
              ),
            ];

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: maxSheetHeight,
          ),
          child: LiquidGlassSurface(
            margin: const EdgeInsets.fromLTRB(12, 16, 12, 12),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            borderRadius: 28,
            blurSigma: 18,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: theme.textColor.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.iconColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        currentVersion,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: theme.iconColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        Strings.updateNotesTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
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
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: sections.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final (heading, bullets) = sections[idx];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: LiquidGlassSurface.decoration(
                          context,
                          theme,
                          borderRadius: 18,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              heading,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: theme.iconColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...bullets.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '• ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: theme.iconColor,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        item,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.4,
                                          color: theme.textColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.iconColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      Strings.guideGotIt,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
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
}
