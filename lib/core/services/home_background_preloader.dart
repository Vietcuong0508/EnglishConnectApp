import 'package:rive/rive.dart' show RiveFile;

/// Preloads and caches the Home screen's Big Ben Rive animation in memory
/// during [SplashScreen] so [HomeScreen] renders on frame 0 without any
/// white flash or async decoding hitch.
class HomeBackgroundPreloader {
  HomeBackgroundPreloader._();

  static const String assetPath = 'assets/animations/big_ben_english.riv';

  static RiveFile? _cachedFile;
  static Future<RiveFile?>? _inFlight;
  static bool _disabledForTest = false;

  static RiveFile? get cachedFile => _cachedFile;

  /// True only when explicitly disabled in headless `flutter_tester` widget tests
  /// where native Rive FFI symbols are absent.
  static bool get isUnavailable => _disabledForTest;

  /// Marks Rive unavailable in headless widget tests where native FFI symbols are absent.
  static void markUnavailableForTest() {
    _disabledForTest = true;
    _cachedFile = null;
    _inFlight = null;
  }

  /// Idempotently loads and parses the Home Rive asset once.
  static Future<RiveFile?> preload() {
    if (_cachedFile != null) {
      return Future<RiveFile?>.value(_cachedFile);
    }
    if (_disabledForTest) {
      return Future<RiveFile?>.value(null);
    }
    return _inFlight ??= _loadInternal();
  }

  static Future<RiveFile?> _loadInternal() async {
    try {
      await RiveFile.initialize();
      final file = await RiveFile.asset(assetPath);
      _cachedFile = file;
      return file;
    } catch (_) {
      // Do not permanently disable Rive on transient preload failures;
      // HomeScreen can still fall back to RiveAnimation.asset.
      return null;
    } finally {
      _inFlight = null;
    }
  }
}
