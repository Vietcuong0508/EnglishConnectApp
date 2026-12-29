import 'dart:collection';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Snapshot of a captured non-PII runtime error for diagnostics / crash reporting.
class CapturedErrorEntry {
  final DateTime timestamp;
  final String message;
  final String? context;
  final bool fatal;

  const CapturedErrorEntry({
    required this.timestamp,
    required this.message,
    this.context,
    this.fatal = false,
  });
}

/// Pluggable backend adapter for Firebase Crashlytics, Sentry, or Bugsnag.
abstract class ErrorReporterAdapter {
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    String? context,
    bool fatal = false,
  });
}

/// Default local adapter that logs errors in debug mode without leaking data.
class ConsoleErrorReporterAdapter implements ErrorReporterAdapter {
  @override
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    String? context,
    bool fatal = false,
  }) {
    if (kDebugMode) {
      debugPrint(
        '[ErrorReporting${fatal ? ' FATAL' : ''}]'
        '${context != null ? ' ($context)' : ''}: $error',
      );
    }
  }
}

/// Global error boundary & crash-reporting facade for production readiness.
///
/// Call [install] once in `main()` before `runApp(...)` to capture Flutter
/// framework errors, uncaught async platform errors, and show a graceful
/// release fallback UI instead of the default red/gray crash widget.
class ErrorReportingService {
  ErrorReportingService._internal();
  static final ErrorReportingService instance =
      ErrorReportingService._internal();

  static const int maxBufferedErrors = 50;

  ErrorReporterAdapter adapter = ConsoleErrorReporterAdapter();
  final ListQueue<CapturedErrorEntry> _buffer = ListQueue<CapturedErrorEntry>();
  bool _installed = false;

  List<CapturedErrorEntry> get recentErrors =>
      List<CapturedErrorEntry>.unmodifiable(_buffer);

  bool get isInstalled => _installed;

  /// Installs global Flutter + PlatformDispatcher error handlers and a safe
  /// release ErrorWidget fallback. Safe to call multiple times (idempotent).
  void install() {
    if (_installed) return;
    _installed = true;

    final previousFlutterOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      recordError(
        details.exception,
        details.stack,
        context: details.context?.toDescription() ?? 'flutter_framework',
        fatal: false,
      );
      if (kDebugMode && previousFlutterOnError != null) {
        previousFlutterOnError(details);
      }
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      recordError(error, stack, context: 'platform_dispatcher', fatal: true);
      return true;
    };

    if (kReleaseMode) {
      ErrorWidget.builder = (FlutterErrorDetails details) {
        return const Material(
          color: Color(0xFF0A2458),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: Colors.amberAccent,
                    size: 44,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Something went wrong',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Please go back or restart English Connect.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ),
        );
      };
    }
  }

  /// Records a sanitized error entry in the bounded ring buffer and forwards it
  /// to [adapter], isolating any failure inside the reporter itself.
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    String? context,
    bool fatal = false,
  }) {
    final sanitizedMessage = error.toString().trim();
    final clippedMessage =
        sanitizedMessage.length > 300
            ? '${sanitizedMessage.substring(0, 300)}...'
            : sanitizedMessage;

    if (_buffer.length >= maxBufferedErrors) {
      _buffer.removeFirst();
    }
    _buffer.addLast(
      CapturedErrorEntry(
        timestamp: DateTime.now().toUtc(),
        message: clippedMessage,
        context: context,
        fatal: fatal,
      ),
    );

    try {
      adapter.recordError(error, stackTrace, context: context, fatal: fatal);
    } catch (_) {
      // Never allow telemetry adapter failures to crash the host application.
    }
  }

  @visibleForTesting
  void resetForTest() {
    _buffer.clear();
    adapter = ConsoleErrorReporterAdapter();
  }
}
