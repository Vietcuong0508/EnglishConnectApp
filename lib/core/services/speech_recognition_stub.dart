/// Fallback stub for VM tests & platforms without browser Web Speech API.
/// The Speaking screen seamlessly offers interactive Practice / Tap-to-Pronounce fallback.
class SpeechRecognitionService {
  bool get isSupported => false;
  bool get isListening => false;

  Future<void> startListening({
    required void Function(String transcript, bool isFinal) onResult,
    required void Function(String errorCode) onError,
    required void Function() onDone,
    String lang = 'en-US',
  }) async {
    onError('not-supported');
    onDone();
  }

  void stop() {}
  void dispose() {}
}
