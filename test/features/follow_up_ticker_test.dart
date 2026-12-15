import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/follow_ups/follow_up_ticker.dart';

// Local wall-clock values throughout, so the tests hold in any time zone.

Future<void> _add(
  CrmService service,
  String summary,
  DateTime due, {
  bool hasTime = false,
}) => service.createInteraction(
  CreateInteractionCommand(
    partyName: 'Party $summary',
    summary: summary,
    followUpDueAt: due.toUtc(),
    followUpHasTime: hasTime,
  ),
);

List<String> _summaries(FollowUpTicker ticker, FollowUpUrgency urgency) => [
  for (final i in ticker.snapshot!.groups[urgency]!) i.summary,
];

/// A clock that jumps to [jumpTo] right after its next read: time passing
/// between grouping a snapshot and arming the timer.
class _JumpingClock implements Clock {
  _JumpingClock(this.value);
  DateTime value;
  DateTime? jumpTo;
  @override
  DateTime now() {
    final read = value;
    if (jumpTo != null) {
      value = jumpTo!;
      jumpTo = null;
    }
    return read;
  }
}

/// Moves the wall clock and the timers' fake time forward together.
void _pass(FakeAsync async, ManualClock clock, Duration duration) {
  clock.advance(duration);
  async.elapse(duration);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FollowUpTicker.nextBoundary', () {
    final now = DateTime(2026, 11, 15, 12);

    test('is null without follow-ups', () {
      expect(FollowUpTicker.nextBoundary(const [], now), isNull);
    });

    test('is the earliest future timed deadline', () {
      final boundary = FollowUpTicker.nextBoundary([
        FollowUp(dueAt: DateTime(2026, 11, 15, 9), hasTime: true),
        FollowUp(dueAt: DateTime(2026, 11, 15, 17), hasTime: true),
        FollowUp(dueAt: DateTime(2026, 11, 15, 14), hasTime: true),
      ], now);
      expect(boundary, DateTime(2026, 11, 15, 14));
    });

    test('is the next local midnight for all-day and upcoming items', () {
      for (final followUp in [
        FollowUp(dueAt: DateTime(2026, 11, 15)),
        FollowUp(dueAt: DateTime(2026, 11, 20)),
        FollowUp(dueAt: DateTime(2026, 11, 14, 9), hasTime: true),
      ]) {
        expect(
          FollowUpTicker.nextBoundary([followUp], now),
          DateTime(2026, 11, 16),
        );
      }
    });

    test('a deadline exactly now is already past', () {
      expect(
        FollowUpTicker.nextBoundary([FollowUp(dueAt: now, hasTime: true)], now),
        DateTime(2026, 11, 16),
      );
    });

    // Daylight saving days in the US, EU and Australia/NZ. Whatever the
    // test machine's zone, the boundary must land on local midnight of the
    // next calendar day: 23 or 25 hours away on a transition day, never a
    // fixed 24 hours.
    for (final day in [
      DateTime(2026, 3, 8),
      DateTime(2026, 3, 29),
      DateTime(2026, 4, 5),
      DateTime(2026, 9, 27),
      DateTime(2026, 10, 4),
      DateTime(2026, 10, 25),
      DateTime(2026, 11, 1),
    ]) {
      test('lands on local midnight across DST on '
          '${day.toIso8601String().substring(0, 10)}', () {
        final startOfDay = DateTime(day.year, day.month, day.day);
        final boundary = FollowUpTicker.nextBoundary([
          FollowUp(dueAt: startOfDay),
        ], startOfDay)!.toLocal();
        expect(
          (boundary.year, boundary.month, boundary.day, boundary.hour),
          (day.year, day.month, day.day + 1, 0),
        );
        expect(boundary.minute, 0);
        expect(
          FollowUp(dueAt: startOfDay)
              .urgency(boundary.subtract(const Duration(minutes: 1))),
          FollowUpUrgency.today,
        );
        expect(
          FollowUp(dueAt: startOfDay).urgency(boundary),
          FollowUpUrgency.overdue,
        );
      });
    }
  });

  test('regroups when a timed deadline passes, with one timer', () {
    fakeAsync((async) {
      final clock = ManualClock(DateTime(2026, 11, 15, 13));
      final service = CrmService.inMemory(clock: clock);
      _add(service, 'Call at 2pm', DateTime(2026, 11, 15, 14), hasTime: true);
      async.flushMicrotasks();
      final ticker = FollowUpTicker.forService(service);
      var notified = 0;
      ticker.addListener(() => notified++);
      async.flushMicrotasks();

      expect(ticker.overdueCount, 0);
      expect(_summaries(ticker, FollowUpUrgency.today), ['Call at 2pm']);
      expect(async.pendingTimers, hasLength(1));
      expect(async.periodicTimerCount, 0);
      expect(async.pendingTimers.single.duration, const Duration(hours: 1));

      _pass(async, clock, const Duration(minutes: 59, seconds: 59));
      expect(ticker.overdueCount, 0);
      final before = notified;
      _pass(async, clock, const Duration(seconds: 1));
      expect(notified, before + 1);
      expect(ticker.overdueCount, 1);
      expect(_summaries(ticker, FollowUpUrgency.overdue), ['Call at 2pm']);
      // Re-armed for local midnight; still a single, one-shot timer.
      expect(async.pendingTimers, hasLength(1));
      expect(async.periodicTimerCount, 0);
      expect(async.pendingTimers.single.duration, const Duration(hours: 10));

      ticker.dispose();
      expect(async.pendingTimers, isEmpty);
      expect(async.periodicTimerCount, 0);
    });
  });

  test('all-day items go overdue, and upcoming ones due, at midnight', () {
    fakeAsync((async) {
      final clock = ManualClock(DateTime(2026, 11, 15, 22));
      final service = CrmService.inMemory(clock: clock);
      _add(service, 'Today', DateTime(2026, 11, 15));
      _add(service, 'Tomorrow', DateTime(2026, 11, 16));
      async.flushMicrotasks();
      final ticker = FollowUpTicker.forService(service);
      async.flushMicrotasks();
      expect(_summaries(ticker, FollowUpUrgency.today), ['Today']);
      expect(_summaries(ticker, FollowUpUrgency.upcoming), ['Tomorrow']);

      _pass(async, clock, const Duration(hours: 1, minutes: 59));
      expect(ticker.overdueCount, 0);
      _pass(async, clock, const Duration(minutes: 1));
      expect(_summaries(ticker, FollowUpUrgency.overdue), ['Today']);
      expect(_summaries(ticker, FollowUpUrgency.today), ['Tomorrow']);
      expect(_summaries(ticker, FollowUpUrgency.upcoming), isEmpty);

      ticker.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('arms no timer without open follow-ups, and re-arms on changes', () {
    fakeAsync((async) {
      final clock = ManualClock(DateTime(2026, 11, 15, 13));
      final service = CrmService.inMemory(clock: clock);
      final ticker = FollowUpTicker.forService(service);
      async.flushMicrotasks();
      expect(ticker.snapshot!.data.items, isEmpty);
      expect(async.pendingTimers, isEmpty);

      _add(service, 'Call at 3pm', DateTime(2026, 11, 15, 15), hasTime: true);
      async.flushMicrotasks();
      expect(async.pendingTimers.single.duration, const Duration(hours: 2));
      ticker.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  group('recently completed follow-ups leave after the window (#101)', () {
    /// One follow-up completed at 09:00, then 13 days and 23 hours pass, an
    /// hour before it leaves the 14-day window. No follow-up is open.
    (CrmService, ManualClock) setUpCompleted(FakeAsync async) {
      final clock = ManualClock(DateTime(2026, 11, 1, 9));
      final service = CrmService.inMemory(clock: clock);
      _add(service, 'Call back', DateTime(2026, 11, 1));
      async.flushMicrotasks();
      service.outstandingFollowUps().then(
        (items) => service.completeFollowUp(items.single.id),
      );
      async.flushMicrotasks();
      clock.advance(const Duration(days: 13, hours: 23));
      return (service, clock);
    }

    List<String> completed(FollowUpTicker ticker) => [
      for (final i in ticker.snapshot!.data.completed) i.summary,
    ];

    test('while the app stays open', () {
      fakeAsync((async) {
        final (service, clock) = setUpCompleted(async);
        final ticker = FollowUpTicker.forService(service);
        async.flushMicrotasks();
        expect(completed(ticker), ['Call back']);
        // No open follow-up, so only the expiry arms the timer.
        expect(async.pendingTimers, hasLength(1));

        _pass(async, clock, const Duration(minutes: 59));
        expect(completed(ticker), ['Call back']);
        _pass(async, clock, const Duration(minutes: 1, milliseconds: 1));
        expect(completed(ticker), isEmpty);
        expect(async.pendingTimers, isEmpty);

        ticker.dispose();
      });
    });

    test('on resume, when no timer ran while asleep', () {
      fakeAsync((async) {
        final binding = TestWidgetsFlutterBinding.instance;
        final (service, clock) = setUpCompleted(async);
        final ticker = FollowUpTicker.forService(service);
        async.flushMicrotasks();
        expect(completed(ticker), ['Call back']);

        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          binding.handleAppLifecycleStateChanged(state);
        }
        clock.advance(const Duration(days: 2));
        for (final state in [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          binding.handleAppLifecycleStateChanged(state);
        }
        expect(completed(ticker), isEmpty);

        ticker.dispose();
      });
    });
  });

  test('regroups on resume after the device slept past a deadline', () {
    fakeAsync((async) {
      final binding = TestWidgetsFlutterBinding.instance;
      final clock = ManualClock(DateTime(2026, 11, 15, 13));
      final service = CrmService.inMemory(clock: clock);
      _add(service, 'Call at 2pm', DateTime(2026, 11, 15, 14), hasTime: true);
      _add(service, 'Next week', DateTime(2026, 11, 22));
      async.flushMicrotasks();
      final ticker = FollowUpTicker.forService(service);
      async.flushMicrotasks();
      expect(ticker.overdueCount, 0);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      // Asleep: the wall clock jumps two days, but timers do not run.
      clock.advance(const Duration(days: 2));
      expect(ticker.overdueCount, 0);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      expect(_summaries(ticker, FollowUpUrgency.overdue), ['Call at 2pm']);
      // Re-armed from the new time: next local midnight (Nov 18).
      expect(async.pendingTimers, hasLength(1));
      expect(async.pendingTimers.single.duration, const Duration(hours: 11));

      ticker.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('ignores a stale load that finishes after a newer one', () {
    fakeAsync((async) {
      final clock = ManualClock(DateTime(2026, 11, 15, 13));
      final changes = ValueNotifier(0);
      final loads = <Completer<FollowUpData>>[];
      final ticker = FollowUpTicker(
        clock: clock,
        changes: changes,
        load: () {
          final completer = Completer<FollowUpData>();
          loads.add(completer);
          return completer.future;
        },
      );
      Interaction item(String id, DateTime due) => Interaction(
        id: id,
        partyId: 'p',
        summary: id,
        timestamp: clock.now(),
        createdAt: clock.now(),
        followUp: FollowUp(dueAt: due.toUtc(), hasTime: true),
      );
      final overdue = item('Overdue call', DateTime(2026, 11, 15, 9));

      // The first load is still running when the item is completed, which
      // starts a second load that finishes first.
      changes.value++;
      expect(loads, hasLength(2));
      loads[1].complete(const FollowUpData([], {}));
      async.flushMicrotasks();
      expect(ticker.overdueCount, 0);
      loads[0].complete(FollowUpData([overdue], const {'p': 'Party'}));
      async.flushMicrotasks();
      expect(ticker.snapshot!.data.items, isEmpty);
      expect(ticker.overdueCount, 0);
      expect(async.pendingTimers, isEmpty);

      ticker.dispose();
      changes.value++;
      expect(loads, hasLength(2));
    });
  });

  test('a boundary passing between grouping and arming still regroups', () {
    fakeAsync((async) {
      final clock = _JumpingClock(DateTime(2026, 11, 15, 13, 59, 59, 999));
      final completer = Completer<FollowUpData>();
      final ticker = FollowUpTicker(clock: clock, load: () => completer.future);
      // Grouped at 13:59:59.999; the clock reads 14:00:01 when arming.
      clock.jumpTo = DateTime(2026, 11, 15, 14, 0, 1);
      completer.complete(
        FollowUpData(
          [
            Interaction(
              id: 'call',
              partyId: 'p',
              summary: 'Call at 2pm',
              timestamp: DateTime(2026, 11, 15).toUtc(),
              createdAt: DateTime(2026, 11, 15).toUtc(),
              followUp: FollowUp(
                dueAt: DateTime(2026, 11, 15, 14).toUtc(),
                hasTime: true,
              ),
            ),
          ],
          const {'p': 'Party'},
        ),
      );
      async.flushMicrotasks();
      expect(_summaries(ticker, FollowUpUrgency.today), ['Call at 2pm']);
      // The missed 14:00 boundary is not skipped: an immediate tick is due.
      expect(async.pendingTimers.single.duration, Duration.zero);

      async.elapse(Duration.zero);
      expect(_summaries(ticker, FollowUpUrgency.overdue), ['Call at 2pm']);
      expect(async.pendingTimers, hasLength(1));
      expect(
        async.pendingTimers.single.duration,
        DateTime(2026, 11, 16).difference(DateTime(2026, 11, 15, 14, 0, 1)),
      );

      ticker.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('a load finishing after dispose is ignored', () {
    fakeAsync((async) {
      final completer = Completer<FollowUpData>();
      final ticker = FollowUpTicker(
        clock: ManualClock(DateTime(2026, 11, 15, 13)),
        load: () => completer.future,
      );
      ticker.dispose();
      completer.complete(const FollowUpData([], {}));
      async.flushMicrotasks();
      expect(ticker.snapshot, isNull);
      expect(async.pendingTimers, isEmpty);
    });
  });

  testWidgets('badge and groups move together as time passes', (tester) async {
    final clock = ManualClock(DateTime(2026, 11, 15, 13));
    final service = CrmService.inMemory(clock: clock);
    await _add(
      service,
      'Call at 2pm',
      DateTime(2026, 11, 15, 14),
      hasTime: true,
    );
    await _add(service, 'Write today', DateTime(2026, 11, 15));
    await _add(service, 'Visit tomorrow', DateTime(2026, 11, 16));
    await tester.pumpWidget(MyLittleCrmApp(service: service, dateLocale: 'en'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow-ups'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'overdue$')), findsNothing);
    expect(find.text('Due today (2)'), findsOneWidget);
    expect(find.text('Upcoming (1)'), findsOneWidget);

    Future<void> pass(Duration duration) async {
      clock.advance(duration);
      await tester.pump(duration);
    }

    await pass(const Duration(hours: 1));
    expect(find.text('Overdue (1)'), findsOneWidget);
    expect(find.text('Due today (1)'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^1 overdue')), findsOneWidget);

    await pass(const Duration(hours: 10));
    expect(find.text('Overdue (2)'), findsOneWidget);
    expect(find.text('Due today (1)'), findsOneWidget);
    expect(find.text('Upcoming (1)'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^2 overdue')), findsOneWidget);

    // Completing an item refreshes both through the same ticker.
    await tester.tap(find.byTooltip('Complete follow-up').first);
    await tester.pumpAndSettle();
    expect(find.text('Overdue (1)'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^1 overdue')), findsOneWidget);
  });

  testWidgets('badge refreshes on resume without visiting follow-ups', (
    tester,
  ) async {
    final clock = ManualClock(DateTime(2026, 11, 15, 13));
    final service = CrmService.inMemory(clock: clock);
    await _add(
      service,
      'Call at 2pm',
      DateTime(2026, 11, 15, 14),
      hasTime: true,
    );
    await tester.pumpWidget(MyLittleCrmApp(service: service, dateLocale: 'en'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'overdue$')), findsNothing);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    clock.advance(const Duration(hours: 3));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp(r'^1 overdue')), findsOneWidget);
  });
}
