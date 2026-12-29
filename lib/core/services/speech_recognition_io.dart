import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Native Android / iOS / macOS / Windows Speech-to-Text wrapper backed by
/// `speech_to_text`, with monotonic session guards and safe graceful fallback
/// on headless test VMs or devices without speech recognition engines.
class SpeechRecognitionService {
  final SpeechToText _engine = SpeechToText();

  bool _initialized = false;
  bool _available = false;
  bool _listening = false;
  bool _disposed = false;
  int _sessionId = 0;

  void Function(String errorCode)? _activeOnError;
  void Function()? _activeOnDone;

  /// Returns `true` on native platforms supported by `speech_to_text`.
  /// Returns `false` on Linux / headless test environments so automated tests
  /// and unsupported desktops seamlessly use the built-in Practice fallback.
  bool get isSupported {
    try {
      return Platform.isAndroid ||
          Platform.isIOS ||
          Platform.isMacOS ||
          Platform.isWindows;
    } catch (_) {
      return false;
    }
  }

  bool get isListening => _listening;

  Future<void> startListening({
    required void Function(String transcript, bool isFinal) onResult,
    required void Function(String errorCode) onError,
    required void Function() onDone,
    String lang = 'en-US',
  }) async {
    if (_disposed || !isSupported) {
      onError('not-supported');
      onDone();
      return;
    }

    final session = ++_sessionId;
    _activeOnError = onError;
    _activeOnDone = onDone;

    try {
      if (!_initialized) {
        _available = await _engine.initialize(
          onError: (err) {
            if (_disposed || !_listening) return;
            _listening = false;
            _activeOnError?.call(err.errorMsg);
            _activeOnDone?.call();
          },
          onStatus: (status) {
            if (_disposed || !_listening) return;
            if (status == 'done' || status == 'notListening') {
              _listening = false;
              _activeOnDone?.call();
            }
          },
        );
        _initialized = true;
      }

      if (_disposed || session != _sessionId) return;
      if (!_available) {
        _listening = false;
        onError('not-available');
        onDone();
        return;
      }

      _listening = true;
      await _engine.listen(
        localeId: lang.replaceAll('-', '_'),
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (result) {
          if (_disposed || session != _sessionId) return;
          final text = result.recognizedWords.trim();
          if (text.isNotEmpty) {
            onResult(text, result.finalResult);
          }
        },
      );
    } catch (e) {
      debugPrint('Native SpeechRecognition error: $e');
      if (_disposed || session != _sessionId) return;
      _listening = false;
      onError('start-failed');
      onDone();
    }
  }

  void stop() {
    _sessionId++;
    _listening = false;
    _activeOnError = null;
    _activeOnDone = null;
    if (_initialized) {
      _engine.stop().catchError((_) {});
    }
  }

  void dispose() {
    _disposed = true;
    _sessionId++;
    _listening = false;
    _activeOnError = null;
    _activeOnDone = null;
    if (_initialized) {
      _engine.cancel().catchError((_) {});
    }
  }
}
