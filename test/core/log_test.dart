import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/log.dart';

void main() {
  final logged = <(String, Object, StackTrace?)>[];
  final originalSink = logSink;
  setUp(() {
    logged.clear();
    logSink = (message, error, stackTrace) =>
        logged.add((message, error, stackTrace));
  });
  tearDown(() => logSink = originalSink);

  test('logError passes the message, error and stack trace', () {
    final stack = StackTrace.current;
    final error = StateError('boom');
    logError('Saving failed', error, stack);
    expect(logged.single, ('Saving failed', error, stack));
  });

  test('the default sink writes locally without throwing', () {
    logSink = originalSink;
    logError('Saving failed', StateError('boom'), StackTrace.current);
  });

  test('global handlers log framework and uncaught errors', () {
    final previousFlutter = FlutterError.onError;
    final previousPlatform = PlatformDispatcher.instance.onError;
    final shown = <FlutterErrorDetails>[];
    FlutterError.onError = shown.add;
    addTearDown(() {
      FlutterError.onError = previousFlutter;
      PlatformDispatcher.instance.onError = previousPlatform;
    });

    installErrorHandlers();
    final details = FlutterErrorDetails(exception: StateError('layout'));
    FlutterError.onError!(details);
    expect(logged.single.$1, 'Unhandled Flutter error');
    expect(shown.single, same(details), reason: 'still reported as before');

    final handled = PlatformDispatcher.instance.onError!(
      StateError('async'),
      StackTrace.current,
    );
    expect(handled, isTrue);
    expect(logged.last.$1, 'Unhandled error');
  });
}
