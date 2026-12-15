import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/app_bootstrap.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/log.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/demo/demo_banner.dart';
import 'package:my_little_crm/domain/crm_service.dart';

import 'data/legacy_databases.dart';

/// Lets real (FFI SQLite) work finish between frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

/// Every database the bootstrap opened, to check none is left open.
class _Opener {
  final opened = <AppDatabase>[];
  var calls = 0;
  Object? failNext;

  Future<AppDatabase> call() async {
    calls++;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
    final db = await AppDatabase.inMemory();
    opened.add(db);
    return db;
  }

  int get openCount => opened.where((db) => db.debugIsOpen).length;
}

Finder get _retry => find.text('Try again');

void main() {
  final logged = <String>[];
  setUp(() {
    logged.clear();
    logSink = (message, error, stackTrace) => logged.add(message);
  });

  testWidgets('an open failure shows a generic error, then Retry works', (
    tester,
  ) async {
    final opener = _Opener()
      ..failNext = const FileSystemException(
        'cannot open',
        '/private/secret/crm.sqlite',
      );
    await tester.pumpWidget(
      AppBootstrap(demo: false, openDatabase: opener.call),
    );
    expect(find.text('Opening your records…'), findsOneWidget);
    expect(find.bySemanticsLabel('Opening your records'), findsOneWidget);
    await _settle(tester);

    expect(find.text(AppBootstrap.failureMessage), findsOneWidget);
    expect(find.textContaining('/private'), findsNothing);
    expect(find.textContaining('crm.sqlite'), findsNothing);
    expect(find.byType(MyLittleCrmApp), findsNothing);
    expect(logged, ['Startup failed']);

    await tester.tap(_retry);
    await _settle(tester);
    expect(find.byType(MyLittleCrmApp), findsOneWidget);
    expect(find.byType(DemoBanner), findsNothing, reason: 'never the demo');
    expect(opener.calls, 2);
    expect(opener.openCount, 1);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
    expect(opener.openCount, 0, reason: 'disposing closes the database');
  });

  testWidgets('one attempt at a time: repeated taps are ignored', (
    tester,
  ) async {
    final gate = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      AppBootstrap(
        demo: false,
        openDatabase: () async {
          calls++;
          if (calls == 1) throw StateError('first attempt fails');
          await gate.future;
          return AppDatabase.inMemory();
        },
      ),
    );
    await _settle(tester);
    // Two taps in the same frame, before the button rebuilds: one attempt.
    await tester.tap(_retry);
    await tester.tap(_retry);
    await tester.pump();
    // While the retry runs the button is gone.
    expect(_retry, findsNothing);
    expect(find.text('Opening your records…'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      if (_retry.evaluate().isNotEmpty) await tester.tap(_retry);
      await tester.pump();
    }
    expect(calls, 2);
    gate.complete();
    await _settle(tester);
    expect(find.byType(MyLittleCrmApp), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('a seed failure closes its database before Retry', (
    tester,
  ) async {
    final opener = _Opener();
    var seeds = 0;
    await tester.pumpWidget(
      AppBootstrap(
        demo: true,
        openDatabase: opener.call,
        seed: (service) async {
          seeds++;
          if (seeds == 1) throw StateError('seeding failed');
        },
      ),
    );
    await _settle(tester);
    expect(find.text(AppBootstrap.failureMessage), findsOneWidget);
    expect(opener.opened, hasLength(1));
    expect(opener.openCount, 0, reason: 'the failed attempt closed it');

    await tester.tap(_retry);
    await _settle(tester);
    expect(find.byType(MyLittleCrmApp), findsOneWidget);
    expect(opener.opened, hasLength(2));
    expect(opener.openCount, 1, reason: 'never a second handle');
  });

  testWidgets('post-open steps run with the service, failures retry', (
    tester,
  ) async {
    final opener = _Opener();
    final ready = <CrmService>[];
    var fail = true;
    await tester.pumpWidget(
      AppBootstrap(
        demo: false,
        openDatabase: opener.call,
        onReady: [
          (service) async {
            if (fail) {
              fail = false;
              throw StateError('reminders unavailable');
            }
            ready.add(service);
          },
        ],
      ),
    );
    await _settle(tester);
    expect(find.text(AppBootstrap.failureMessage), findsOneWidget);
    expect(opener.openCount, 0);
    await tester.tap(_retry);
    await _settle(tester);
    expect(ready, hasLength(1));
    expect(opener.openCount, 1);
  });

  testWidgets('a native retry reopens the same, untouched file', (
    tester,
  ) async {
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crm-bootstrap-'),
    );
    addTearDown(() => directory!.delete(recursive: true));
    final path = '${directory!.path}/crm.sqlite';
    await tester.runAsync(() => writeLegacyDatabase(path, version: 2));
    final original = File(path).readAsBytesSync();
    var attempts = 0;
    final opened = <AppDatabase>[];

    await tester.pumpWidget(
      AppBootstrap(
        demo: false,
        clock: FixedClock(DateTime.utc(2026, 12, 15)),
        openDatabase: () async {
          attempts++;
          final db = await AppDatabase.open(
            path: path,
            useFfi: true,
            // The first attempt fails while copying, before any upgrade.
            writeBackup: attempts == 1
                ? (from, to) async => throw const FileSystemException('full')
                : null,
          );
          opened.add(db);
          return db;
        },
      ),
    );
    await _settle(tester);
    expect(find.text(AppBootstrap.failureMessage), findsOneWidget);
    expect(File(path).readAsBytesSync(), original);

    await tester.tap(_retry);
    await _settle(tester);
    expect(find.byType(MyLittleCrmApp), findsOneWidget);
    expect(find.text('Premium disputed on renewal'), findsOneWidget);
    expect(opened, hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
    expect(opened.single.debugIsOpen, isFalse);
  });

  testWidgets('the demo opens an in-memory database and seeds it', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppBootstrap(
        demo: true,
        clock: FixedClock(DateTime(2026, 11, 16, 9).toUtc()),
      ),
    );
    await _settle(tester);
    expect(find.byType(MyLittleCrmApp), findsOneWidget);
    expect(find.byType(DemoBanner), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });

  testWidgets('wraps the ready app with the service onReady saw and passes '
      'the navigator key (reminders, B3 + A3)', (tester) async {
    final opener = _Opener();
    final key = GlobalKey<NavigatorState>();
    CrmService? ready;
    CrmService? wrapped;
    await tester.pumpWidget(
      AppBootstrap(
        demo: false,
        openDatabase: opener.call,
        navigatorKey: key,
        onReady: [(service) async => ready = service],
        wrapApp: (service, app) {
          wrapped = service;
          return KeyedSubtree(key: const Key('wrapper'), child: app);
        },
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('wrapper')), findsOneWidget);
    expect(find.byType(MyLittleCrmApp), findsOneWidget);
    expect(wrapped, isNotNull);
    expect(wrapped, same(ready));
    expect(key.currentState, isNotNull);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
    expect(opener.openCount, 0);
  });
}
