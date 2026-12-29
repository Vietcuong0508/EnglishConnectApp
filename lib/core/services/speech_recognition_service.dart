export 'speech_recognition_stub.dart'
    if (dart.library.js_interop) 'speech_recognition_web.dart'
    if (dart.library.io) 'speech_recognition_io.dart';
