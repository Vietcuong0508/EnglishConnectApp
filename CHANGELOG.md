# Changelog — English Connect

All notable features, UI upgrades, audio additions, performance improvements, and bug fixes are documented here.

## [v1.2.6] — 2026-12-29 (11-Mode Custom Spotlight Tours, Keyword Chain & Multi-Axis Word Search Overlaps)

### 🪄 Custom-Colored Animated Spotlight Tours (All 11 Modes)
- **11-Mode Non-Colliding Hue Palette (`ModeSpotlightTheme`)**: Assigned every single game mode its own distinct `accentColor` & `haloColor` spaced evenly across the 360° hue wheel (minimum circular hue separation ≥ 18°), synced with `GameModesScreen` and `ModeGuideSheet` to eliminate all color collisions.
- **Upgraded Luminous `CoachMarkOverlay`**: Added per-step / per-overlay `accentColor` & `haloColor` driving the dual-layer luminous aura, pulsing cutout ring, directional arrow, gradient tooltip header bar, and CTA button.
- **10 Bespoke 60fps Animated Mini-Demos + Auto-Launch & 1-Tap Replay**: Added `ModeSpotlightLauncher`, `ModeSpotlightMixin`, and 10 `RepaintBoundary` animated mini-demos (plus `AnimatedWordConnectDemo` for Classic), auto-launching once on first visit per mode (persisted in `GameSettingsService`, resettable from Settings) and replayable anytime via the `?` guide sheet.

### 🔑 New Mode: Keyword Chain (`Chuỗi Từ Khóa`) & Word Search Multi-Axis Crossing Overlaps
- **Keyword Chain (`KeywordChainScreen` / `KeywordChainGenerator` / `/keyword-chain`)**: Added the 11th game mode — staggered horizontal vocabulary rows intersecting a highlighted golden vertical **Keyword Column** across 3 tiers (Easy 4–5, Medium 6, Hard 7–8 letters), with per-row hints, early vertical Keyword guessing bonus, and 1-tap jump from Word Search & Game Modes.
- **Multi-Axis Crossing Word Search**: Upgraded `WordSearchGenerator` to actively score cross-axis intersections (horizontal, vertical, diagonal overlaps sharing letters) with balanced word lengths and translucent hollow-stroked crossing capsules so intersecting words remain crystal-clear.

### ✨ UI & Web Rendering Polish
- **Splash & Status Bar Polish**: Fixed off-center `SplashScreen` layout and light/dark `SystemUiOverlayStyle` status bar contrast across dark gradient Splash/Onboarding and pastel game screens.
- **Tofu-Free Web Chrome & Smooth Image Loading**: Replaced raw emoji UI chrome in `ScreenLoadingView` & `HomeScreen` HUD with bundled app icon and Material vector icons, pre-warmed Web CanvasKit `Noto Color Emoji` glyphs, and added smooth fade-in vector placeholders to `WordVisualCard` (87/87 automated tests passing).

---

## [v1.2.5] — 2026-12-29 (Phase 1 — Store Release Readiness)

### 🚀 Store Compliance, Native Speech, Crash Reporting & CI/CD
- **IAP & Store Policy Safety Gate (`MonetizationService` / `ShopScreen`)**: Added `MonetizationService.defaultStoreBillingEnabled = false` so real-money IAP cards are safely hidden and demo unlocks are blocked until Google Play Billing / StoreKit is attached; added Apple Guideline 3.1.1 **Restore Purchases** button (`restorePurchases()`) automatically shown once Store Billing is enabled.
- **Native Android & iOS Voice Recognition (`speech_to_text`)**: Implemented [`speech_recognition_io.dart`](lib/core/services/speech_recognition_io.dart) with monotonic session guards for real microphone pronunciation evaluation on Android/iOS (`What is this?` mode), plus Android `RECORD_AUDIO` + `RecognitionService` query intent and iOS `NSMicrophoneUsageDescription` / `NSSpeechRecognitionUsageDescription`.
- **Privacy Policy, Terms & iOS Privacy Manifest**: Added public bilingual [`landing/privacy.html`](landing/privacy.html) linked from the Landing Page footer, offline-capable in-app `PrivacyPolicySheet` in `SettingsScreen`, and Apple-required `ios/Runner/PrivacyInfo.xcprivacy` (`UserDefaults` `CA92.1` & `FileTimestamp` `C617.1`).
- **Global Error Boundary & Observability (`ErrorReportingService`)**: Wired `FlutterError.onError`, `PlatformDispatcher.instance.onError`, bounded 50-entry error ring buffer, pluggable Crashlytics/Sentry `ErrorReporterAdapter`, and branded release `ErrorWidget` fallback in `main.dart`.
- **Strict Play Store Release Signing & CI/CD**: Added `-PrequireReleaseSigning=true` fast-fail guard in `android/app/build.gradle.kts`, safe `android/key.properties.example` template, GitHub Actions CI (`.github/workflows/ci.yml`), and full production `README.md` with `.aab` signing and rollback runbooks.
- **App Store & Play Store Review Polish**: Updated iOS Bundle Identifier to `com.tvc.englishConnect` (removing `com.example.*`), registered `PrivacyInfo.xcprivacy` in Xcode `project.pbxproj` Resources build phase, raised iOS deployment target & `AppFrameworkInfo.plist` to `14.0`, added `ITSAppUsesNonExemptEncryption=false`, removed third-party `"TikTok"` trademark references across all locales/UI/Landing Page, added `com.csdcorp.speech_to_text` R8/ProGuard keep rules, and generated 5-density Android Adaptive Icons (`mipmap-anydpi-v26`).

---

## [v1.2.4] — 2026-12-24 (Full-Stack Security Hardening, 60fps GPU/Audio Tuning, WCAG 2.2 AA & Asset Slimming)

### 🛡️ Security, Persistence & Cross-Platform Correctness
- **Cloud Functions (`functions/index.js`)**: Enabled `trust proxy` (`1`) with proxy-aware `req.ip` to close `X-Forwarded-For` rate-limit spoofing, moved rate limiting ahead of `X-Api-Key` verification, and changed CORS to fail closed when `ALLOWED_ORIGINS` is unset.
- **Minification-Safe Theme Persistence (`ThemeColors` / `ThemeManager`)**: Added explicit stable `ThemeColors.id` keys (with legacy class-name migration) instead of `runtimeType.toString()`, preventing saved themes from resetting on minified Flutter Web (`dart2js`) and obfuscated Android builds.
- **Cross-Platform Daily Wordle Parity (`wordle_logic.dart`)**: Replaced the `2654435761` multiplier (which overflowed JS `Number.MAX_SAFE_INTEGER`) with `(daySeed * 48271) % 2147483647` so Web and Android/iOS pick the exact same Daily Wordle word.
- **WordLookup, Storage & Economy Hardening**: Fixed double URL encoding in `WordLookupService.fetchPronunciation`, parsed `TopicModel`/`UserWordModel` entries defensively so one corrupt record never wipes valid topics, serialized atomic IO writes with unique temp files, prevented custom topics from shadowing built-in topics, added rewarded-ad concurrency lock & SKU/PRO re-grant validation in `MonetizationService`, clamped loaded stats & fixed PRO XP return value in `PlayerStatsService`, and supported multi-word custom targets in `PronunciationEvaluator`.
- **Lifecycle, Async & Gameplay Fixes**: Fixed post-dispose `ConfettiController` / `_pulseController` / `TextEditingController` / dangling `Timer` bugs across `ListeningQuizScreen`, `SpeakPictureScreen`, `BossRushScreen`, `SentenceBuilderScreen`, `MatchPairsScreen`, `WordSearchScreen`, `SpeedBlitzScreen`, `AddWordPopup`, and `AddTopicPopup`; migrated deprecated `Radio` widgets to `RadioGroup<int>` in `PkArenaScreen`; fixed `WordSearchGenerator` 3–7 letter starvation, `GameScreen` suggest-popup geometry & 9+ letter double-shrinking, and `SmoothSheetShell` child-state remounting.
- **Word Search (`Truy tìm từ`) Ergonomic & Challenge Overhaul**: Added 3 progressive board tiers (**8×8 Easy**, **9×9 Medium default**, **10×10 Hard**) with **all 8 directions including reversed words**, letter intersections, and **false-start decoy fillers**; removed free unlimited clue spoilers in favor of a limited hint quota (`2` / `1` with 4s beacon), hidden letter counts on Hard (`10×10`), live `⏱` timer (`ValueNotifier`) & accuracy `🔥` combo bonus XP; paired with an eager `_BoardDragGestureRecognizer` (zero scroll hijacking), 8-way compass angle snapping (`WordSearchGenerator.snappedLineCells`), layered `CustomPainter` highlighter capsules, fixed-height live letter preview, and `grab`/`grabbing` desktop cursors.

### ⚡ 60fps Performance, Audio Mixing & Asset Slimming
- **GPU & Web FPS**: Moved `HolidayEffectOverlay` above glass controls on `HomeScreen` and switched it to `CustomPainter(repaint: _controller)`, disabled per-frame `BackdropFilter` on the continuously-scaled Play orb and inside scrolling `ListView`s (`ShopScreen`, `ProfileScreen`), replaced `Path.combine` with `PathFillType.evenOdd` and cached the tooltip card in `CoachMarkOverlay`, and reduced Web `_OpticalLiquidGlassBoxPainter` shadow passes from 3 to 1.
- **Audio & Web Speech Reliability**: Serialized `BackgroundMusicService.syncWithSettings()` with a generation token and memoized player init, configured non-stealing `AudioContext` in `SoundEffectsService` (reused by `GameViewModel`), and guarded Web Speech callbacks with monotonic session IDs and `abort()` on dispose.
- **Leaner Bundle & Dependencies**: Removed 8 unused packages (`cupertino_icons`, `connectivity_plus`, `motion_tab_bar` + transitives), 12 dead `assets/data/*.json` files (61 KB), and 13 dead Dart files; compressed Landing hero artwork from **563 KB → 61 KB WebP (-89%) / 98 KB JPEG (-83%)** and navbar icon from **281 KB → 24 KB (-91%)**.

### ♿ Accessibility (WCAG 2.2 AA), Android & Landing Page Polish
- **Theme Contrast & A11y**: Fixed unreadable AppBar and pastel CTA button contrast when Liquid Glass is toggled OFF, added missing tooltips & `Semantics` labels across game screens/popups, enlarged close buttons to ≥ 44dp, and switched `WordSuggestField` from `RichText` to `Text.rich`.
- **Web & Android**: Removed `maximum-scale=1.0, user-scalable=no` from `web/index.html` (WCAG SC 1.4.4), added `prefers-reduced-motion` and `strict-origin-when-cross-origin`; synced `android/app/build.gradle.kts` version defaults to `pubspec.yaml` and added Android 11+ `TTS_SERVICE` query intent in `AndroidManifest.xml`.
- **Landing Page (`landing/`)**: Fixed stale `track` closure in the audio fallback listener, replaced `innerHTML` with safe DOM APIs, completed WAI-ARIA Tabs keyboard navigation (`ArrowLeft/Right/Home/End`), added skip-to-content link, fixed `--gold-600` & `.btn-teal` WCAG AA contrast, and paused the hero holiday canvas when scrolled out of view.

---

## [v1.2.3] — 2026-12-24 (7-Layer Optical 3D Liquid Glass Engine)

### 💎 True Optical Depth Liquid Glass (`LiquidGlassSurface`)
- Re-engineered `LiquidGlassSurface` and `LiquidGlassSurface.decoration(...)` (`_OpticalLiquidGlassDecoration`) from flat translucent color-mix into a **7-layer optical Liquid Glass engine** inspired by iOS 26 / visionOS:
  1. **Multi-depth elevation shadows & caustic under-glow**: tight contact shadow + deep atmospheric elevation shadow + tinted refracted light spill underneath.
  2. **Vibrance-boosted backdrop refraction** (`ImageFilter.compose`): pairs clamped Gaussian blur (`TileMode.clamp`) with a subtle saturation & luminance boost matrix so refracted scenes stay jewel-like and crystal clear rather than muddy gray.
  3. **Crystal body & Fresnel perimeter absorption**: clearer optical core with subtle edge/bottom thickness shading (auto-adapting to Light Crystal Glass and Dark Obsidian Smoked Glass for dark themes).
  4. **Curved Liquid Meniscus Specular Dome & Lower Caustic Bounce**: sculpted convex upper reflection across pills/cards/docks plus a curved crescent catchlight & droplet sparkle on circular orbs (Play, Music, Settings).
  5. **Recessed Inner Bevel Shadow**: tinted inner thickness groove creating physical ~3mm glass wall depth.
  6. **Crisp Inner Top-Left Specular Lip**: bright directional bevel catchlight.
  7. **Anisotropic Prismatic Dispersion Rim**: `SweepGradient` directional perimeter rim with bright top-left specular peak, cool ice-cyan & lavender chromatic dispersion shoulders, shadow contrast edge, and warm bottom-right caustic exit bounce.
- Upgraded `SwipeableGlassDock` active indicator into a floating convex optical Liquid Lens pill, upgraded Landing Page `.phone-showcase` glass optics (`saturate(148%)`, curved specular dome & inner bevels), and allowed the Settings holiday sync button label to wrap cleanly on 360px–390px screens.

---

## [v1.2.2] — 2026-12-23 (Holiday AI Soundtracks & 6 Seasonal Color Themes)

### 🎶 5 New Multi-Instrument Holiday AI Soundtracks (13 Built-In Tracks Total)
- Synthesized and bundled 5 seamless-looping polyphonic AI-composed MP3 soundtracks under `assets/sounds/` (~180 KB each):
  - `bgm_tet_spring.mp3` (`🌸 Tết Xuân Rộn Ràng` — Vietnamese pentatonic đàn tranh & sáo trúc bamboo flute)
  - `bgm_new_year.mp3` (`🎆 Pháo Hoa Năm Mới` — celebratory chime bells & countdown synth energy)
  - `bgm_mid_autumn.mp3` (`🏮 Đêm Trăng Trung Thu` — moonlit bamboo flute & glowing kalimba chimes)
  - `bgm_valentine.mp3` (`💖 Giai Điệu Valentine` — warm electric Rhodes piano & acoustic harp)
  - `bgm_halloween.mp3` (`🎃 Vũ Điệu Halloween` — playful D-minor harpsichord & celesta waltz)
- Added `isAiComposed`, `holiday` metadata, and `BackgroundMusicService.recommendedTrackIdForHoliday(...)` plus crisp `AI` badges in `MusicPickerSheet` and live preview playback for all 13 tracks on the Product Landing Page.

### 🎨 6 Seasonal Holiday Color Themes & 1-Tap Holiday Pack Sync
- Added 6 bespoke `ThemeColors` palettes (`ChristmasTheme`, `LunarNewYearTheme`, `NewYearTheme`, `ValentineTheme`, `MidAutumnTheme`, `HalloweenTheme`) with unique seasonal radial gradients, high-contrast typography, and `ThemeManager.themeForHoliday(...)` persistence (11 total themes).
- Redesigned `SettingsScreen`'s Theme Picker into a frosted Liquid Glass `SmoothSheetShell` separating Holiday Themes & Classic Themes, and added a 1-tap **"✨ Sync Matching Holiday Theme & AI Music"** button in Settings to apply matching Theme + Particle Effects + AI Soundtrack simultaneously.

---

## [v1.2.1] — 2026-12-23 (Home Rive Animation Fix, Seasonal Holiday Effects & Landing Drag-Connect)

### 🎬 Restored Home Screen Big Ben Animated Background
- **Root Cause**: Passing `onInit` to `RiveAnimation` in `rive: ^0.13.20` causes Rive to skip auto-attaching the default timeline animation controller (`artboard.animations.first.name`), leaving the Home Big Ben stage frozen; additionally, transient preload failures previously set `HomeBackgroundPreloader._unavailable = true` permanently.
- **Fix**: Explicitly attach and manage a `SimpleAnimation` controller inside `HomeScreen._handleRiveInit(Artboard)` (synced with `RouteAware` `didPushNext`/`didPopNext` and cleanly disposed), call `RiveFile.initialize()` before `RiveFile.asset`, and keep headless-test disablement isolated from runtime retries.

### 🎄 60fps Seasonal & Holiday Effects Engine (`HolidayEffectOverlay`)
- Added `HolidayEffectMode` (`auto`, `christmas`, `lunarNewYear`, `newYear`, `valentine`, `midAutumn`, `halloween`, `off`) with automatic calendar-based activation (Christmas snow & twinkling fairy-light garland in Dec, New Year fireworks, Tết peach/apricot blossoms, Valentine hearts, Mid-Autumn sky lanterns, Halloween embers & bats).
- Mounted GPU-friendly single-`CustomPainter` `HolidayEffectOverlay` on `HomeScreen` and `SplashScreen` (auto-pausing off-route) plus an interactive selector card in `SettingsScreen` (`GameSettingsService.holidayEffectMode`), and a matching seasonal canvas overlay on the Landing Page hero.

### 👆 Landing Page Mini-Game: Smooth Scroll + Full Drag-to-Connect
- Scoped `touch-action: none` strictly to the circular `.mini-tile` letter buttons while keeping `touch-action: pan-y` on `.phone-showcase` and `.mini-wheel`.
- Restored real-time touch & mouse drag-to-connect (with glowing golden SVG connector line, backtracking to the previous tile, and tap-to-select) whenever starting on a letter tile, while swiping anywhere outside a tile scrolls the page effortlessly.

---

## [v1.2.0] — 2026-12-23 (480 CEFR Words, Studio AI Flashcards, Viral "What is this called?" & Landing Scroll Fix)

### 🔥 Viral TikTok Mode — "What is this called?"
- Rebranded the voice pronunciation mode across `SpeakPictureScreen`, `GameModesScreen`, `ModeGuideSheet`, `OnboardingScreen`, and both VI/EN locales into the viral TikTok **"What is this called?"** speaking trend (`🔥 TREND TIKTOK` badge, spoken `"What is this called?"` / `"It is called ...!"` TTS prompts, and natural phrase scoring like `"It's called an apple"`).
- Prioritized words with studio AI flashcard illustrations at the start of every `SpeakPictureScreen` session so learners immediately see vivid, meaning-accurate imagery.

### 🎨 Meaning-Accurate AI Flashcard Illustrations (`assets/images/words/`)
- Generated and optimized 11 compact (`384×384`, ~186 KB total) studio 3D AI flashcard illustrations closely matching exact word meanings (`apple`, `avocado`, `pineapple`, `durian`, `submarine`, `helicopter`, `compass`, `volcano`, `dolphin`, `flamingo`, `chameleon`).
- Upgraded `WordVisual` / `WordVisualHelper` (`assetPath`, `hasExactVisual`, `hasAiIllustration`) and `WordVisualCard` to render crisp rounded AI artwork with graceful emoji fallback, and sharpened ambiguous emoji cues across all topics.

### 📚 Expanded Curated CEFR Vocabulary (300 → 480 Unique Words across 16 Topics)
- Expanded `BuiltInVocabulary` with 6 new everyday & CEFR A1–C1 topics (**Nature**, **Home**, **School**, **Health**, **Sports**, **Clothes**), each containing 10 Easy (A1–A2), 10 Medium (B1–B2), and 10 Hard (C1) entries with natural Vietnamese meanings, IPA, and authentic English example sentences — **480 unique words** with **480/480 explicit visual mappings** (0 fallbacks, 0 duplicates).

### 🌐 Product Landing Page UX & Copy Polish (`landing/`)
- **Fixed Mobile Scroll Lock**: Changed `.phone-showcase` and `.mini-wheel` from `touch-action: none` to `touch-action: pan-y` and skipped pointer capture on touch inputs so vertical page scrolling over the interactive mini-game preview works effortlessly while preserving tap-to-connect on mobile and click-drag on desktop.
- **Honest Web Copy**: Removed `"Demo"` labels from all Web CTAs/navigation/footer links (VI + EN) and added clear, transparent notes comparing the Web version against the native Android App (blur intensity, haptics, mic/TTS browser dependency, offline play).

---

## [v1.1.5] — 2026-12-23 (Third-Party In-App Browser URL & Route Overlap Fix)

### 🛡️ Fixed Messenger / Zalo In-App Browser Launch Overlap
- **Root Cause**: Third-party apps (Messenger, Zalo, Facebook, Telegram) append tracking query parameters such as `?fbclid=...` or `?zarsrc=...` to links. Flutter Web's default initial route generator split `/?fbclid=...` into two stacked routes (`/` → `SplashScreen` + `/?fbclid=...` → `default: HomeScreen`), causing `HomeScreen`'s `CoachMarkOverlay` to appear ahead of `SplashScreen` and overlap `OnboardingScreen`!
- **3-Layer Fix**:
  - Added `AppRouter.normalizeRoutePath(...)` stripping query parameters/fragments and `AppRouter.onGenerateInitialRoutes(...)` (wired into `MaterialApp`) always returning a **single** root `SplashScreen` route for root/query/unknown cold-start links.
  - Guarded `SplashScreen._goNext()`, `HomeScreen._scheduleHomeTourIfNeeded()`, and `GameScreen._maybeScheduleGameTour()` with strict `ModalRoute.of(context)?.isCurrent` checks and switched root transitions (`Splash -> Onboarding -> Home`) to `pushNamedAndRemoveUntil(..., (_) => false)`.
  - Added 2 new automated regression tests reproducing Messenger `/?fbclid=...` & Zalo `/?zarsrc=...` cold launches (54/54 tests passing, 0 analyzer errors/warnings).

---

## [v1.1.4] — 2026-12-23 (Zero Home White Flash & Smooth Popup Loading Curtains)

### 🎬 Home Background Preloading (Zero White Flash)
- **Preloaded Big Ben Rive Animation (`HomeBackgroundPreloader`)**:
  - Preloads and caches `assets/animations/big_ben_english.riv` in memory during `SplashScreen` (with a bounded grace wait before entering Home) so `HomeScreen` renders via `RiveAnimation.direct(...)` on frame 0 with zero async decode flash.
  - Added a themed gradient backdrop underneath Rive (`Scaffold.backgroundColor` + `theme.backgroundGradient`) plus an opaque `ScreenLoadingView` ready curtain on `HomeScreen` that lifts smoothly only after Rive initializes & paints its first frame.

### 🪟 Smooth Popup Loading Curtains (`SmoothSheetShell`)
- **Zero-Hitch Modal Bottom Sheets**:
  - Added `SmoothSheetShell` wrapping `MusicPickerSheet.show`, `ModeGuideSheet.show`, `ModeGuideSheet.showAllModes`, and `ReleaseNotesSheet.show`.
  - During the bottom-sheet slide-up animation, renders a lightweight compact Loading Card at 60fps (complete with top-right `✕` Close button and tap-outside dismissal); once slid up, pre-renders the real frosted glass sheet invisibly for 2 painted GPU frames + Web settle window before fading out the loading cover cleanly.
- Verified with automated widget tests covering `SmoothSheetShell` loading phase, all 3 `MusicPickerSheet` close paths, and `SmoothRouteShell` readiness handshakes (52/52 tests passing, 0 analyzer errors/warnings).

---

## [v1.1.3] — 2026-12-23 (Post-Load Curtain & Web GPU Smoothness Fix)

### ⚡ Zero-Stutter Web & Post-Load Curtain Dismissal
- **True 3-Phase Pre-Render & Async Readiness Handshake (`SmoothRouteShell` + `RouteReadinessScope`)**:
  - Replaced simultaneous `AnimatedSwitcher` mounting with a `Stack` curtain: the destination screen now mounts, finishes all async word-pool / topic / leaderboard loading (automatically tracked by inner `ScreenLoadingView` readiness holds), AND paints 2 settled GPU frames + Web shader settle invisibly **behind** the opaque Loading Screen before `AnimatedOpacity` smoothly lifts the curtain.
  - Eliminates first-frame WebGL/CanvasKit shader-compilation stutter and double-loading flickers when entering new screens.
- **Flutter Web Liquid Glass GPU Tuning (`LiquidGlassSurface`)**:
  - Capped `BackdropFilter` blur sigma to `6.5` on `kIsWeb` (preserving full `14–18` blur on native Android/iOS) to cut CanvasKit WebGL blur work by ~75% while maintaining crisp frosted translucent Liquid Glass aesthetics.
- Added automated async readiness handshake widget test verifying the loading curtain stays opaque (`opacity == 1.0`) until async destination loading completes (52/52 tests passing, 0 analyzer errors/warnings).

---

## [v1.1.2] — 2026-12-23 (Smooth Loading Screens & Easy Popup Dismissal)

### 🚀 Zero-Jank Screen Transitions & Loading Screens
- **Dedicated Lightweight Loading Screen (`ScreenLoadingView`)**:
  - Replaced all raw `CircularProgressIndicator` loading placeholders across all 11 async screens (Classic Word Connect, Speed Blitz, Listening Quiz, Daily Wordle, Match Pairs, Speak & Picture, Word Search 8×8, Sentence Builder, Boss Rush, Leaderboard, and Topics) with a cohesive themed Loading Screen featuring each mode's emblem, smooth progress bar, and bilingual study tips (zero expensive `BackdropFilter` blurs during loading).
- **Deferred Route Mounting (`SmoothRouteShell` in `AppRouter`)**:
  - All pushed routes now animate smoothly at 60fps showing `ScreenLoadingView`, and lazily mount heavy Liquid Glass / game widgets only after the route push transition completes, then smoothly cross-fade (`AnimatedSwitcher`) into the fully loaded screen.
  - Pre-warmed local topics silently during `SplashScreen` for instant entry.

### 🎵 Music Picker & Modal Popup Usability Fix
- **1-Tap Close Controls on `MusicPickerSheet`**:
  - Added a clear circular **Close (`✕`)** button in the top-right header AND a full-width **Close / Done** button at the bottom of the Music Picker popup so players no longer have to rely on swiping down.
- **Tap-Outside-to-Dismiss Fix across All Modal Bottom Sheets**:
  - Replaced full-height `Center` wrappers with shrink-wrapped `Align(alignment: Alignment.bottomCenter, heightFactor: 1.0)` in `MusicPickerSheet`, `ModeGuideSheet` (plus top-right `✕`), and `ReleaseNotesSheet` so tapping anywhere on the dimmed backdrop immediately closes the popup.
- Added 2 new automated widget tests covering all 3 dismissal paths on `360px` phones and `SmoothRouteShell` transition timing (51/51 tests passing, 0 analyzer errors/warnings).

---

## [v1.1.1] — 2026-12-23 (Interactive Spotlight Tour & Live Play Demos)

### 🪄 Interactive New-User Coach-Mark Walkthrough
- **Live Spotlight Cutout Engine (`CoachMarkOverlay`)**:
  - Smoothly glides a glowing gold halo spotlight (`Rect.lerp` + `PathOperation.difference`) from one live UI control to the next with a bouncing directional arrow, step counter (`1/5`), Back / Next / Skip controls, tap-on-spotlight-to-advance, and smart above/below Liquid Glass tooltip placement.
- **First-Time Home Walkthrough (5 Steps)**:
  - Automatically guides new players through **Play**, **Explore (10 Game Modes)**, **Profile HUD (Level / Coins / Streak)**, **Background Music Switcher**, and the **Swipeable Bottom Dock**.
- **First-Time Classic Word Connect Walkthrough (3 Steps)**:
  - Highlights the **Meaning & Associative Visual Card**, the **Circular Letter Wheel**, and the **Shuffle / Reveal Hint / Pronounce Action Bar**.
- **Live Animated Gameplay Mini-Demos**:
  - `AnimatedWordConnectDemo`: looping animated golden stroke + moving `👆` pointer demonstrating connecting `C → A → T` to spell `CAT ✓` (shown inside both the Game spotlight tour and Classic `ModeGuideSheet`).
  - `AnimatedSwipeDockDemo`: looping animated miniature Liquid Glass dock + moving `👆` pointer demonstrating finger-glide tab switching.
- **Replay Anytime & Compact-Phone Polish**:
  - Added persisted completion flags (`hasSeenHomeTour`, `hasSeenGameTour`) and a **"Hướng dẫn động (Spotlight)" / "Interactive Spotlight Tour"** replay option in `SettingsScreen` and inside Classic `ModeGuideSheet`.
  - Fixed `ModeGuideSheet` max-height clamping (`86%` viewport) so longer guides scroll cleanly on compact `360px` phones.
  - Added 3 new automated unit & widget tests (49/49 tests passing, 0 analyzer errors/warnings).

---

## [v1.1.0] — 2026-12-23 (Holiday Liquid Glass Update)

### ✨ UI & Visual Experience
- **App-Wide Liquid Glass UI** (toggleable ON/OFF in Settings):
  - Global theme-level frosted glass styling (`createThemeFrom(liquidGlass: ...)`) + reusable `LiquidGlassSurface` & `LiquidGlassSurface.decoration(...)`.
  - Applied cohesively across **all screens & modals**: HomeScreen, SplashScreen, OnboardingScreen, SettingsScreen, GameModesScreen, TopicScreen, ProfileScreen, LeaderboardScreen, ShopScreen, Classic GameScreen, all 9 trending/special game modes, `CustomPopup`, `CustomButton`, `ModeGuideSheet`, `MusicPickerSheet`, and `ReleaseNotesSheet`.
- **Streamlined Home Screen & Swipeable Bottom Dock**:
  - Replaced cluttered Home mode pills with a calm 3-zone layout and concise **`Khám phá` / `Explore`** button (removed mode count clutter).
  - Added interactive **`SwipeableGlassDock`** supporting smooth horizontal finger-glide swiping across tabs with a luminous Liquid Lens indicator and subtle haptic clicks.
- **Standard Branding, Icons, Splash & Onboarding**:
  - Standardized app display name to **English Connect** across Web/PWA, Android, iOS, macOS, Linux, Windows, and locales.
  - Designed custom **Big Ben + E–C word-tile** icon set exported for every platform (`assets/icons/app_icon.png`, Web/PWA incl. maskable icons, Android mipmaps, iOS AppIcon/LaunchImage, macOS, Windows ICO).
  - Added 3-layer **Splash Screen** (instant HTML/CSS preloader, animated Flutter `SplashScreen`, native Android/iOS launch screens) and interactive 3-step **First-Time Onboarding** (`OnboardingScreen`) with VI/EN toggle and quick avatar/nickname setup.
- **In-App Update Notes (`ReleaseNotesSheet`)**:
  - Added bilingual "Update Notes / Ghi chú cập nhật" modal accessible right from Settings.

### 🎵 Background Music & Monetization Readiness
- **8 Built-in Royalty-Free BGM Tracks** (`BackgroundMusicService` + `MusicPickerSheet`):
  - 🎄 **Jingle Bells Joy** (*Giáng Sinh Rộn Ràng*)
  - ❄️ **Snowy Music Box** (*Hộp Nhạc Đêm Noel*)
  - ☀️ **Sunny Morning** (*Nắng Sớm Vui Tươi*)
  - 🍬 **Candy Pop** (*Kẹo Ngọt Nhịp Nhàng*)
  - 🌆 **Neon Synthwave** (*Synthwave Tương Lai*)
  - ☕ **Rainy Café Lo-Fi** (*Quán Cà Phê Lo-Fi*)
  - 🌙 **Starlight Chill** (*Đêm Sao Thư Giãn*)
  - ⚔️ **Hero Quest** (*Phiêu Lưu Anh Hùng*)
  - 1-tap switcher from Home & Settings, volume slider, app lifecycle auto-pause, Web autoplay first-tap recovery, and auto-pause during voice pronunciation recording.
- **Ads Feature Flag (`MonetizationService.defaultAdsEnabled = false`)**:
  - Cleanly hides all banner ad placeholders, Rewarded Ad cards, and Remove Ads cards until a real AdMob / Unity Ads SDK adapter is enabled.

### ⚡ Performance & Bug Fixes
- **Fixed Home Root Swipe-Back Bug**: Changed root route to `/`, wrapped root screens in `PopScope(canPop: false)`, replaced heavy `CupertinoPageRoute` with lightweight `MaterialPageRoute` + `FadeUpwardsPageTransitionsBuilder`, and added mobile CSS `overscroll-behavior: none` so dragging in word games never triggers accidental back navigation.
- **Fixed Web Link Preview (`app_name` & Stale Favicon)**: Fixed `MaterialApp.title` & `Strings.appName` returning literal `'English Connect'` (never raw key `app_name`), added cache-busting query versions and Open Graph social preview meta tags.
- **60 FPS & Memory Optimizations**:
  - Paused Home Rive animation & play pulse when navigated away (`RouteAware` + `TickerMode`).
  - Replaced 10Hz/1Hz full-screen `setState` timers with scoped `ValueNotifier` builders across PK Arena, Boss Rush, Speed Blitz, and Match Pairs.
  - Replaced 64 `AnimatedContainer`s in Word Search 8×8 with `Container` + `RepaintBoundary` and deduplicated drag pointer updates.
  - Unified 10 per-screen `AudioPlayer`s into a single lazy `SoundEffectsService` singleton and cached Leaderboard futures.
- **Compact Phone (360px) Overflow & Edge-Case Fixes**:
  - Fixed all RenderFlex layout overflows on 360px phones across Shop, Leaderboard, Profile, Match Pairs, Word Search, Speak Picture, and Onboarding screens.
  - Added double-tap navigation/purchase/evaluation guards and interrupted-drag cleanup (`onPointerCancel`).
- **Android Build Modernization**:
  - Upgraded Android Gradle setup (Gradle 9.5 / AGP 9.3.1 / Kotlin 2.4.20 / Java 17) and added R8/ProGuard keep rules (`android/app/proguard-rules.pro`) for release APKs.

---

## [v1.0.0] — Initial Feature Release
- 10 game modes (Classic Word Connect, 60s Speed Blitz, Listening Quiz, Daily Wordle, Match Pairs, PK Arena 1v1, What is this? Pronunciation, Word Search 8×8, Sentence Builder, Boss Rush Tower).
- 300+ CEFR-graded vocabulary words (A1–C1) across 10 built-in topics with associative visual imagery & bilingual How-to-Play guides.
- Multi-category Leaderboard (4 tabs), Profile stats & achievements, Store & Coins economy, and free dictionary lookup.
