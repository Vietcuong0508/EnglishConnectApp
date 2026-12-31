/* ==========================================================================
   English Connect Landing Page — Interactive Controller
   1. Bilingual VI/EN dictionary & live switcher
   2. Playable Word Connect mini-game (tap + pointer-drag + SVG path + SFX + confetti)
   3. Live Liquid Glass ON/OFF preview switch & subtle 3D phone tilt
   4. Interactive 10-Mode Explorer
   5. Live 13-Track Royalty-Free & Holiday AI BGM Audio Player (real MP3 playback)
   6. Scroll-reveal choreography & Copy Link toast
   ========================================================================== */

(function () {
  'use strict';

  const WEB_DEMO_URL = 'https://vietcuong0508.github.io/EnglishConnectApp/';
  const AUDIO_BASE_REL = '../assets/assets/sounds/';
  const AUDIO_BASE_ABS =
    'https://vietcuong0508.github.io/EnglishConnectApp/assets/assets/sounds/';

  /* ------------------------------------------------------------------------
     1. Translations (VI & EN)
     ------------------------------------------------------------------------ */
  const I18N = {
    vi: {
      skip_to_content: 'Bỏ qua đến nội dung chính',
      nav_modes: '11 Chế độ',
      nav_features: 'Điểm nổi bật',
      nav_music: 'Nhạc nền',
      nav_download: 'Tải ứng dụng',
      nav_play_web: 'Chơi trên Web',
      hero_eyebrow: 'ENGLISH CONNECT · PHIÊN BẢN v1.2.6',
      hero_title: 'Chơi chữ cực cuốn. Bứt phá tiếng Anh mỗi ngày.',
      hero_subtitle:
        'Kết hợp 11 chế độ chơi gây nghiện từ Nối chữ, Chuỗi Từ Khóa, Truy Tìm Từ đa trục đè chữ, thử thách luyện nói “What is this called?”, Đấu PK 1v1 đến Leo Tháp Boss — hướng dẫn Spotlight 11 màu riêng, 480+ từ CEFR A1–C1, Kính Lỏng Quang Học 3D & 13 nhạc AI ngày lễ.',
      cta_web_play: 'Chơi bản Web ngay',
      cta_download_apk: 'Tải App Android (APK v1.2.6)',
      cta_download_apk_full: 'Tải APK v1.2.6 (ARM64)',
      cta_copy_link: 'Sao chép link',
      cta_github: 'Mã nguồn GitHub',
      hero_web_note:
        'ℹ️ Lưu ý: Một số trải nghiệm trên bản Web (độ mượt 60fps, kính mờ toàn phần, phản hồi micro/rung và chơi offline) có thể chưa tốt bằng bản App Android.',
      metric_modes: 'Chế độ chơi',
      metric_words: 'Từ CEFR A1–C1',
      metric_topics: 'Chủ đề sát nghĩa',
      metric_ads: 'Quảng cáo làm phiền',
      stage_try_label: 'Thử nối từ ngay tại đây',
      mini_hint_tap: 'Chạm hoặc kéo nối trực tiếp từ các chữ cái',
      mini_status_ready: 'Chọn từng chữ để ghép từ',
      mini_status_correct: 'Chính xác! +25 🪙',
      mini_status_wrong: 'Chưa đúng, thử lại nhé!',
      mini_reset: 'Xóa chọn',
      modes_kicker: 'KHÁM PHÁ HỆ SINH THÁI TRÒ CHƠI',
      modes_title: '11 chế độ chơi — không bao giờ nhàm chán',
      modes_desc:
        'Từ nối chữ thư giãn, Chuỗi Từ Khóa, Truy Tìm Từ đa trục đè chữ (8×8–10×10), thử thách luyện nói “What is this called?” đến leo Tháp Boss 10 ải và đấu PK 1v1 kịch tính.',
      mode_try_cta: 'Mở bản Web chơi chế độ này →',
      pillars_kicker: 'CHĂM CHÚT TỪNG KHUNG HÌNH',
      pillars_title: 'Thiết kế chuẩn sản phẩm thương mại',
      pillars_desc:
        'Mọi tương tác đều được tối ưu tốc độ, bố cục gọn gàng cho điện thoại nhỏ lẫn màn hình lớn và thân thiện tuyệt đối với người chơi mới.',
      p1_title: 'Kính Lỏng Quang Học 3D & 6 Theme Ngày Lễ',
      p1_desc:
        'Hiệu ứng Liquid Glass 7 lớp có chiều sâu 3D thật (vòm cong khúc xạ, viền vát tán sắc lăng kính, bóng đổ đa tầng) kết hợp 6 Theme màu lễ hội và màn chắn Loading 3 pha mượt mà.',
      p2_title: 'Hướng dẫn động Spotlight 11 màu & Minh họa AI sát nghĩa',
      p2_desc:
        'Mỗi chế độ chơi đều có hướng dẫn động Spotlight mang màu sắc và demo hoạt hình 60fps riêng không trùng lặp, kèm bộ ảnh minh họa AI 3D sắc nét chuẩn từng từ vựng.',
      p3_title: '480+ từ vựng CEFR A1–C1 & 16 chủ đề',
      p3_desc:
        'Kho 480 từ chuẩn nghĩa qua 16 chủ đề thiết yếu (Thiên nhiên, Nhà cửa, Trường học, Sức khỏe, Thể thao, Trang phục…), kèm phiên âm IPA, câu ví dụ thực tế và phát âm bản xứ.',
      music_kicker: 'ÂM THANH TRUYỀN CẢM HỨNG',
      music_title: 'Nghe thử ngay 13 bản nhạc nền & nhạc AI ngày lễ',
      music_desc:
        'Đầy đủ nhạc AI Giáng Sinh, Tết Xuân đàn tranh & sáo trúc, Pháo Hoa Năm Mới, Đêm Trăng Trung Thu, Valentine, Halloween, Synthwave & Lo-Fi — đổi bài 1 chạm ngay trên Trang chủ.',
      music_play: '▶ Nghe thử',
      music_pause: '⏸ Tạm dừng',
      music_ready: 'Nhấn để phát nhạc gốc từ ứng dụng',
      music_playing: 'Đang phát bản nhạc gốc từ English Connect',
      music_loading: 'Đang nạp bản nhạc...',
      music_error: 'Không phát được nhạc — vui lòng thử lại.',
      dl_kicker: 'TRẢI NGHIỆM NGAY HÔM NAY',
      dl_title: 'Chơi ngay trên Web hoặc tải App Android',
      dl_desc:
        'Hoàn toàn miễn phí, không cần tạo tài khoản phức tạp, không quảng cáo chen ngang. Chọn cách trải nghiệm thuận tiện nhất cho thiết bị của bạn.',
      dl_web_tag: 'CHƠI TỨC THÌ · MỌI THIẾT BỊ',
      dl_web_title: 'Bản Web trực tuyến',
      dl_web_desc:
        'Mở trực tiếp trên Safari (iPhone/iPad), Chrome (Android) hoặc máy tính mà không cần tải file cài đặt.',
      dl_web_s1: 'Đầy đủ 11 chế độ chơi, Spotlight 11 màu riêng, 480+ từ CEFR & 13 nhạc AI',
      dl_web_s2: 'Tối ưu mở link từ Messenger, Zalo & trình duyệt di động',
      dl_web_s3: 'Lưu tiến độ học tự động ngay trên trình duyệt của bạn',
      dl_web_caveat:
        '⚠️ Lưu ý trải nghiệm Web: Hiệu ứng kính mờ được tối giản nhẹ cho GPU trình duyệt, chưa hỗ trợ rung phản hồi (haptics), micro/giọng đọc phụ thuộc từng trình duyệt và cần kết nối mạng. Để mượt 60fps trọn vẹn & chơi offline, hãy dùng App Android.',
      dl_apk_tag: 'ANDROID RELEASE · v1.2.6+14',
      dl_apk_title: 'Ứng dụng Android (APK ARM64)',
      dl_apk_desc:
        'Bản đóng gói native tối ưu cho điện thoại Android hiện đại — mượt 60fps, phản hồi rung xúc giác (haptics), giọng đọc ổn định và chơi offline mọi lúc.',
      dl_apk_s1: 'Bản phát hành ARM64 mượt mà · 11 chế độ, 480 từ & 13 nhạc AI offline',
      dl_apk_s2: 'Kính Lỏng Quang Học 7 lớp full-blur & nền động Big Ben Rive',
      dl_apk_s3: 'Phát âm giọng đọc mượt mà, lưu dữ liệu cục bộ 100%',
      dl_apk_note:
        'Hướng dẫn cài đặt nhanh: Tải file APK → Mở file → Chọn “Cho phép cài đặt ứng dụng từ nguồn này” → Cài đặt & trải nghiệm.',
      rel_heading: 'Nhật ký cập nhật mới nhất',
      rel_view_all: 'Xem đầy đủ Changelog →',
      rel_126:
        'Hướng dẫn động Spotlight 11 màu riêng không trùng lặp + demo 60fps cho cả 11 chế độ, ra mắt chế độ mới Chuỗi Từ Khóa & nâng cấp Truy Tìm Từ đa trục đè chữ.',
      rel_125:
        'Chuẩn phát hành Store Giai đoạn 1: nhận diện giọng nói native Android/iOS, Chính sách quyền riêng tư, bắt lỗi toàn cục, CI/CD & nâng cấp Truy tìm từ 3 cấp độ.',
      rel_124:
        'Rà soát toàn diện bảo mật, hiệu năng 60fps Web/Mobile, độ tương phản WCAG AA, ổn định lưu Theme & tối ưu dung lượng ảnh/APK.',
      rel_123:
        'Nâng cấp Liquid Glass Quang Học 7 Lớp có chiều sâu 3D thật (khúc xạ rực màu, vòm cong giọt pha lê, viền vát tán sắc lăng kính).',
      rel_122:
        'Thêm 5 bản nhạc AI ngày lễ (13 bài), 6 bộ Theme màu lễ hội (Noel, Tết, Trung Thu, Valentine, Halloween…) & đồng bộ 1 chạm.',
      rel_121:
        'Khôi phục nền động Big Ben, ra mắt bộ Hiệu ứng Ngày Lễ 60fps & kéo nối chữ mượt trên Landing.',
      footer_web: 'Bản Web',
      footer_apk: 'Tải APK v1.2.6',
      footer_privacy: 'Quyền riêng tư',
      footer_copy:
        '© 2026 English Connect · Xây dựng bằng Flutter · Miễn phí trải nghiệm trên Web & Android.',
      toast_copied: 'Đã sao chép link bản Web — sẵn sàng chia sẻ!',
    },
    en: {
      skip_to_content: 'Skip to main content',
      nav_modes: '11 Modes',
      nav_features: 'Highlights',
      nav_music: 'Soundtrack',
      nav_download: 'Download',
      nav_play_web: 'Play on Web',
      hero_eyebrow: 'ENGLISH CONNECT · RELEASE v1.2.6',
      hero_title: 'Addictive word play. Faster English mastery.',
      hero_subtitle:
        'Eleven handcrafted game modes — Classic Word Connect, Keyword Chain, multi-axis overlapping Word Search, the “What is this called?” voice challenge, 1v1 PK Arena & Boss Rush — plus 11-color animated Spotlight guides, 480+ CEFR words, 3D Liquid Glass & 13 Holiday AI tracks.',
      cta_web_play: 'Play Web Version',
      cta_download_apk: 'Download Android APK (v1.2.6)',
      cta_download_apk_full: 'Download APK v1.2.6 (ARM64)',
      cta_copy_link: 'Copy Web Link',
      cta_github: 'View on GitHub',
      hero_web_note:
        'ℹ️ Note: Some experiences on the Web version (60fps full-blur Liquid Glass, microphone/TTS response, haptics & offline play) may not feel as smooth as the native Android App.',
      metric_modes: 'Game Modes',
      metric_words: 'CEFR A1–C1 Words',
      metric_topics: 'Curated Topics',
      metric_ads: 'Intrusive Ads',
      stage_try_label: 'Try connecting letters right here',
      mini_hint_tap: 'Tap or drag directly across the letter tiles',
      mini_status_ready: 'Select letters to spell the word',
      mini_status_correct: 'Spot on! +25 🪙',
      mini_status_wrong: 'Not quite — try again!',
      mini_reset: 'Clear',
      modes_kicker: 'EXPLORE THE GAME SUITE',
      modes_title: '11 distinct modes — zero repetition',
      modes_desc:
        'Switch effortlessly between relaxing word wheels, Keyword Chain, multi-axis overlapping Word Search (8×8–10×10), the “What is this called?” voice challenge, 10-stage Boss Rush, and 1v1 PK duels.',
      mode_try_cta: 'Play this mode on Web →',
      pillars_kicker: 'ENGINEERED FOR DELIGHT',
      pillars_title: 'Crafted like a flagship store title',
      pillars_desc:
        'Every transition, touch target, and audio cue is tuned for effortless 60fps smoothness across compact 360px phones and desktop browsers.',
      p1_title: '3D Optical Liquid Glass & 6 Holiday Themes',
      p1_desc:
        'True 7-layer optical Liquid Glass (vibrance refraction, curved meniscus dome, prismatic beveled rims & deep elevation shadows) paired with 6 Holiday Themes and 3-phase loading curtains.',
      p2_title: '11-Color Animated Spotlights & Meaning-Accurate AI Art',
      p2_desc:
        'Every single game mode features its own non-duplicate Spotlight accent/halo color with a bespoke 60fps animated demo, paired with vivid 3D studio AI flashcard art.',
      p3_title: '480+ CEFR A1–C1 Words across 16 Topics',
      p3_desc:
        'Curated vocabulary covering Nature, Home, School, Health, Sports, Clothes, Travel & more — complete with IPA, natural example sentences, and adjustable native TTS.',
      music_kicker: 'CURATED SOUNDTRACK',
      music_title: 'Preview all 13 built-in & Holiday AI tracks',
      music_desc:
        'Includes Christmas chimes, Tết zither & bamboo flute, New Year fanfare, Mid-Autumn lanterns, Valentine Rhodes, Halloween waltz, Synthwave & Lo-Fi — 1-tap switching from Home.',
      music_play: '▶ Preview Track',
      music_pause: '⏸ Pause',
      music_ready: 'Press play to hear the real in-app track',
      music_playing: 'Streaming original English Connect soundtrack',
      music_loading: 'Loading track...',
      music_error: 'Unable to play track — please try again.',
      dl_kicker: 'START PLAYING TODAY',
      dl_title: 'Play instantly on Web or install Android APK',
      dl_desc:
        'Completely free, zero sign-up walls, and zero ad clutter. Pick the experience that fits your device best.',
      dl_web_tag: 'INSTANT PLAY · ANY DEVICE',
      dl_web_title: 'Web Version (Browser)',
      dl_web_desc:
        'Runs directly in Safari (iOS), Chrome (Android), and desktop browsers with zero installation required.',
      dl_web_s1: 'All 11 game modes, 11-color Spotlights, 480+ CEFR words & 13 Holiday AI tracks',
      dl_web_s2: 'Tested cleanly inside Messenger, Zalo & mobile browsers',
      dl_web_s3: 'Saves your XP, coins & streak automatically in browser storage',
      dl_web_caveat:
        '⚠️ Web Experience Note: Liquid Glass blur is lighter for browser GPUs, haptic vibration isn’t available, microphone/TTS depends on browser permissions, and an internet connection is required. For full 60fps smoothness & offline play, install the Android App.',
      dl_apk_tag: 'ANDROID RELEASE · v1.2.6+14',
      dl_apk_title: 'Android Native App (ARM64 APK)',
      dl_apk_desc:
        'Release-signed native Android build tuned for silky 60fps visuals, crisp haptic feedback, reliable TTS speech, and offline play anywhere.',
      dl_apk_s1: 'Native ARM64 release · 11 modes, 480 words & 13 AI tracks offline',
      dl_apk_s2: '7-layer optical Liquid Glass full-blur & animated Big Ben Rive stage',
      dl_apk_s3: 'Fast native TTS speech & 100% local privacy-first storage',
      dl_apk_note:
        'Quick install: Download APK → Open file → Enable “Install from this source” → Install & play.',
      rel_heading: 'Latest Release Highlights',
      rel_view_all: 'Read Full Changelog →',
      rel_126:
        'Custom 11-color non-duplicate animated Spotlight guides + 60fps demos for every mode, brand-new Keyword Chain mode & multi-axis overlapping Word Search.',
      rel_125:
        'Phase 1 Store Readiness: native Android/iOS voice recognition, public & in-app Privacy Policy, global error boundary, CI/CD & 3-tier Word Search overhaul.',
      rel_124:
        'Full-stack security hardening, Web/Mobile 60fps GPU & audio fixes, WCAG 2.2 AA contrast & keyboard polish, minified theme persistence & leaner Web/APK assets.',
      rel_123:
        'Upgraded to 7-Layer Optical 3D Liquid Glass (vibrance refraction, curved crystal dome, prismatic beveled rims & depth shadows).',
      rel_122:
        'Added 5 Holiday AI soundtracks (13 tracks), 6 Seasonal Holiday Themes (Christmas, Tết, Mid-Autumn, Valentine, Halloween…) & 1-tap sync.',
      rel_121:
        'Restored Big Ben animated Home stage, added 60fps Seasonal Holiday Effects & touch drag-connect on Landing.',
      footer_web: 'Web App',
      footer_apk: 'Download APK v1.2.6',
      footer_privacy: 'Privacy',
      footer_copy:
        '© 2026 English Connect · Built with Flutter · Free to play on Web & Android.',
      toast_copied: 'Web link copied — ready to share!',
    },
  };

  let currentLang = 'vi';

  /* ------------------------------------------------------------------------
     2. Interactive 10 Modes Data
     ------------------------------------------------------------------------ */
  const MODES = [
    {
      id: 'boss',
      emoji: '🐉',
      short: { vi: 'Tháp Boss', en: 'Boss Rush' },
      tag: { vi: 'CHẾ ĐỘ ĐẶC BIỆT', en: 'SPECIAL MODE' },
      cefr: 'A1 – C1',
      title: { vi: 'Tháp Boss 10 Ải Hỗn Hợp', en: 'Special Mode: Boss Rush Tower' },
      desc: {
        vi: 'Thử thách kỹ năng toàn diện qua 10 tầng tháp kết hợp Nhìn hình, Nghe âm thanh, Điền câu và Phản xạ nhanh — gây sát thương chí mạng x2 và mở rương kho báu.',
        en: 'Conquer 10 hybrid tower stages blending Visual, Audio, Context Sentence, and Speed skills — trigger Crit x2 strikes and unlock the Boss Treasure Chest.',
      },
      points: {
        vi: [
          'Thanh máu Boss 1000 HP & đòn chí mạng x2 khi giữ chuỗi',
          'Khiên bảo vệ chuỗi (Streak Freeze) cứu nguy tự động',
          'Mở rương thưởng lớn Xu & Huy hiệu Thợ săn Boss',
        ],
        en: [
          'Live Boss HP bar & Crit x2 combo strikes',
          'Streak Freeze Shield automatically saves fatal mistakes',
          'Big coin chest & Ultimate Boss Slayer achievement',
        ],
      },
      chips: [
        { text: '🐉 HP 1000', cls: '' },
        { text: '💥 CRIT x2', cls: 'accent' },
        { text: '🎁 +120 🪙', cls: 'teal' },
      ],
      caption: {
        vi: 'Mỗi tầng là một dạng câu hỏi khác nhau giữ nhịp chơi cực kỳ lôi cuốn.',
        en: 'Every stage shifts skill type to keep adrenaline and recall razor-sharp.',
      },
    },
    {
      id: 'speak',
      emoji: '🎙️',
      short: { vi: 'What is this called?', en: 'What is this called?' },
      tag: { vi: '🔥 LUYỆN NÓI HOT', en: '🔥 VOICE CHALLENGE' },
      cefr: 'A1 – C1',
      title: {
        vi: 'What is this called? · Luyện Nói',
        en: 'What is this called? · Voice Challenge',
      },
      desc: {
        vi: 'Thử thách phản xạ tiếng Anh cực cuốn: nhìn thẻ hình ảnh sát nghĩa, nghe câu hỏi “What is this called?” và nói nhanh câu trả lời bằng micro để chấm điểm phát âm tức thì.',
        en: 'Fast-paced spoken English challenge: view vivid visual cues, hear “What is this called?”, and speak your answer aloud for instant pronunciation accuracy scoring.',
      },
      points: {
        vi: [
          'Nhận diện tự nhiên câu trả lời trend (“It’s called an apple” hoặc “Apple”)',
          'Ưu tiên bộ thẻ ảnh minh họa AI 3D sắc nét & tự dừng nhạc nền khi bật micro',
          'Hỗ trợ nghe đọc mẫu chậm 0.6x & chế độ chạm/gõ khi ở nơi yên tĩnh',
        ],
        en: [
          'Scores natural trend phrases (“It’s called an apple”) and single words',
          'Prioritizes studio AI flashcards & auto-pauses BGM while listening',
          'Includes 0.6x slow sample audio & quiet-room quick-pick fallback',
        ],
      },
      chips: [
        { text: '🔥 What is this called?', cls: '' },
        { text: '🎙️ "It\'s called a durian"', cls: 'accent' },
        { text: '✅ 100%', cls: 'teal' },
      ],
      caption: {
        vi: 'Bắt nhịp trend nói tiếng Anh siêu cuốn — nhìn ảnh bật phản xạ ngay lập tức.',
        en: 'Viral speaking rhythm that turns vivid imagery into instant spoken recall.',
      },
    },
    {
      id: 'classic',
      emoji: '🎯',
      short: { vi: 'Nối chữ', en: 'Word Connect' },
      tag: { vi: 'CỔ ĐIỂN', en: 'CLASSIC CORE' },
      cefr: 'A1 – C1',
      title: { vi: 'Nối chữ vòng tròn cổ điển', en: 'Classic Word Connect' },
      desc: {
        vi: 'Kéo trượt ngón tay hoặc chạm từng chữ cái trên vòng tròn để ghép thành từ tiếng Anh đúng nghĩa & hình ảnh liên tưởng, hỗ trợ hướng dẫn động Spotlight.',
        en: 'Drag across circular letter tiles (or tap one by one) to spell the target English word with visual clues, native audio, and interactive Spotlight tips.',
      },
      points: {
        vi: [
          'Kéo đường sáng nối chữ mượt mà hoặc chạm chọn từng chữ linh hoạt',
          'Đầy đủ trợ giúp: Gợi ý chữ 💡, Phát âm 🔊, Đảo chữ 🔀, Xóa nhanh ⌫',
          'Chơi theo 16 chủ đề tích hợp hoặc bộ từ vựng do chính bạn tự tạo',
        ],
        en: [
          'Supports both smooth drag-connect and effortless single-tap selection',
          'Instant Hint 💡, Pronounce 🔊, Shuffle 🔀, and Clear ⌫ tools',
          'Play 16 built-in topics or your own custom vocabulary decks',
        ],
      },
      chips: [
        { text: 'C → A → T', cls: 'accent' },
        { text: '🐱 Con mèo', cls: '' },
        { text: '🔊 /kæt/', cls: 'teal' },
      ],
      caption: {
        vi: 'Chế độ kinh điển giúp ghi nhớ chính tả và mặt chữ siêu nhanh.',
        en: 'Timeless letter-wheel gameplay that locks spelling into memory.',
      },
    },
    {
      id: 'pk',
      emoji: '⚔️',
      short: { vi: 'Đấu PK 1v1', en: 'PK Arena 1v1' },
      tag: { vi: 'ĐỐI KHÁNG', en: 'COMPETITIVE' },
      cefr: 'A2 – C1',
      title: { vi: 'Đấu trường PK 1v1 theo hạng', en: '1v1 PK Arena Leagues' },
      desc: {
        vi: 'Chọn giải đấu Đồng, Bạc, Vàng hoặc Kim Cương để so tài tốc độ từ vựng 1v1, tích lũy Cúp PK và leo top Bảng xếp hạng.',
        en: 'Pick Bronze, Silver, Gold, or Diamond tiers to duel rivals in rapid-fire vocabulary rounds, win PK Trophies, and climb the Leaderboard.',
      },
      points: {
        vi: [
          '4 hạng đấu tăng dần mức thưởng Xu và điểm Cúp',
          'Đồng hồ đếm ngược mượt mà không giật khung hình',
          'Kiến trúc sẵn sàng mở rộng đấu Online thời gian thực',
        ],
        en: [
          '4 league tiers with escalating trophy & coin rewards',
          'Silky 60fps scoped countdown HUD with zero frame drops',
          'Clean repository architecture ready for live online matchmaking',
        ],
      },
      chips: [
        { text: '🦊 420', cls: 'teal' },
        { text: 'VS', cls: 'accent' },
        { text: '🦉 380', cls: '' },
      ],
      caption: {
        vi: 'Cảm giác đối kháng nghẹt thở giúp bạn nhớ từ nhanh gấp đôi.',
        en: 'Friendly competitive pressure accelerates active vocabulary recall.',
      },
    },
    {
      id: 'wordsearch',
      emoji: '🔍',
      short: { vi: 'Tìm từ 8×8', en: 'Word Search' },
      tag: { vi: 'TOP STORE', en: 'TOP STORE' },
      cefr: 'A1 – B2',
      title: { vi: 'Truy tìm từ ẩn bảng 8×8', en: 'Word Search 8×8 Grid' },
      desc: {
        vi: 'Tìm 5 từ tiếng Anh ẩn theo hàng ngang, dọc, chéo trong ma trận 8×8 dựa trên nghĩa Việt và biểu tượng gợi ý — kéo thả mượt không bị cướp thao tác quay lại.',
        en: 'Hunt 5 hidden English words horizontally, vertically, or diagonally inside an 8×8 grid using visual & meaning clues with smooth edge-safe dragging.',
      },
      points: {
        vi: [
          'Tối ưu 64 ô bằng RepaintBoundary giúp vuốt chọn siêu nhạy',
          'Hỗ trợ cả kéo trượt lẫn chạm ô đầu – ô cuối trên màn nhỏ',
          'Tô sáng đường từ tìm thấy kèm hiệu ứng pháo giấy ăn mừng',
        ],
        en: [
          'Optimized 64-cell board with RepaintBoundary for zero-lag dragging',
          'Supports both drag-across and tap-start-to-end selection',
          'Highlights solved paths with celebratory confetti bursts',
        ],
      },
      chips: [
        { text: 'C A T', cls: 'accent' },
        { text: '8×8 Grid', cls: '' },
        { text: '5/5 Found', cls: 'teal' },
      ],
      caption: {
        vi: 'Luyện khả năng quét mặt chữ tiếng Anh cực kỳ thư giãn.',
        en: 'Trains fast visual pattern recognition for English spelling.',
      },
    },
    {
      id: 'sentence',
      emoji: '✍️',
      short: { vi: 'Điền câu', en: 'Sentences' },
      tag: { vi: 'NGỮ CẢNH', en: 'CONTEXT' },
      cefr: 'A2 – C1',
      title: { vi: 'Điền từ vào câu thực tế', en: 'Sentence Context Builder' },
      desc: {
        vi: 'Học cách dùng từ trong câu giao tiếp chuẩn Duolingo: chọn đúng từ còn thiếu vào chỗ trống và nghe đọc trọn vẹn cả câu tiếng Anh.',
        en: 'Master real-world usage by picking the right word to complete authentic English sentences with full-sentence audio playback.',
      },
      points: {
        vi: [
          'Hiểu rõ ngữ cảnh sử dụng thay vì chỉ nhớ nghĩa đơn lẻ',
          'Nghe phát âm tự động nguyên câu ngay sau khi trả lời đúng',
          'Điểm thưởng theo độ khó CEFR A1 đến C1',
        ],
        en: [
          'Learn how vocabulary works inside natural everyday sentences',
          'Automatic full-sentence TTS pronunciation on every answer',
          'Difficulty-scaled XP & coin progression from A1 to C1',
        ],
      },
      chips: [
        { text: 'An [ apple ] a day...', cls: 'accent' },
        { text: '🔊 Full Audio', cls: 'teal' },
      ],
      caption: {
        vi: 'Ghi nhớ ngữ pháp và cách kết hợp từ tự nhiên mỗi ngày.',
        en: 'Locks collocations and sentence rhythm into long-term memory.',
      },
    },
    {
      id: 'wordle',
      emoji: '🧩',
      short: { vi: 'Wordle', en: 'Daily Wordle' },
      tag: { vi: 'XU HƯỚNG', en: 'DAILY HIT' },
      cefr: 'A2 – C1',
      title: { vi: 'Đoán từ Wordle hàng ngày', en: 'Daily Wordle Challenge' },
      desc: {
        vi: '6 lượt đoán từ bí mật với hệ thống gợi ý màu Xanh / Vàng / Xám chuẩn xác, có cả chế độ Thử thách mỗi ngày và Chơi không giới hạn.',
        en: 'Six attempts to crack the hidden English word using Green/Amber/Slate feedback tiles, available in Daily Challenge and Unlimited modes.',
      },
      points: {
        vi: [
          'Từ bí mật mỗi ngày đồng bộ theo lịch ngày thực tế',
          'Bàn phím ảo hiển thị màu trạng thái từng chữ cái rõ ràng',
          'Kèm gợi ý nghĩa & phát âm khi bạn cần trợ giúp',
        ],
        en: [
          'Deterministic daily puzzle plus unlimited practice mode',
          'Color-coded on-screen keyboard tracks eliminated letters',
          'Optional meaning clue & audio playback when stuck',
        ],
      },
      chips: [
        { text: 'A', cls: 'teal' },
        { text: 'P', cls: 'accent' },
        { text: 'P', cls: 'teal' },
        { text: 'L', cls: '' },
        { text: 'E', cls: 'teal' },
      ],
      caption: {
        vi: 'Thử thách tư duy logic và vốn từ vựng mỗi sáng trong 2 phút.',
        en: 'A crisp 2-minute daily brain workout for English thinkers.',
      },
    },
    {
      id: 'blitz',
      emoji: '⚡',
      short: { vi: '60s Tốc độ', en: '60s Blitz' },
      tag: { vi: 'PHẢN XẠ', en: 'SPEED RUN' },
      cefr: 'A1 – C1',
      title: { vi: 'Chạy đua 60 giây tốc độ', en: '60s Speed Blitz' },
      desc: {
        vi: 'Trả lời nhanh nhất có thể trong 60 giây — giữ chuỗi đúng liên tiếp để nhân điểm combo x3 và cộng thêm +2 giây thưởng thời gian!',
        en: 'Answer as many words as possible in 60 seconds — build streaks for x3 combo multipliers and +2s bonus time boosts!',
      },
      points: {
        vi: [
          'Combo x2 / x3 nhân điểm cực đã khi trả lời chuẩn liên tiếp',
          'Bảng xếp hạng riêng hạng mục 60s Blitz để đua điểm cao',
          'Cập nhật đồng hồ bằng ValueNotifier siêu mượt',
        ],
        en: [
          'Streak multipliers (x2 / x3) & +2s time extensions',
          'Dedicated 60s Blitz leaderboard category to chase high scores',
          'Zero-jank ValueNotifier countdown timer',
        ],
      },
      chips: [
        { text: '⏱️ 60s', cls: '' },
        { text: '🔥 Combo x3', cls: 'accent' },
        { text: '+2s Bonus', cls: 'teal' },
      ],
      caption: {
        vi: 'Rèn tốc độ phản xạ nhận diện từ vựng dưới áp lực thời gian.',
        en: 'Sharpens instant word recognition under fast-paced momentum.',
      },
    },
    {
      id: 'listening',
      emoji: '🎧',
      short: { vi: 'Luyện nghe', en: 'Listening' },
      tag: { vi: 'NGHE HIỂU', en: 'AUDIO QUIZ' },
      cefr: 'A1 – C1',
      title: { vi: 'Luyện nghe phản xạ 3 mạng', en: 'Listening Reflex Quiz' },
      desc: {
        vi: 'Nghe phát âm tiếng Anh chuẩn bản xứ và chọn nhanh nghĩa đúng trong 4 phương án — hỗ trợ nút nghe chậm 0.6x cho người mới.',
        en: 'Hear native English pronunciation and choose the matching meaning across 4 options, complete with a 0.6x slow-playback button.',
      },
      points: {
        vi: [
          'Nút nghe chậm 0.6x giúp phân biệt rõ từng âm tiết',
          'Tùy chỉnh tốc độ đọc toàn hệ thống ngay trong Cài đặt',
          'Thử thách 3 trái tim giữ sự tập trung cao độ',
        ],
        en: [
          'Dedicated 0.6x slow-motion playback for tricky syllables',
          'Global customizable speech rate right in Settings',
          '3-heart survival flow that rewards careful listening',
        ],
      },
      chips: [
        { text: '🔊 Native TTS', cls: '' },
        { text: '🐢 0.6x Slow', cls: 'teal' },
        { text: '❤️❤️❤️', cls: 'accent' },
      ],
      caption: {
        vi: 'Cải thiện rõ rệt kỹ năng nghe hiểu từ vựng mỗi ngày.',
        en: 'Builds confident ear recognition for spoken English.',
      },
    },
    {
      id: 'match',
      emoji: '🃏',
      short: { vi: 'Ghép cặp', en: 'Match Pairs' },
      tag: { vi: 'TRÍ NHỚ', en: 'MEMORY' },
      cefr: 'A1 – B2',
      title: { vi: 'Ghép cặp Anh – Việt siêu tốc', en: 'Rapid Match Pairs' },
      desc: {
        vi: 'Nối nhanh từng thẻ tiếng Anh (kèm loa phát âm) với thẻ nghĩa tiếng Việt & biểu tượng tương ứng qua nhiều đợt thẻ liên hoàn.',
        en: 'Pair English audio cards with their Vietnamese meanings & visual badges across rapid-fire waves.',
      },
      points: {
        vi: [
          'Chạm thẻ tiếng Anh phát âm luôn giúp nhớ âm lẫn nghĩa',
          'Phản hồi màu xanh / rung nhẹ rõ ràng từng lượt ghép',
          'Thưởng tốc độ hoàn thành toàn bộ đợt thẻ',
        ],
        en: [
          'Tapping English cards speaks them aloud for dual-channel memory',
          'Instant visual & haptic confirmation on every match',
          'Speed bonus coins for clearing waves cleanly',
        ],
      },
      chips: [
        { text: '🔊 Apple', cls: '' },
        { text: '⇄', cls: 'accent' },
        { text: '🍎 Quả táo', cls: 'teal' },
      ],
      caption: {
        vi: 'Nhẹ nhàng, trực quan — hoàn hảo để ôn tập nhanh 5 phút.',
        en: 'Tactile and brisk — ideal for 5-minute vocabulary refreshers.',
      },
    },
    {
      id: 'keyword_chain',
      emoji: '🔑',
      short: { vi: 'Chuỗi Từ Khóa', en: 'Keyword Chain' },
      tag: { vi: 'MỚI v1.2.6', en: 'NEW v1.2.6' },
      cefr: 'A1 – C1',
      title: { vi: 'Chuỗi Từ Khóa (Cột Dọc Hoàng Kim)', en: 'Keyword Chain (Vertical Cipher)' },
      desc: {
        vi: 'Giải dải chuỗi nhiều từ vựng hàng ngang xếp lệch nhau để hé lộ từng chữ cái của cột Từ Khóa dọc màu vàng kim — có thể bấm Đoán Từ Khóa sớm để nhận thưởng lớn!',
        en: 'Solve staggered horizontal vocabulary clues intersecting a glowing golden vertical Keyword column — guess the full Keyword early for a massive bonus!',
      },
      points: {
        vi: [
          '3 cấp độ từ 4–8 chữ cái tương ứng 4 đến 8 hàng ngang giao cắt chuẩn xác',
          'Bàn phím QWERTY tích hợp gọn gàng kèm nút Gợi ý từng hàng',
          'Đoán sớm cột Từ Khóa dọc ngay khi đủ dữ kiện để nhận điểm thưởng vượt cấp',
        ],
        en: [
          '3 progressive tiers (4–8 letters) with staggered intersecting horizontal rows',
          'Built-in QWERTY keyboard with instant per-row letter hint support',
          'Early vertical Keyword guess bonus when you crack the hidden column fast',
        ],
      },
      chips: [
        { text: '🔑 Vertical Key', cls: 'accent' },
        { text: '3 Tiers (4–8)', cls: '' },
        { text: '⚡ Early Bonus', cls: 'teal' },
      ],
      caption: {
        vi: 'Tư duy xâu chuỗi từ vựng cực cuốn — càng đoán sớm cột từ khóa càng nhiều thưởng.',
        en: 'Strategic word-chain deduction — crack the vertical column early to win big.',
      },
    },
  ];

  /* ------------------------------------------------------------------------
     3. 13 Royalty-Free & Holiday AI BGM Tracks Data
     ------------------------------------------------------------------------ */
  const TRACKS = [
    {
      id: 'christmas',
      file: 'bgm_christmas.mp3',
      emoji: '🎄',
      title: { vi: 'Giáng Sinh Rộn Ràng', en: 'Jingle Bells Joy' },
      mood: { vi: 'Tiếng chuông Noel vui nhộn (AI)', en: 'Festive holiday bells (AI)' },
    },
    {
      id: 'winter_bell',
      file: 'bgm_winter_bell.mp3',
      emoji: '❄️',
      title: { vi: 'Hộp Nhạc Đêm Noel', en: 'Snowy Music Box' },
      mood: { vi: 'Êm dịu mùa đông giáng sinh (AI)', en: 'Cozy winter chime box (AI)' },
    },
    {
      id: 'tet_spring',
      file: 'bgm_tet_spring.mp3',
      emoji: '🌸',
      title: { vi: 'Tết Xuân Rộn Ràng', en: 'Tết Spring Blossoms' },
      mood: { vi: 'Đàn tranh & sáo trúc AI đón xuân', en: 'AI Vietnamese zither & flute' },
    },
    {
      id: 'new_year',
      file: 'bgm_new_year.mp3',
      emoji: '🎆',
      title: { vi: 'Pháo Hoa Năm Mới', en: 'New Year Celebration' },
      mood: { vi: 'Chuông lễ hội & nhịp đếm ngược (AI)', en: 'AI festive bells & countdown' },
    },
    {
      id: 'mid_autumn',
      file: 'bgm_mid_autumn.mp3',
      emoji: '🏮',
      title: { vi: 'Đêm Trăng Trung Thu', en: 'Mid-Autumn Lanterns' },
      mood: { vi: 'Sáo trúc đêm trăng & đèn hoa đăng', en: 'AI moonlit flute & lantern chimes' },
    },
    {
      id: 'valentine',
      file: 'bgm_valentine.mp3',
      emoji: '💖',
      title: { vi: 'Giai Điệu Valentine', en: 'Valentine Serenade' },
      mood: { vi: 'Piano Rhodes & đàn hạc AI ngọt ngào', en: 'AI warm Rhodes & romantic harp' },
    },
    {
      id: 'halloween',
      file: 'bgm_halloween.mp3',
      emoji: '🎃',
      title: { vi: 'Vũ Điệu Halloween', en: 'Spooky Playful Waltz' },
      mood: { vi: 'Điệu valse clavecin huyền bí (AI)', en: 'AI mischievous harpsichord waltz' },
    },
    {
      id: 'neon_arcade',
      file: 'bgm_neon_arcade.mp3',
      emoji: '🌆',
      title: { vi: 'Synthwave Tương Lai', en: 'Neon Synthwave' },
      mood: { vi: 'Nhạc AI điện tử cực cuốn', en: 'AI retro-future groove' },
    },
    {
      id: 'lofi_cafe',
      file: 'bgm_lofi_cafe.mp3',
      emoji: '☕',
      title: { vi: 'Quán Cà Phê Lo-Fi', en: 'Rainy Café Lo-Fi' },
      mood: { vi: 'Thư giãn tập trung học từ (AI)', en: 'Warm chill study beats (AI)' },
    },
    {
      id: 'sunny',
      file: 'bgm_sunny.mp3',
      emoji: '☀️',
      title: { vi: 'Nắng Sớm Vui Tươi', en: 'Sunny Morning' },
      mood: { vi: 'Tươi sáng đầy năng lượng', en: 'Bright upbeat start' },
    },
    {
      id: 'candy',
      file: 'bgm_candy.mp3',
      emoji: '🍬',
      title: { vi: 'Kẹo Ngọt Nhịp Nhàng', en: 'Candy Pop' },
      mood: { vi: 'Nhí nhảnh & bắt tai', en: 'Playful bouncy synth' },
    },
    {
      id: 'chill',
      file: 'bgm_chill.mp3',
      emoji: '🌙',
      title: { vi: 'Đêm Sao Thư Giãn', en: 'Starlight Chill' },
      mood: { vi: 'Nhẹ nhàng học buổi tối', en: 'Calm evening focus' },
    },
    {
      id: 'quest',
      file: 'bgm_quest.mp3',
      emoji: '⚔️',
      title: { vi: 'Phiêu Lưu Anh Hùng', en: 'Hero Quest' },
      mood: { vi: 'Hào hứng leo Tháp Boss & PK', en: 'Epic Boss Rush & PK vibe' },
    },
  ];

  /* ------------------------------------------------------------------------
     4. Playable Mini-Game in Hero Phone Showcase
     ------------------------------------------------------------------------ */
  const MINI_WORDS = [
    { word: 'CAT', emoji: '🐱', cefr: 'A1', vi: 'Con mèo', en: 'A cute feline pet' },
    { word: 'SUN', emoji: '☀️', cefr: 'A1', vi: 'Mặt trời', en: 'Shines in the daytime sky' },
    { word: 'STAR', emoji: '⭐', cefr: 'A1', vi: 'Ngôi sao', en: 'Twinkles at night' },
    { word: 'BOOK', emoji: '📚', cefr: 'A1', vi: 'Quyển sách', en: 'Pages full of stories' },
  ];

  let miniIndex = 0;
  let miniCoins = 120;
  let miniLetters = [];
  let selectedIndices = [];
  let isDragging = false;
  let pointerPos = null;
  let isSolvedLock = false;
  let audioCtx = null;

  function playChime(freq, duration = 0.14, type = 'sine') {
    try {
      const Ctx = window.AudioContext || window.webkitAudioContext;
      if (!Ctx) return;
      if (!audioCtx) audioCtx = new Ctx();
      if (audioCtx.state === 'suspended') audioCtx.resume();
      const osc = audioCtx.createOscillator();
      const gain = audioCtx.createGain();
      osc.type = type;
      osc.frequency.setValueAtTime(freq, audioCtx.currentTime);
      gain.gain.setValueAtTime(0.08, audioCtx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.001, audioCtx.currentTime + duration);
      osc.connect(gain);
      gain.connect(audioCtx.destination);
      osc.start();
      osc.stop(audioCtx.currentTime + duration);
    } catch (_) {}
  }

  function playVictoryChord() {
    [523.25, 659.25, 783.99, 1046.5].forEach((f, idx) => {
      setTimeout(() => playChime(f, 0.24, 'triangle'), idx * 65);
    });
  }

  function spawnConfetti() {
    const layer = document.getElementById('mini-confetti');
    if (!layer) return;
    layer.replaceChildren();
    const colors = ['#f6c453', '#0a7f71', '#ffffff', '#ff7b72', '#7cc4fa'];
    for (let i = 0; i < 22; i++) {
      const el = document.createElement('span');
      el.className = 'confetti-piece';
      const angle = (Math.PI * 2 * i) / 22 + (Math.random() - 0.5) * 0.3;
      const dist = 65 + Math.random() * 85;
      el.style.left = '50%';
      el.style.top = '48%';
      el.style.backgroundColor = colors[i % colors.length];
      el.style.setProperty('--tx', `${Math.cos(angle) * dist}px`);
      el.style.setProperty('--ty', `${Math.sin(angle) * dist - 20}px`);
      el.style.setProperty('--rot', `${(Math.random() - 0.5) * 420}deg`);
      layer.appendChild(el);
    }
    setTimeout(() => {
      if (layer) layer.replaceChildren();
    }, 950);
  }

  function shuffleLetters(word) {
    const chars = word.split('');
    // Deterministic gentle scramble so it isn't trivially sequential clockwise
    if (chars.length === 3) return [chars[1], chars[2], chars[0]];
    if (chars.length === 4) return [chars[2], chars[0], chars[3], chars[1]];
    return chars;
  }

  function tileCoords(index, total) {
    const cx = 107;
    const cy = 107;
    const radius = 68;
    const angle = -Math.PI / 2 + (2 * Math.PI * index) / total;
    return {
      x: cx + radius * Math.cos(angle),
      y: cy + radius * Math.sin(angle),
    };
  }

  function renderMiniSlots(isCorrect = false) {
    const slotsEl = document.getElementById('mini-slots');
    if (!slotsEl) return;
    const target = MINI_WORDS[miniIndex].word;
    slotsEl.replaceChildren();
    for (let i = 0; i < target.length; i++) {
      const slot = document.createElement('div');
      const letterIdx = selectedIndices[i];
      slot.className = 'mini-slot';
      if (letterIdx !== undefined) {
        slot.textContent = miniLetters[letterIdx];
        slot.classList.add(isCorrect ? 'is-correct' : 'is-filled');
      }
      slotsEl.appendChild(slot);
    }
  }

  function renderWheelPath() {
    const svg = document.getElementById('mini-wheel-svg');
    if (!svg) return;
    svg.replaceChildren();
    if (selectedIndices.length === 0) return;

    const pts = selectedIndices.map((idx) => {
      const p = tileCoords(idx, miniLetters.length);
      return `${p.x.toFixed(1)},${p.y.toFixed(1)}`;
    });
    if (isDragging && pointerPos) {
      pts.push(`${pointerPos.x.toFixed(1)},${pointerPos.y.toFixed(1)}`);
    }
    const polyline = document.createElementNS('http://www.w3.org/2000/svg', 'polyline');
    polyline.setAttribute('points', pts.join(' '));
    polyline.setAttribute('fill', 'none');
    polyline.setAttribute('stroke', 'rgba(246, 196, 83, 0.92)');
    polyline.setAttribute('stroke-width', '7');
    polyline.setAttribute('stroke-linecap', 'round');
    polyline.setAttribute('stroke-linejoin', 'round');
    svg.appendChild(polyline);
  }

  function updateTileHighlights() {
    const wheel = document.getElementById('mini-wheel');
    if (!wheel) return;
    wheel.querySelectorAll('.mini-tile').forEach((btn) => {
      const idx = Number(btn.dataset.index);
      btn.classList.toggle('is-selected', selectedIndices.includes(idx));
    });
  }

  function evaluateMiniWord() {
    const target = MINI_WORDS[miniIndex].word;
    const guess = selectedIndices.map((i) => miniLetters[i]).join('');
    const statusEl = document.getElementById('mini-status');
    if (guess === target) {
      isSolvedLock = true;
      miniCoins += 25;
      const badge = document.getElementById('mini-score-badge');
      if (badge) badge.textContent = `🪙 ${miniCoins}`;
      if (statusEl) statusEl.textContent = I18N[currentLang].mini_status_correct;
      renderMiniSlots(true);
      playVictoryChord();
      spawnConfetti();
      setTimeout(() => {
        miniIndex = (miniIndex + 1) % MINI_WORDS.length;
        isSolvedLock = false;
        loadMiniLevel();
      }, 1150);
    } else if (guess.length >= target.length) {
      if (statusEl) statusEl.textContent = I18N[currentLang].mini_status_wrong;
      playChime(210, 0.2, 'sawtooth');
      setTimeout(() => {
        selectedIndices = [];
        pointerPos = null;
        renderMiniSlots(false);
        renderWheelPath();
        updateTileHighlights();
        if (statusEl) statusEl.textContent = I18N[currentLang].mini_status_ready;
      }, 420);
    }
  }

  function selectTile(idx) {
    if (isSolvedLock || selectedIndices.includes(idx)) return;
    const pentatonic = [440, 493.88, 587.33, 659.25];
    playChime(pentatonic[selectedIndices.length % pentatonic.length], 0.12);
    selectedIndices.push(idx);
    renderMiniSlots(false);
    renderWheelPath();
    updateTileHighlights();
    if (!isDragging && selectedIndices.length === MINI_WORDS[miniIndex].word.length) {
      evaluateMiniWord();
    }
  }

  function loadMiniLevel() {
    const item = MINI_WORDS[miniIndex];
    miniLetters = shuffleLetters(item.word);
    selectedIndices = [];
    pointerPos = null;

    const levelEl = document.getElementById('mini-level-label');
    const emojiEl = document.getElementById('mini-emoji');
    const cefrEl = document.getElementById('mini-cefr');
    const meaningEl = document.getElementById('mini-meaning');
    const statusEl = document.getElementById('mini-status');
    const wheel = document.getElementById('mini-wheel');

    if (levelEl) levelEl.textContent = `Level ${miniIndex + 1}/${MINI_WORDS.length}`;
    if (emojiEl) emojiEl.textContent = item.emoji;
    if (cefrEl) cefrEl.textContent = item.cefr;
    if (meaningEl) meaningEl.textContent = currentLang === 'vi' ? item.vi : item.en;
    if (statusEl) statusEl.textContent = I18N[currentLang].mini_status_ready;

    if (wheel) {
      wheel.querySelectorAll('.mini-tile').forEach((n) => n.remove());
      miniLetters.forEach((ch, idx) => {
        const pos = tileCoords(idx, miniLetters.length);
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'mini-tile';
        btn.dataset.index = String(idx);
        btn.textContent = ch;
        btn.style.left = `${pos.x}px`;
        btn.style.top = `${pos.y}px`;
        btn.setAttribute('aria-label', `Letter ${ch}`);
        wheel.appendChild(btn);
      });
    }
    renderMiniSlots(false);
    renderWheelPath();
  }

  function setupMiniWheelGestures() {
    const wheel = document.getElementById('mini-wheel');
    const resetBtn = document.getElementById('mini-reset-btn');
    if (!wheel) return;

    function hitTile(clientX, clientY, radius = 36) {
      const rect = wheel.getBoundingClientRect();
      const x = clientX - rect.left;
      const y = clientY - rect.top;
      for (let i = 0; i < miniLetters.length; i++) {
        const pos = tileCoords(i, miniLetters.length);
        if (Math.hypot(x - pos.x, y - pos.y) <= radius) {
          return { index: i, x, y };
        }
      }
      return { index: -1, x, y };
    }

    let downTile = -1;
    let dragged = false;
    let downX = 0;
    let downY = 0;
    let activePointerId = null;

    wheel.addEventListener('pointerdown', (e) => {
      if (isSolvedLock) return;
      // Only start a connect gesture when touching directly on a letter tile;
      // touching empty wheel background lets the page scroll naturally.
      const hit = hitTile(e.clientX, e.clientY, 32);
      if (hit.index < 0) return;
      downTile = hit.index;
      downX = e.clientX;
      downY = e.clientY;
      dragged = false;
      isDragging = false;
      activePointerId = e.pointerId;
      try {
        wheel.setPointerCapture?.(e.pointerId);
      } catch (_) {}
    });

    // Guard iOS Safari / Android Chrome from stealing an active letter-tile drag.
    // Never calls preventDefault() unless the gesture started directly on a letter tile.
    wheel.addEventListener(
      'touchmove',
      (e) => {
        if (downTile >= 0 && !isSolvedLock) {
          e.preventDefault();
        }
      },
      { passive: false }
    );

    wheel.addEventListener('pointermove', (e) => {
      if (downTile < 0 || isSolvedLock) return;
      if (activePointerId !== null && e.pointerId !== activePointerId) return;
      const dist = Math.hypot(e.clientX - downX, e.clientY - downY);
      const hit = hitTile(e.clientX, e.clientY, 36);
      if (!dragged && dist > 8) {
        cancelRetractAnim();
        dragged = true;
        isDragging = true;
        selectedIndices = [];
        selectTile(downTile);
      }
      if (!dragged) return;
      pointerPos = { x: hit.x, y: hit.y };
      if (hit.index >= 0) {
        // Allow smooth backtracking onto the previous tile
        if (
          selectedIndices.length >= 2 &&
          selectedIndices[selectedIndices.length - 2] === hit.index
        ) {
          selectedIndices.pop();
          renderMiniSlots(false);
          renderWheelPath();
          updateTileHighlights();
        } else {
          selectTile(hit.index);
        }
      } else {
        renderWheelPath();
      }
    });

    let retractRafId = null;
    function cancelRetractAnim() {
      if (retractRafId !== null) {
        cancelAnimationFrame(retractRafId);
        retractRafId = null;
      }
      if (wheelPathEl) {
        wheelPathEl.style.opacity = '';
        wheelPathEl.style.strokeDasharray = '';
        wheelPathEl.style.strokeDashoffset = '';
      }
    }

    function animateSmoothCancel() {
      cancelRetractAnim();
      const snapshotD = wheelPathEl ? wheelPathEl.getAttribute('d') : '';
      selectedIndices = [];
      pointerPos = null;
      renderMiniSlots(false);
      updateTileHighlights();

      if (!wheelPathEl || !snapshotD || typeof wheelPathEl.getTotalLength !== 'function') {
        renderWheelPath();
        return;
      }

      wheelPathEl.setAttribute('d', snapshotD);
      const totalLen = wheelPathEl.getTotalLength();
      if (totalLen < 2) {
        renderWheelPath();
        return;
      }

      const duration = 220;
      const startTime = performance.now();
      wheelPathEl.style.strokeDasharray = `${totalLen} ${totalLen}`;

      function step(now) {
        const rawT = Math.min(1, (now - startTime) / duration);
        // easeInOutCubic
        const t = rawT < 0.5 ? 4 * rawT * rawT * rawT : 1 - Math.pow(-2 * rawT + 2, 3) / 2;
        wheelPathEl.style.strokeDashoffset = String(totalLen * t);
        wheelPathEl.style.opacity = String(Math.max(0, 1 - t * 0.92));
        if (rawT < 1) {
          retractRafId = requestAnimationFrame(step);
        } else {
          retractRafId = null;
          wheelPathEl.setAttribute('d', '');
          wheelPathEl.style.opacity = '';
          wheelPathEl.style.strokeDasharray = '';
          wheelPathEl.style.strokeDashoffset = '';
        }
      }
      retractRafId = requestAnimationFrame(step);
    }

    function finishPointer(e) {
      if (downTile < 0) return;
      if (
        e &&
        activePointerId !== null &&
        e.pointerId !== undefined &&
        e.pointerId !== activePointerId
      ) {
        return;
      }
      const tapped = downTile;
      downTile = -1;
      activePointerId = null;
      if (dragged) {
        isDragging = false;
        if (selectedIndices.length === MINI_WORDS[miniIndex].word.length) {
          pointerPos = null;
          renderWheelPath();
          evaluateMiniWord();
        } else {
          animateSmoothCancel();
        }
      } else {
        isDragging = false;
        cancelRetractAnim();
        selectTile(tapped);
      }
      dragged = false;
    }

    wheel.addEventListener('pointerup', finishPointer);
    wheel.addEventListener('pointercancel', () => {
      const wasDragging = dragged;
      downTile = -1;
      activePointerId = null;
      dragged = false;
      isDragging = false;
      if (wasDragging && selectedIndices.length < MINI_WORDS[miniIndex].word.length) {
        animateSmoothCancel();
      } else {
        pointerPos = null;
        renderWheelPath();
      }
    });

    resetBtn?.addEventListener('click', () => {
      if (isSolvedLock) return;
      selectedIndices = [];
      pointerPos = null;
      renderMiniSlots(false);
      renderWheelPath();
      updateTileHighlights();
    });
  }

  /* ------------------------------------------------------------------------
     5. 10-Mode Interactive Explorer (WAI-ARIA Tabs + Keyboard Support)
     ------------------------------------------------------------------------ */
  let activeModeId = MODES[0].id;

  function renderModeTabs(focusActive = false) {
    const tabsEl = document.getElementById('modes-tabs');
    if (!tabsEl) return;
    tabsEl.replaceChildren();
    MODES.forEach((m, idx) => {
      const isSelected = m.id === activeModeId;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.id = `mode-tab-${m.id}`;
      btn.className = `mode-tab${isSelected ? ' active' : ''}`;
      btn.setAttribute('role', 'tab');
      btn.setAttribute('aria-selected', String(isSelected));
      btn.setAttribute('aria-controls', 'mode-stage');
      btn.tabIndex = isSelected ? 0 : -1;

      const emojiSpan = document.createElement('span');
      emojiSpan.setAttribute('aria-hidden', 'true');
      emojiSpan.textContent = m.emoji;

      const labelSpan = document.createElement('span');
      labelSpan.textContent = m.short[currentLang];

      btn.append(emojiSpan, labelSpan);

      btn.addEventListener('click', () => {
        activeModeId = m.id;
        renderModeTabs();
        renderModeStage();
      });

      btn.addEventListener('keydown', (e) => {
        let nextIdx = -1;
        if (e.key === 'ArrowRight') nextIdx = (idx + 1) % MODES.length;
        else if (e.key === 'ArrowLeft') nextIdx = (idx - 1 + MODES.length) % MODES.length;
        else if (e.key === 'Home') nextIdx = 0;
        else if (e.key === 'End') nextIdx = MODES.length - 1;
        if (nextIdx >= 0) {
          e.preventDefault();
          activeModeId = MODES[nextIdx].id;
          renderModeTabs(true);
          renderModeStage();
        }
      });

      tabsEl.appendChild(btn);
      if (focusActive && isSelected) {
        btn.focus();
      }
    });
  }

  function renderModeStage() {
    const mode = MODES.find((m) => m.id === activeModeId) || MODES[0];
    const stageEl = document.getElementById('mode-stage');
    const tagEl = document.getElementById('mode-tag');
    const cefrEl = document.getElementById('mode-cefr');
    const titleEl = document.getElementById('mode-title');
    const descEl = document.getElementById('mode-desc');
    const pointsEl = document.getElementById('mode-points');
    const emojiEl = document.getElementById('mode-preview-emoji');
    const visualEl = document.getElementById('mode-preview-visual');
    const captionEl = document.getElementById('mode-preview-caption');

    if (stageEl) stageEl.setAttribute('aria-labelledby', `mode-tab-${mode.id}`);
    if (tagEl) tagEl.textContent = mode.tag[currentLang];
    if (cefrEl) cefrEl.textContent = `CEFR ${mode.cefr}`;
    if (titleEl) titleEl.textContent = mode.title[currentLang];
    if (descEl) descEl.textContent = mode.desc[currentLang];
    if (emojiEl) emojiEl.textContent = mode.emoji;
    if (captionEl) captionEl.textContent = mode.caption[currentLang];

    if (pointsEl) {
      pointsEl.replaceChildren();
      mode.points[currentLang].forEach((pt) => {
        const li = document.createElement('li');
        const check = document.createElement('span');
        check.className = 'mode-check';
        check.setAttribute('aria-hidden', 'true');
        check.textContent = '✓';
        const text = document.createElement('span');
        text.textContent = pt;
        li.append(check, text);
        pointsEl.appendChild(li);
      });
    }
    if (visualEl) {
      visualEl.replaceChildren();
      mode.chips.forEach((c) => {
        const chip = document.createElement('span');
        chip.className = c.cls ? `preview-chip ${c.cls}` : 'preview-chip';
        chip.textContent = c.text;
        visualEl.appendChild(chip);
      });
    }
  }

  /* ------------------------------------------------------------------------
     6. Live 13-Track Soundtrack Audio Player
     ------------------------------------------------------------------------ */
  let activeTrackIndex = 0;
  let audioEl = null;
  let isPlayingAudio = false;
  let triedFallbackForTrack = '';

  function getTrackTitle(track) {
    return track.title[currentLang];
  }

  function updateAudioUi(statusOverride) {
    const track = TRACKS[activeTrackIndex];
    const disc = document.getElementById('track-disc');
    const title = document.getElementById('np-title');
    const mood = document.getElementById('np-mood');
    const wave = document.getElementById('waveform');
    const btnLabel = document.getElementById('audio-play-label');
    const status = document.getElementById('audio-status');

    if (disc) {
      disc.textContent = track.emoji;
      disc.classList.toggle('is-playing', isPlayingAudio);
    }
    if (title) title.textContent = getTrackTitle(track);
    if (mood) mood.textContent = track.mood[currentLang];
    if (wave) wave.classList.toggle('is-playing', isPlayingAudio);
    if (btnLabel) {
      btnLabel.textContent = isPlayingAudio
        ? I18N[currentLang].music_pause
        : I18N[currentLang].music_play;
    }
    if (status) {
      status.textContent =
        statusOverride ||
        (isPlayingAudio
          ? I18N[currentLang].music_playing
          : I18N[currentLang].music_ready);
    }
  }

  function playTrackAt(index, autoPlay = true) {
    activeTrackIndex = index;
    const track = TRACKS[activeTrackIndex];
    if (!audioEl) {
      audioEl = new Audio();
      audioEl.loop = true;
      audioEl.volume = 0.55;
      audioEl.addEventListener('error', () => {
        const current = TRACKS[activeTrackIndex];
        if (!current) return;
        if (triedFallbackForTrack !== current.file) {
          triedFallbackForTrack = current.file;
          audioEl.src = AUDIO_BASE_ABS + current.file;
          audioEl
            .play()
            .then(() => {
              isPlayingAudio = true;
              updateAudioUi();
              renderTrackGrid();
            })
            .catch(() => {
              isPlayingAudio = false;
              updateAudioUi(I18N[currentLang].music_error);
              renderTrackGrid();
            });
        } else {
          isPlayingAudio = false;
          updateAudioUi(I18N[currentLang].music_error);
          renderTrackGrid();
        }
      });
    }

    const desiredSrc = AUDIO_BASE_REL + track.file;
    if (!audioEl.src.endsWith(track.file)) {
      triedFallbackForTrack = '';
      audioEl.src = desiredSrc;
    }

    if (autoPlay) {
      const status = document.getElementById('audio-status');
      if (status) status.textContent = I18N[currentLang].music_loading;
      audioEl
        .play()
        .then(() => {
          isPlayingAudio = true;
          updateAudioUi();
          renderTrackGrid();
        })
        .catch(() => {
          isPlayingAudio = false;
          updateAudioUi();
          renderTrackGrid();
        });
    } else {
      updateAudioUi();
      renderTrackGrid();
    }
  }

  function renderTrackGrid() {
    const grid = document.getElementById('tracks-grid');
    if (!grid) return;
    grid.replaceChildren();
    TRACKS.forEach((track, idx) => {
      const isActive = idx === activeTrackIndex;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = `track-btn${isActive ? ' active' : ''}`;
      btn.setAttribute('aria-pressed', String(isActive && isPlayingAudio));

      const emojiSpan = document.createElement('span');
      emojiSpan.className = 'track-btn-emoji';
      emojiSpan.setAttribute('aria-hidden', 'true');
      emojiSpan.textContent = track.emoji;

      const infoSpan = document.createElement('span');
      infoSpan.className = 'track-btn-info';

      const nameSpan = document.createElement('span');
      nameSpan.className = 'track-btn-name';
      nameSpan.textContent = getTrackTitle(track);

      const subSpan = document.createElement('span');
      subSpan.className = 'track-btn-sub';
      subSpan.textContent = track.mood[currentLang];

      infoSpan.append(nameSpan, subSpan);
      btn.append(emojiSpan, infoSpan);

      btn.addEventListener('click', () => {
        if (idx === activeTrackIndex && isPlayingAudio) {
          audioEl?.pause();
          isPlayingAudio = false;
          updateAudioUi();
          renderTrackGrid();
        } else {
          playTrackAt(idx, true);
        }
      });
      grid.appendChild(btn);
    });
  }

  /* ------------------------------------------------------------------------
     7. Language Switch, Liquid Glass Toggle, Tilt, Scroll & Toast
     ------------------------------------------------------------------------ */
  function applyLanguage(lang) {
    currentLang = lang;
    document.documentElement.lang = lang;

    document.querySelectorAll('[data-i18n]').forEach((el) => {
      const key = el.getAttribute('data-i18n');
      if (I18N[lang] && I18N[lang][key]) {
        el.textContent = I18N[lang][key];
      }
    });

    const viBtn = document.getElementById('lang-vi');
    const enBtn = document.getElementById('lang-en');
    viBtn?.classList.toggle('active', lang === 'vi');
    enBtn?.classList.toggle('active', lang === 'en');
    viBtn?.setAttribute('aria-pressed', String(lang === 'vi'));
    enBtn?.setAttribute('aria-pressed', String(lang === 'en'));

    // Refresh dynamic widgets
    const item = MINI_WORDS[miniIndex];
    const meaningEl = document.getElementById('mini-meaning');
    if (meaningEl) meaningEl.textContent = lang === 'vi' ? item.vi : item.en;

    renderModeTabs();
    renderModeStage();
    updateAudioUi();
    renderTrackGrid();
  }

  let toastTimer = null;
  function showToast(msg) {
    const toast = document.getElementById('toast');
    if (!toast) return;
    toast.textContent = msg;
    toast.classList.add('is-visible');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toast.classList.remove('is-visible'), 2600);
  }

  function setupInteractions() {
    // Sticky header glass transition on scroll
    const header = document.getElementById('site-header');
    function onScroll() {
      header?.classList.toggle('is-scrolled', window.scrollY > 24);
    }
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();

    // Language switcher
    document.getElementById('lang-vi')?.addEventListener('click', () => applyLanguage('vi'));
    document.getElementById('lang-en')?.addEventListener('click', () => applyLanguage('en'));

    // Live Liquid Glass ON/OFF toggle on hero phone showcase
    const glassBtn = document.getElementById('liquid-glass-toggle');
    const glassPill = document.getElementById('liquid-glass-pill');
    const phone = document.getElementById('phone-showcase');
    let glassEnabled = true;

    glassBtn?.addEventListener('click', () => {
      glassEnabled = !glassEnabled;
      glassBtn.setAttribute('aria-pressed', String(glassEnabled));
      glassPill?.classList.toggle('is-on', glassEnabled);
      phone?.classList.toggle('classic-mode', !glassEnabled);
    });

    // Subtle 3D mouse tilt on desktop hero phone showcase
    if (phone && window.matchMedia('(pointer: fine)').matches) {
      phone.addEventListener('mousemove', (e) => {
        const rect = phone.getBoundingClientRect();
        const nx = (e.clientX - rect.left) / rect.width - 0.5;
        const ny = (e.clientY - rect.top) / rect.height - 0.5;
        phone.style.transform = `rotateY(${nx * 8}deg) rotateX(${-ny * 8}deg)`;
      });
      phone.addEventListener('mouseleave', () => {
        phone.style.transform = 'rotateY(0deg) rotateX(0deg)';
      });
    }

    // Audio play/pause button
    document.getElementById('audio-play-btn')?.addEventListener('click', () => {
      if (isPlayingAudio) {
        audioEl?.pause();
        isPlayingAudio = false;
        updateAudioUi();
        renderTrackGrid();
      } else {
        playTrackAt(activeTrackIndex, true);
      }
    });

    // Copy Web Demo link button
    document.getElementById('copy-demo-link-btn')?.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(WEB_DEMO_URL);
        showToast(I18N[currentLang].toast_copied);
      } catch (_) {
        showToast(WEB_DEMO_URL);
      }
    });

    // Scroll reveal choreography
    const revealEls = document.querySelectorAll('.reveal');
    if ('IntersectionObserver' in window) {
      const observer = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting) {
              entry.target.classList.add('is-visible');
              observer.unobserve(entry.target);
            }
          });
        },
        { threshold: 0.14 }
      );
      revealEls.forEach((el) => observer.observe(el));
    } else {
      revealEls.forEach((el) => el.classList.add('is-visible'));
    }
  }

  /* ------------------------------------------------------------------------
     8. Lightweight Seasonal & Holiday Hero Canvas (Auto by Calendar Date)
     ------------------------------------------------------------------------ */
  function detectHolidaySeason() {
    const now = new Date();
    const m = now.getMonth() + 1;
    const d = now.getDate();
    if (m === 12 && d <= 26) return 'christmas';
    if ((m === 12 && d >= 27) || (m === 1 && d <= 10)) return 'newYear';
    if (m === 2 && d >= 10 && d <= 16) return 'valentine';
    if ((m === 1 && d >= 15) || m === 2) return 'lunarNewYear';
    if (m === 9 || (m === 10 && d <= 5)) return 'midAutumn';
    if ((m === 10 && d >= 20) || (m === 11 && d <= 2)) return 'halloween';
    return 'christmas';
  }

  function setupHolidayCanvas() {
    const canvas = document.getElementById('holiday-canvas');
    if (!canvas) return;
    if (window.matchMedia?.('(prefers-reduced-motion: reduce)').matches) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const season = detectHolidaySeason();
    const count = window.innerWidth < 768 ? 22 : 38;
    const particles = Array.from({ length: count }, (_, i) => ({
      x: Math.random(),
      y: Math.random(),
      r: 2.2 + Math.random() * 4.2,
      speed: 0.00045 + Math.random() * 0.0009,
      sway: 0.0003 + Math.random() * 0.0007,
      phase: Math.random() * Math.PI * 2,
      variant: i % 3,
    }));

    function resize() {
      const rect = canvas.getBoundingClientRect();
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      canvas.width = Math.max(1, Math.floor(rect.width * dpr));
      canvas.height = Math.max(1, Math.floor(rect.height * dpr));
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    }
    resize();
    window.addEventListener('resize', resize, { passive: true });

    let isHeroVisible = true;
    let rafId = null;

    function tick(ts) {
      rafId = null;
      if (document.hidden || !isHeroVisible) return;
      const frame = ts * 0.001;
      const w = canvas.clientWidth || 1;
      const h = canvas.clientHeight || 1;
      ctx.clearRect(0, 0, w, h);

      for (const p of particles) {
        const goesUp = season === 'midAutumn' || season === 'valentine';
        p.y = goesUp ? p.y - p.speed : p.y + p.speed;
        if (p.y > 1.06) {
          p.y = -0.05;
          p.x = Math.random();
        } else if (p.y < -0.06) {
          p.y = 1.05;
          p.x = Math.random();
        }
        p.x += Math.sin(frame * 1.1 + p.phase) * p.sway;
        if (p.x > 1.04) p.x = -0.03;
        if (p.x < -0.04) p.x = 1.03;

        const cx = p.x * w;
        const cy = p.y * h;
        const twinkle = 0.45 + 0.55 * (0.5 + 0.5 * Math.sin(frame * 2.2 + p.phase));

        ctx.save();
        if (season === 'christmas') {
          ctx.fillStyle = `rgba(255, 255, 255, ${(0.22 * twinkle).toFixed(3)})`;
          ctx.beginPath();
          ctx.arc(cx, cy, p.r * 1.45, 0, Math.PI * 2);
          ctx.fill();
          ctx.fillStyle =
            p.variant === 0
              ? `rgba(246, 196, 83, ${(0.72 * twinkle).toFixed(3)})`
              : `rgba(255, 255, 255, ${(0.82 * twinkle).toFixed(3)})`;
          ctx.beginPath();
          ctx.arc(cx, cy, p.r * 0.62, 0, Math.PI * 2);
          ctx.fill();
        } else if (season === 'lunarNewYear') {
          ctx.fillStyle =
            p.variant === 0
              ? `rgba(250, 204, 21, ${(0.78 * twinkle).toFixed(3)})`
              : `rgba(255, 133, 179, ${(0.75 * twinkle).toFixed(3)})`;
          ctx.translate(cx, cy);
          ctx.rotate(frame + p.phase);
          ctx.beginPath();
          ctx.ellipse(0, 0, p.r * 1.15, p.r * 0.62, 0, 0, Math.PI * 2);
          ctx.fill();
        } else if (season === 'midAutumn') {
          ctx.fillStyle = `rgba(255, 183, 77, ${(0.26 * twinkle).toFixed(3)})`;
          ctx.beginPath();
          ctx.arc(cx, cy, p.r * 2.1, 0, Math.PI * 2);
          ctx.fill();
          ctx.fillStyle = `rgba(255, 232, 163, ${(0.85 * twinkle).toFixed(3)})`;
          ctx.fillRect(cx - p.r * 0.65, cy - p.r * 0.85, p.r * 1.3, p.r * 1.7);
        } else {
          ctx.fillStyle = `rgba(246, 196, 83, ${(0.78 * twinkle).toFixed(3)})`;
          ctx.beginPath();
          ctx.arc(cx, cy, p.r * 0.72, 0, Math.PI * 2);
          ctx.fill();
        }
        ctx.restore();
      }
      rafId = requestAnimationFrame(tick);
    }

    function ensureLoop() {
      if (!document.hidden && isHeroVisible && rafId === null) {
        rafId = requestAnimationFrame(tick);
      }
    }

    document.addEventListener('visibilitychange', ensureLoop);
    if ('IntersectionObserver' in window) {
      const heroObserver = new IntersectionObserver(
        (entries) => {
          isHeroVisible = entries.some((e) => e.isIntersecting);
          ensureLoop();
        },
        { threshold: 0.02 }
      );
      heroObserver.observe(canvas);
    }
    ensureLoop();
  }

  // Boot everything cleanly on DOM ready
  document.addEventListener('DOMContentLoaded', () => {
    setupInteractions();
    setupMiniWheelGestures();
    loadMiniLevel();
    renderModeTabs();
    renderModeStage();
    updateAudioUi();
    renderTrackGrid();
    setupHolidayCanvas();
  });
})();
