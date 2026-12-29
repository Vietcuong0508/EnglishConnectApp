# English Connect

Interactive bilingual (VI / EN) English vocabulary, listening, pronunciation, and word-puzzle game built with **Flutter** for **Web (PWA)**, **Android**, and **iOS**.

- **Live Web App**: https://vietcuong0508.github.io/EnglishConnectApp/
- **Product Landing Page**: https://vietcuong0508.github.io/EnglishConnectApp/landing/
- **Privacy Policy & Terms**: https://vietcuong0508.github.io/EnglishConnectApp/landing/privacy.html
- **Latest Android ARM64 APK**: https://vietcuong0508.github.io/EnglishConnectApp/downloads/EnglishConnect-v1.2.6-arm64.apk

## Features

- **11 Game Modes**: Classic Word Connect, 60s Speed Blitz, Listening Quiz, Daily Wordle, Match Pairs, PK Arena (Bot AI 1v1), *What is this?* Voice Pronunciation, Word Search (`8×8` / `9×9` / `10×10` with multi-axis crossing overlaps & decoys), **Keyword Chain (`Chuỗi Từ Khóa`)**, Sentence Builder, and Boss Rush Tower.
- **480 CEFR-Graded Words (A1–C1)** across 16 built-in topics + **Custom Topics** with encrypted HTTPS dictionary & IPA suggestions.
- **Visual & Audio Craft**: 7-layer optical **Liquid Glass UI** (toggleable ON/OFF), 11 themes (including 6 seasonal holiday packs), 13 built-in royalty-free BGM tracks, and **custom-colored animated Spotlight Walkthroughs** across all 11 modes.
- **Local-First Privacy**: Progress, settings, and custom vocabulary are stored locally on-device with zero cross-app tracking.

## Local Development

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test --reporter expanded
flutter run -d chrome
```

### Optional Build-Time Environment Variables (`--dart-define`)

| Flag | Purpose |
|---|---|
| `TRANSLATE_API_URL` | Optional HTTPS proxy URL (e.g. deployed `functions/index.js`) |
| `TRANSLATE_API_TOKEN` | Optional `X-Api-Key` sent **only** to `TRANSLATE_API_URL` |
| `MYMEMORY_EMAIL` | Optional contact email for higher MyMemory rate limits |

## Store Release Checklist (Phase 1 Ready)

### 1. Android (Google Play Store `.aab`)

1. Generate an upload keystore (never commit `.jks` or `android/key.properties`):
   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Copy `android/key.properties.example` to `android/key.properties` and fill in your credentials.
3. Build a strictly release-signed Play Store bundle (fails fast if `android/key.properties` is missing):
   ```bash
   flutter build appbundle --release -PrequireReleaseSigning=true
   ```
4. Upload `build/app/outputs/bundle/release/app-release.aab` to Google Play Console (Closed Testing track first).

### 2. iOS (Apple App Store / TestFlight)

- `ios/Runner/Info.plist` includes `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription` for native `speech_to_text`.
- `ios/Runner/PrivacyInfo.xcprivacy` declares `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`) and `NSPrivacyAccessedAPICategoryFileTimestamp` (`C617.1`).
- Build archive on macOS: `flutter build ipa --release`.

### 3. Monetization & Crash Reporting Adapters

- **IAP & Ads Feature Flags**: Both `MonetizationService.defaultAdsEnabled` and `MonetizationService.defaultStoreBillingEnabled` default to `false` so Store builds stay 100% compliant with Google Play & Apple Guideline 3.1.1 until real `in_app_purchase` / RevenueCat and AdMob adapters are attached. Enabling `storeBillingEnabled` automatically reveals the IAP catalog and the Apple-required **Restore Purchases** button.
- **Error Reporting**: `ErrorReportingService.instance.install()` captures `FlutterError.onError`, `PlatformDispatcher.instance.onError`, and provides a release fallback `ErrorWidget`. Plug Firebase Crashlytics or Sentry into `ErrorReportingService.instance.adapter`.

## Rollback Procedure

- **Web / Landing (`gh-pages`)**: Revert the last deployment commit on `gh-pages` and push (`git revert <sha> && git push origin gh-pages`) — takes `< 2 minutes`.
- **Android / iOS Store**: Halt staged rollout in Play Console / App Store Connect and promote the previous known-good release build.
