import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Web Speech API implementation using browser-native SpeechRecognition /
/// webkitSpeechRecognition (works in Chrome, Edge, Safari on mobile & desktop).
class SpeechRecognitionService {
  JSObject? _recognition;
  bool _isListening = false;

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
          try {
            final results = event.getProperty<JSObject>('results'.toJS);
            final length =
                (results.getProperty<JSNumber>('length'.toJS)).toDartInt;
            if (length <= 0) return;
            final lastResult = results.getProperty<JSObject>((length - 1).toJS);
            final isFinal =
                (lastResult.getProperty<JSBoolean>('isFinal'.toJS)).toDart;
            final firstAlt = lastResult.getProperty<JSObject>(0.toJS);
            final transcript =
                (firstAlt.getProperty<JSString>('transcript'.toJS)).toDart;
            onResult(transcript, isFinal);
          } catch (_) {}
        }).toJS,
      );

      rec.setProperty(
        'onerror'.toJS,
        ((JSObject event) {
          _isListening = false;
          String code = 'unknown';
          try {
            code = (event.getProperty<JSString>('error'.toJS)).toDart;
          } catch (_) {}
          onError(code);
        }).toJS,
      );

      rec.setProperty(
        'onend'.toJS,
        (() {
          _isListening = false;
          onDone();
        }).toJS,
      );

      rec.callMethod('start'.toJS);
    } catch (_) {
      _isListening = false;
      onError('start-failed');
      onDone();
    }
  }

  void stop() {
    if (_recognition != null) {
      try {
        _recognition!.callMethod('stop'.toJS);
      } catch (_) {}
      _recognition = null;
    }
    _isListening = false;
  }

  void dispose() => stop();
}
