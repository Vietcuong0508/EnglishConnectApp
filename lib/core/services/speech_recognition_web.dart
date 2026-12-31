import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Web Speech API implementation using browser-native SpeechRecognition /
/// webkitSpeechRecognition (works in Chrome, Edge, Safari on mobile & desktop).
class SpeechRecognitionService {
  JSObject? _recognition;
  bool _isListening = false;
  int _sessionId = 0;

  bool get isSupported {
    try {
      return globalContext.has('SpeechRecognition') ||
          globalContext.has('webkitSpeechRecognition');
    } catch (_) {
      return false;
    }
  }

  bool get isListening => _isListening;

  Future<void> startListening({
    required void Function(String transcript, bool isFinal) onResult,
    required void Function(String errorCode) onError,
    required void Function() onDone,
    String lang = 'en-US',
  }) async {
    stop();
    if (!isSupported) {
      onError('not-supported');
      onDone();
      return;
    }

    final int session = ++_sessionId;
    try {
      final ctor =
          globalContext.has('SpeechRecognition')
              ? globalContext.getProperty<JSFunction>('SpeechRecognition'.toJS)
              : globalContext.getProperty<JSFunction>(
                'webkitSpeechRecognition'.toJS,
              );

      final rec = ctor.callAsConstructor<JSObject>();
      _recognition = rec;
      _isListening = true;

      rec.setProperty('lang'.toJS, lang.toJS);
      rec.setProperty('interimResults'.toJS, true.toJS);
      rec.setProperty('continuous'.toJS, false.toJS);
      rec.setProperty('maxAlternatives'.toJS, 3.toJS);

      rec.setProperty(
        'onresult'.toJS,
        ((JSObject event) {
          if (session != _sessionId) return;
          try {
            final results = event.getProperty<JSObject?>('results'.toJS);
            if (results == null) return;
            final lengthNum = results.getProperty<JSNumber?>('length'.toJS);
            final length = lengthNum?.toDartInt ?? 0;
            if (length <= 0) return;
            final lastResult = results.getProperty<JSObject?>((length - 1).toJS);
            if (lastResult == null) return;
            final altLen =
                lastResult.getProperty<JSNumber?>('length'.toJS)?.toDartInt ?? 0;
            if (altLen <= 0) return;
            final isFinal =
                lastResult.getProperty<JSBoolean?>('isFinal'.toJS)?.toDart ??
                false;
            final firstAlt = lastResult.getProperty<JSObject?>(0.toJS);
            final transcript =
                firstAlt?.getProperty<JSString?>('transcript'.toJS)?.toDart;
            if (transcript != null && transcript.isNotEmpty) {
              onResult(transcript, isFinal);
            }
          } catch (_) {}
        }).toJS,
      );

      rec.setProperty(
        'onerror'.toJS,
        ((JSObject event) {
          if (session != _sessionId) return;
          _isListening = false;
          String code = 'unknown';
          try {
            code =
                event.getProperty<JSString?>('error'.toJS)?.toDart ?? 'unknown';
          } catch (_) {}
          onError(code);
        }).toJS,
      );

      rec.setProperty(
        'onend'.toJS,
        (() {
          if (session != _sessionId) return;
          _isListening = false;
          _recognition = null;
          onDone();
        }).toJS,
      );

      rec.callMethod('start'.toJS);
    } catch (_) {
      if (session != _sessionId) return;
      _isListening = false;
      _recognition = null;
      onError('start-failed');
      onDone();
    }
  }

  void _teardown({required bool abort}) {
    _sessionId++;
    final rec = _recognition;
    _recognition = null;
    _isListening = false;
    if (rec != null) {
      try {
        rec.setProperty('onresult'.toJS, null);
        rec.setProperty('onerror'.toJS, null);
        rec.setProperty('onend'.toJS, null);
      } catch (_) {}
      try {
        rec.callMethod((abort ? 'abort' : 'stop').toJS);
      } catch (_) {}
    }
  }

  void stop() => _teardown(abort: false);

  void dispose() => _teardown(abort: true);
}
