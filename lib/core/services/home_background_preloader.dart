import 'package:rive/rive.dart' show RiveFile;

/// Preloads and caches the Home screen's Big Ben Rive animation in memory
/// during [SplashScreen] so [HomeScreen] renders on frame 0 without any
/// white flash or async decoding hitch.
class HomeBackgroundPreloader {
  HomeBackgroundPreloader._();

  static const String assetPath = 'assets/animations/big_ben_english.riv';

  static RiveFile? _cachedFile;
  static Future<RiveFile?>? _inFlight;
  static bool _unavailable = false;

  static RiveFile? get cachedFile => _cachedFile;

  /// True when the current runtime cannot load Rive native/FFI libraries
  /// (e.g. headless `flutter_tester` on Linux), allowing [HomeScreen] to
  /// gracefully show its themed gradient backdrop without unhandled FFI errors.
  static bool get isUnavailable => _unavailable;

  /// Marks Rive unavailable in headless widget tests where native FFI symbols are absent.
  static void markUnavailableForTest() {
    _unavailable = true;
    _cachedFile = null;
    _inFlight = null;
  }

  /// Idempotently loads and parses the Home Rive asset once.
  static Future<RiveFile?> preload() {
    if (_cachedFile != null) {
      return Future<RiveFile?>.value(_cachedFile);
    }
    if (_unavailable) {
      return Future<RiveFile?>.value(null);
    }
    return _inFlight ??= _loadInternal();
  }

  static Future<RiveFile?> _loadInternal() async {
    try {
      final file = await RiveFile.asset(assetPath);
      _cachedFile = file;
      return file;
    } catch (_) {
      _unavailable = true;
      return null;
    } finally {
      _inFlight = null;
    }
  }
}
