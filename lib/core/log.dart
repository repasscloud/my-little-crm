import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Where [logError] sends entries. Local only (dart:developer, shown in the
/// debugger and DevTools); nothing is sent over the network (#79).
typedef LogSink = void Function(
  String message,
  Object error,
  StackTrace? stackTrace,
);

void _developerSink(String message, Object error, StackTrace? stackTrace) =>
    developer.log(
      message,
      name: 'my_little_crm',
      level: 1000, // SEVERE
      error: error,
      stackTrace: stackTrace,
    );

/// Replaced by tests to capture entries.
@visibleForTesting
LogSink logSink = _developerSink;

/// Records a caught error. [message] says where it happened, as fixed text:
/// never put record contents (names, summaries, references) in it.
void logError(String message, Object error, [StackTrace? stackTrace]) =>
    logSink(message, error, stackTrace);

/// Logs errors that nothing else caught: framework errors (still shown in
/// debug builds as before) and uncaught asynchronous errors.
void installErrorHandlers() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    logError('Unhandled Flutter error', details.exception, details.stack);
    (previous ?? FlutterError.presentError)(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logError('Unhandled error', error, stackTrace);
    return true;
  };
}
