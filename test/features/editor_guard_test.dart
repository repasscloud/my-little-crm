import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';

// The editor asks before losing unsaved changes, whichever way it is closed
// (#71), and its date pickers keep what was picked (#89). Synthetic window
// sizes and fictional records only.

Future<CrmService> _open(WidgetTester tester, {double width = 1280}) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime(2026, 11, 15, 12)),
  );
  await tester.pumpWidget(MyLittleCrmApp(service: service));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Add interaction').last);
  await tester.pumpAndSettle();
  expect(find.byType(InteractionEditor), findsOneWidget);
  return service;
}

Future<void> _type(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('summary')), 'Unsaved draft');
  await tester.pumpAndSettle();
}

typedef _Close = Future<void> Function(WidgetTester tester);

Future<void> _escape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _barrier(WidgetTester tester) async {
  await tester.tapAt(const Offset(10, 10));
  await tester.pumpAndSettle();
}

Future<void> _drag(WidgetTester tester) async {
  await tester.fling(find.text('New interaction'), const Offset(0, 500), 2000);
  await tester.pumpAndSettle();
}

void main() {
  final paths = <String, (_Close, double)>{
    'Escape': (_escape, 1280),
    'system Back': (_systemBack, 1280),
    'barrier tap': (_barrier, 1280),
    'drag down (sheet)': (_drag, 390),
    'Escape in the sheet': (_escape, 390),
  };
  for (final MapEntry(key: name, value: (close, width)) in paths.entries) {
    testWidgets('$name closes an unchanged editor without asking', (
      tester,
    ) async {
      await _open(tester, width: width);
      await close(tester);
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(InteractionEditor), findsNothing);
    });

    testWidgets('$name asks before discarding changes', (tester) async {
      final service = await _open(tester, width: width);
      await _type(tester);
      await close(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractionEditor), findsOneWidget);
      expect(find.text('Unsaved draft'), findsOneWidget);

      await close(tester);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractionEditor), findsNothing);
      expect(await service.searchInteractions('Unsaved'), isEmpty);
    });
  }

  testWidgets('Escape in the party field hides the suggestions first', (
    tester,
  ) async {
    final service = await _open(tester);
    await service.parties.findOrCreate('Northwind Energy');
    await tester.binding.handlePopRoute(); // reopen to load the party
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add interaction').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('party-name')), 'north');
    await tester.pumpAndSettle();
    expect(find.text('Northwind Energy'), findsOneWidget);
    await _escape(tester);
    expect(find.text('Northwind Energy'), findsNothing);
    expect(find.byType(InteractionEditor), findsOneWidget);
    await _escape(tester); // now the editor, which has changes
    expect(find.text('Discard changes?'), findsOneWidget);
  });

  testWidgets('Save closes without asking and saves once', (tester) async {
    final service = await _open(tester);
    await tester.enterText(find.byKey(const Key('party-name')), 'Northwind');
    await _type(tester);
    await tester.tap(find.text('Save interaction'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(InteractionEditor), findsNothing);
    expect(await service.searchInteractions('Unsaved'), hasLength(1));
  });

  group('dates (#89)', () {
    Future<void> pickOccurred(
      WidgetTester tester,
      String day, {
      required bool cancelTime,
    }) async {
      await tester.tap(find.textContaining('Occurred:'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(day));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(cancelTime ? 'Cancel' : 'OK'));
      await tester.pumpAndSettle();
    }

    testWidgets('cancelling the time keeps the picked day at the old time', (
      tester,
    ) async {
      final service = await _open(tester);
      await tester.enterText(find.byKey(const Key('party-name')), 'Northwind');
      await _type(tester);
      await pickOccurred(tester, '10', cancelTime: true);
      await tester.tap(find.text('Save interaction'));
      await tester.pumpAndSettle();
      final saved = (await service.searchInteractions('Unsaved')).single;
      expect(saved.timestamp.toLocal(), DateTime(2026, 11, 10, 12));
    });

    testWidgets('a future date gets a hint but still saves', (tester) async {
      final service = await _open(tester);
      expect(find.byKey(const Key('future-date-hint')), findsNothing);
      await tester.enterText(find.byKey(const Key('party-name')), 'Northwind');
      await _type(tester);
      await pickOccurred(tester, '20', cancelTime: false);
      expect(find.byKey(const Key('future-date-hint')), findsOneWidget);
      await tester.ensureVisible(find.text('Save interaction'));
      await tester.tap(find.text('Save interaction'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractionEditor), findsNothing);
      final saved = (await service.searchInteractions('Unsaved')).single;
      expect(saved.timestamp.toLocal(), DateTime(2026, 11, 20, 12));
    });

    testWidgets('a follow-up before the interaction date gets a hint', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Add follow-up date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('follow-up-before-hint')), findsOneWidget);
      // A later follow-up clears it.
      await tester.tap(find.textContaining('Follow-up:'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('18'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('follow-up-before-hint')), findsNothing);
    });
  });
}
