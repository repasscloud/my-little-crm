import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/reminders/local_notification_scheduler.dart';
import 'package:my_little_crm/features/reminders/reminder_reconciler.dart';
import 'package:my_little_crm/features/reminders/reminder_scheduler.dart';
import 'package:my_little_crm/features/reminders/reminders.dart';

import '../support/fake_reminder_scheduler.dart';

// Local wall-clock values so the tests hold in any time zone.
final _now = DateTime(2026, 11, 15, 12);

Future<Interaction> _add(
  CrmService service,
  String summary,
  DateTime due, {
  bool hasTime = false,
  String? party,
}) => service.createInteraction(
  CreateInteractionCommand(
    partyName: party ?? 'Party $summary',
    summary: summary,
    followUpDueAt: due.toUtc(),
    followUpHasTime: hasTime,
  ),
);

Interaction _item(String id, DateTime due, {bool hasTime = false}) =>
    Interaction(
      id: id,
      partyId: 'p',
      summary: 'Summary $id',
      timestamp: _now.toUtc(),
      createdAt: _now.toUtc(),
      followUp: FollowUp(dueAt: due.toUtc(), hasTime: hasTime),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reminderIdFor', () {
    test('is stable, positive and 31-bit', () {
      // FNV-1a("a") = 0xe40c292c; masked to 31 bits. Changing the function
      // would orphan every reminder already scheduled on users' devices.
      expect(reminderIdFor('a'), 0x640c292c);
      const uuid = '0f8fad5b-d9cb-469f-a165-70867728950e';
      expect(reminderIdFor(uuid), reminderIdFor(uuid));
      for (final id in [
        uuid,
        'a',
        '',
        'ffffffff-ffff-ffff-ffff-ffffffffffff',
      ]) {
        expect(reminderIdFor(id), inInclusiveRange(0, 0x7fffffff));
      }
    });

    test('collisions take the next free id, in interaction id order', () {
      final items = [
        _item('c', DateTime(2026, 11, 20)),
        _item('a', DateTime(2026, 11, 21)),
        _item('b', DateTime(2026, 11, 22)),
      ];
      Map<String, int> assign(List<Interaction> input, int base) => {
        for (final r in buildReminders(
          openFollowUps: input,
          partyNames: const {},
          now: _now,
          timeZone: 'UTC',
          idFor: (_) => base,
        ).values)
          r.interactionId: r.id,
      };
      expect(assign(items, 42), {'a': 42, 'b': 43, 'c': 44});
      expect(assign(items.reversed.toList(), 42), {'a': 42, 'b': 43, 'c': 44});
      // Wraps within 31 bits.
      expect(assign(items, 0x7fffffff), {'a': 0x7fffffff, 'b': 0, 'c': 1});
    });
  });

  group('buildReminders', () {
    test('timed at the due instant, all-day at 09:00 local; past skipped', () {
      final reminders = buildReminders(
        openFollowUps: [
          _item('timed', DateTime(2026, 11, 15, 14, 30), hasTime: true),
          _item('tomorrow', DateTime(2026, 11, 16)),
          _item('today', DateTime(2026, 11, 15)), // 09:00 already passed
          _item('past', DateTime(2026, 11, 15, 11), hasTime: true),
        ],
        partyNames: const {'p': 'BrightSure'},
        now: _now,
        timeZone: 'Australia/Sydney',
      ).values;
      expect(reminders.map((r) => r.interactionId).toSet(), {
        'timed',
        'tomorrow',
      });
      final timed = reminders.firstWhere((r) => r.interactionId == 'timed');
      expect(timed.wallClock, isFalse);
      expect(timed.fireAt, DateTime(2026, 11, 15, 14, 30).toUtc());
      final allDay = reminders.firstWhere((r) => r.interactionId == 'tomorrow');
      expect(allDay.wallClock, isTrue);
      expect(allDay.fireAt, DateTime(2026, 11, 16, allDayReminderHour));
      expect(allDay.payload, startsWith('tomorrow|'));
      expect(allDay.payload, contains('@Australia/Sydney'));
      expect(reminderPayloadInteraction(allDay.payload), 'tomorrow');
    });

    test('text is only the party and the summary, truncated', () {
      final item = Interaction(
        id: 'x',
        partyId: 'p',
        summary: 'Ask about the claim ${'and more ' * 30}',
        timestamp: _now.toUtc(),
        createdAt: _now.toUtc(),
        contactName: 'Secret Contact',
        referenceNumbers: const ['REF-123'],
        commitment: 'Private commitment',
        followUp: FollowUp(dueAt: DateTime(2026, 11, 16).toUtc()),
      );
      final r = buildReminders(
        openFollowUps: [item],
        partyNames: {'p': 'A very long party name ' * 5},
        now: _now,
        timeZone: 'UTC',
      ).values.single;
      expect(r.title.length, lessThanOrEqualTo(60));
      expect(r.title, endsWith('…'));
      expect(r.body.length, lessThanOrEqualTo(120));
      expect(r.body, startsWith('Ask about the claim and more'));
      for (final secret in ['Secret Contact', 'REF-123', 'Private']) {
        expect('${r.title} ${r.body}', isNot(contains(secret)));
      }
    });

    test('keeps only the soonest $maxScheduledReminders', () {
      final reminders = buildReminders(
        openFollowUps: [
          for (var i = 0; i < 70; i++)
            _item(
              'i${i.toString().padLeft(2, '0')}',
              DateTime(2026, 11, 16, 8).add(Duration(hours: i)),
              hasTime: true,
            ),
        ],
        partyNames: const {},
        now: _now,
        timeZone: 'UTC',
      ).values;
      expect(reminders, hasLength(maxScheduledReminders));
      expect(reminders.map((r) => r.interactionId), isNot(contains('i69')));
      expect(reminders.map((r) => r.interactionId), contains('i00'));
    });
  });

  group('ReminderReconciler', () {
    late ManualClock clock;
    late CrmService service;
    late FakeReminderScheduler scheduler;
    late ReminderReconciler reminders;

    setUp(() {
      clock = ManualClock(_now.toUtc());
      service = CrmService.inMemory(clock: clock);
      scheduler = FakeReminderScheduler();
      reminders = ReminderReconciler(service: service, scheduler: scheduler);
    });
    tearDown(() => reminders.dispose());

    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    test('never prompts at start, even with open follow-ups', () async {
      await _add(service, 'Call', DateTime(2026, 11, 16));
      await reminders.start();
      expect(reminders.active, isTrue);
      expect(scheduler.permissionRequests, 0);
      expect(scheduler.scheduled, isEmpty);
      expect(reminders.blocked, isTrue);
    });

    test('asks once when a follow-up is saved, then schedules', () async {
      await reminders.start();
      final item = await _add(service, 'Call', DateTime(2026, 11, 16));
      await settle();
      expect(scheduler.permissionRequests, 1);
      final scheduled = scheduler.forInteraction(item.id)!;
      expect(scheduled.id, reminderIdFor(item.id));
      expect(scheduled.title, 'Party Call');
      expect(scheduled.body, 'Call');
      expect(reminders.blocked, isFalse);

      await _add(service, 'Email', DateTime(2026, 11, 17));
      await settle();
      expect(scheduler.permissionRequests, 1);
      expect(scheduler.scheduled, hasLength(2));
    });

    test(
      'denied permission: no crash, no nagging, hint can ask again',
      () async {
        scheduler.grantOnRequest = false;
        await reminders.start();
        await _add(service, 'Call', DateTime(2026, 11, 16));
        await settle();
        await _add(service, 'Email', DateTime(2026, 11, 17));
        await settle();
        expect(scheduler.permissionRequests, 1);
        expect(scheduler.scheduled, isEmpty);
        expect(reminders.blocked, isTrue);

        scheduler.grantOnRequest = true;
        await reminders.requestPermission();
        await settle();
        expect(scheduler.permissionRequests, 2);
        expect(scheduler.scheduled, hasLength(2));
        expect(reminders.blocked, isFalse);
      },
    );

    test('reschedules changed times; cancels on complete and delete; '
        'reopen schedules again', () async {
      scheduler.granted = true;
      await reminders.start();
      final item = await _add(service, 'Call', DateTime(2026, 11, 16));
      await settle();
      final first = scheduler.forInteraction(item.id)!;

      await service.updateInteraction(
        UpdateInteractionCommand(
          interaction: item.copyWith(
            followUp: FollowUp(
              dueAt: DateTime(2026, 11, 18, 15).toUtc(),
              hasTime: true,
            ),
          ),
          summary: item.summary,
        ),
      );
      await settle();
      final moved = scheduler.forInteraction(item.id)!;
      expect(moved.id, first.id);
      expect(moved.payload, isNot(first.payload));
      expect(moved.fireAt, DateTime(2026, 11, 18, 15).toUtc());
      expect(moved.wallClock, isFalse);

      final calls = scheduler.scheduleCalls;
      await service.updateInteraction(
        UpdateInteractionCommand(
          interaction: (await service.getInteraction(item.id))!,
          summary: 'Call back',
        ),
      );
      await settle();
      expect(scheduler.scheduleCalls, calls + 1, reason: 'text changed');
      expect(scheduler.forInteraction(item.id)!.body, 'Call back');

      await service.completeFollowUp(item.id);
      await settle();
      expect(scheduler.scheduled, isEmpty);
      expect(scheduler.cancelled, contains(first.id));

      await service.reopenFollowUp(item.id);
      await settle();
      expect(scheduler.forInteraction(item.id), isNotNull);

      await service.deleteInteraction(item.id);
      await settle();
      expect(scheduler.scheduled, isEmpty);
    });

    test('unchanged reminders are not rescheduled', () async {
      scheduler.granted = true;
      await _add(service, 'Call', DateTime(2026, 11, 16));
      await reminders.start();
      final calls = scheduler.scheduleCalls;
      await reminders.reconcile();
      await reminders.reconcile(mayRequest: true);
      expect(scheduler.scheduleCalls, calls);
    });

    test('an overdue reminder is left for the platform to deliver, and '
        'cancelled once past the grace period', () async {
      scheduler.granted = true;
      final item = await _add(
        service,
        'Call',
        DateTime(2026, 11, 15, 13),
        hasTime: true,
      );
      await reminders.start();
      final id = scheduler.forInteraction(item.id)!.id;
      clock.advance(const Duration(hours: 2));
      await reminders.reconcile(refreshTimeZone: true);
      expect(scheduler.forInteraction(item.id), isNotNull);
      expect(scheduler.cancelled, isEmpty);

      clock.advance(overdueReminderGrace);
      await reminders.reconcile(refreshTimeZone: true);
      expect(scheduler.scheduled, isEmpty);
      expect(scheduler.cancelled, [id]);
    });

    test('an undelivered overdue reminder survives resume and revisions; '
        'completing or rescheduling it replaces it (#108)', () async {
      scheduler.granted = true;
      final item = await _add(
        service,
        'Call',
        DateTime(2026, 11, 15, 13),
        hasTime: true,
      );
      await reminders.start();
      final first = scheduler.forInteraction(item.id)!;
      // Due, but Android has not delivered it yet (inexact).
      clock.advance(const Duration(hours: 1, minutes: 5));
      await reminders.reconcile(refreshTimeZone: true);
      final other = await _add(service, 'Email', DateTime(2026, 11, 16));
      await settle();
      // A text edit after the due time keeps the pending entry.
      await service.updateInteraction(
        UpdateInteractionCommand(
          interaction: (await service.getInteraction(item.id))!,
          summary: 'Call back',
        ),
      );
      await settle();
      expect(scheduler.cancelled, isEmpty);
      expect(scheduler.forInteraction(item.id)!.payload, first.payload);
      expect(scheduler.forInteraction(other.id), isNotNull);

      // Moved to a later time: rescheduled under the same id.
      await service.updateInteraction(
        UpdateInteractionCommand(
          interaction: (await service.getInteraction(item.id))!.copyWith(
            followUp: FollowUp(
              dueAt: DateTime(2026, 11, 15, 18).toUtc(),
              hasTime: true,
            ),
          ),
          summary: 'Call back',
        ),
      );
      await settle();
      final moved = scheduler.forInteraction(item.id)!;
      expect(moved.id, first.id);
      expect(moved.fireAt, DateTime(2026, 11, 15, 18).toUtc());

      // Overdue again, then completed: cancelled.
      clock.advance(const Duration(hours: 6));
      await reminders.reconcile();
      expect(scheduler.forInteraction(item.id), isNotNull);
      await service.completeFollowUp(item.id);
      await settle();
      expect(scheduler.forInteraction(item.id), isNull);
      expect(scheduler.cancelled, contains(first.id));
    });

    test('cold start drops stale entries whose follow-up is no longer open, '
        'even within the grace period', () async {
      scheduler.granted = true;
      final done = await _add(
        service,
        'Done',
        DateTime(2026, 11, 15, 11),
        hasTime: true,
      );
      final open = await _add(
        service,
        'Open',
        DateTime(2026, 11, 15, 11, 30),
        hasTime: true,
      );
      await service.completeFollowUp(done.id);
      final openPayload =
          '${open.id}|at:${DateTime(2026, 11, 15, 11, 30).toUtc().toIso8601String()}|x';
      scheduler.stale
        ..[1] =
            '${done.id}|at:${DateTime(2026, 11, 15, 11).toUtc().toIso8601String()}|x'
        ..[2] = openPayload
        ..[3] = 'deleted-interaction|at:old|x';
      await reminders.start();
      expect(scheduler.cancelled, unorderedEquals([1, 3]));
      expect(scheduler.stale, {2: openPayload});
    });

    test(
      'a time-zone change reschedules all-day reminders on resume',
      () async {
        scheduler.granted = true;
        final allDay = await _add(service, 'Visit', DateTime(2026, 11, 16));
        final timed = await _add(
          service,
          'Call',
          DateTime(2026, 11, 16, 15),
          hasTime: true,
        );
        await reminders.start();
        final before = scheduler.forInteraction(allDay.id)!.payload;
        final timedBefore = scheduler.forInteraction(timed.id)!.payload;
        final calls = scheduler.scheduleCalls;

        scheduler.deviceTimeZone = 'Europe/London';
        final binding = TestWidgetsFlutterBinding.instance;
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          binding.handleAppLifecycleStateChanged(state);
        }
        await settle();
        final after = scheduler.forInteraction(allDay.id)!;
        expect(after.payload, isNot(before));
        expect(after.payload, contains('@Europe/London'));
        expect(after.fireAt, DateTime(2026, 11, 16, allDayReminderHour));
        // The timed reminder is an absolute instant: unchanged.
        expect(scheduler.forInteraction(timed.id)!.payload, timedBefore);
        expect(scheduler.scheduleCalls, calls + 1);
      },
    );

    test('cold start reconciles stale entries from an earlier run', () async {
      scheduler.granted = true;
      final kept = await _add(service, 'Kept', DateTime(2026, 11, 16));
      final changed = await _add(service, 'Changed', DateTime(2026, 11, 17));
      final expected = buildReminders(
        openFollowUps: await service.outstandingFollowUps(),
        partyNames: {
          for (final p in await service.parties.list()) p.id: p.name,
        },
        now: clock.now(),
        timeZone: scheduler.timeZone,
      );
      final keptId = reminderIdFor(kept.id);
      final changedId = reminderIdFor(changed.id);
      scheduler.stale
        ..[keptId] = expected[keptId]!.payload
        ..[changedId] = '${changed.id}|at:old|x'
        ..[12345] = 'deleted-interaction|at:old|x'
        ..[67890] = null;
      await reminders.start();
      expect(scheduler.cancelled, containsAll([changedId, 12345, 67890]));
      expect(scheduler.cancelled, isNot(contains(keptId)));
      expect(scheduler.stale, {keptId: expected[keptId]!.payload});
      expect(scheduler.scheduled.keys, [changedId]);
      expect(scheduler.permissionRequests, 0);
    });

    test('a full window moves forward as reminders fire (#108)', () {
      fakeAsync((async) {
        final service = CrmService.inMemory(clock: clock);
        final scheduler = FakeReminderScheduler(granted: true);
        final reminders = ReminderReconciler(
          service: service,
          scheduler: scheduler,
        );
        final items = <Interaction>[];
        for (var i = 0; i <= maxScheduledReminders; i++) {
          _add(
            service,
            'i${i.toString().padLeft(2, '0')}',
            DateTime(2026, 11, 15, 13).add(Duration(hours: i)),
            hasTime: true,
          ).then(items.add);
          async.flushMicrotasks();
        }
        expect(items, hasLength(maxScheduledReminders + 1));
        reminders.start();
        async.flushMicrotasks();
        expect(scheduler.scheduled, hasLength(maxScheduledReminders));
        expect(scheduler.forInteraction(items.first.id), isNotNull);
        expect(scheduler.forInteraction(items.last.id), isNull);
        expect(async.pendingTimers, hasLength(1));

        // The first reminder fires at 13:00; the timer reconciles just after.
        clock.advance(const Duration(hours: 1, seconds: 1));
        async.elapse(const Duration(hours: 1, seconds: 1));
        async.flushMicrotasks();
        // Not yet delivered (Android is inexact): kept, not cancelled.
        expect(scheduler.forInteraction(items.first.id), isNotNull);
        expect(scheduler.cancelled, isEmpty);
        expect(scheduler.forInteraction(items.last.id), isNotNull);
        expect(scheduler.scheduled, hasLength(maxScheduledReminders + 1));
        // The window now holds every remaining reminder: no timer.
        expect(async.pendingTimers, isEmpty);

        // Delivered: it leaves the pending list by itself.
        scheduler.deliverDue(clock.now());
        expect(scheduler.forInteraction(items.first.id), isNull);
        expect(scheduler.scheduled, hasLength(maxScheduledReminders));

        reminders.dispose();
      });
    });

    test('undelivered overdue entries count toward the pending limit', () {
      fakeAsync((async) {
        final service = CrmService.inMemory(clock: clock);
        final scheduler = FakeReminderScheduler(granted: true);
        final reminders = ReminderReconciler(
          service: service,
          scheduler: scheduler,
        );
        for (var i = 0; i < 70; i++) {
          _add(
            service,
            'i${i.toString().padLeft(2, '0')}',
            DateTime(2026, 11, 15, 13).add(Duration(hours: i)),
            hasTime: true,
          );
          async.flushMicrotasks();
        }
        reminders.start();
        async.flushMicrotasks();
        expect(scheduler.scheduled, hasLength(maxScheduledReminders));

        // Five come due and none is delivered: they stay, and the window
        // advances only as far as the platform limit allows.
        for (var i = 0; i < 5; i++) {
          clock.advance(const Duration(hours: 1));
          async.elapse(const Duration(hours: 1));
          async.flushMicrotasks();
        }
        expect(scheduler.cancelled, isEmpty);
        expect(scheduler.scheduled, hasLength(maxPendingReminders));
        expect(async.pendingTimers, hasLength(1));

        // Once delivered, the window refills to its full size.
        scheduler.deliverDue(clock.now());
        reminders.reconcile();
        async.flushMicrotasks();
        expect(scheduler.scheduled, hasLength(maxScheduledReminders));

        reminders.dispose();
      });
    });

    group('capacity held by undelivered overdue entries', () {
      late FakeReminderScheduler scheduler;
      late CrmService service;
      late ReminderReconciler reminders;
      late Interaction a;
      late Interaction b;

      // 64 overdue reminders still pending (Android has not delivered them),
      // one overdue follow-up with nothing pending (delivered earlier), and
      // two ahead: A at 12:30 and B at 13:00.
      void setUpFull(FakeAsync async) {
        service = CrmService.inMemory(clock: clock);
        scheduler = FakeReminderScheduler(granted: true);
        reminders = ReminderReconciler(service: service, scheduler: scheduler);
        for (var i = 0; i < maxPendingReminders; i++) {
          final due = DateTime(2026, 11, 15, 10).add(Duration(minutes: i));
          _add(service, 'o$i', due, hasTime: true).then((item) {
            scheduler.stale[1000 + i] =
                '${item.id}|at:${due.toUtc().toIso8601String()}|x';
          });
          async.flushMicrotasks();
        }
        _add(
          service,
          'Delivered',
          DateTime(2026, 11, 15, 11, 30),
          hasTime: true,
        );
        _add(
          service,
          'A',
          DateTime(2026, 11, 15, 12, 30),
          hasTime: true,
        ).then((item) => a = item);
        _add(
          service,
          'B',
          DateTime(2026, 11, 15, 13),
          hasTime: true,
        ).then((item) => b = item);
        async.flushMicrotasks();
        reminders.start();
        async.flushMicrotasks();
      }

      void tick(FakeAsync async, Duration total) {
        for (
          var t = Duration.zero;
          t < total;
          t += const Duration(minutes: 1)
        ) {
          clock.advance(const Duration(minutes: 1));
          async.elapse(const Duration(minutes: 1));
        }
      }

      test('no room: nothing is cancelled and a bounded retry is armed', () {
        fakeAsync((async) {
          setUpFull(async);
          expect(scheduler.cancelled, isEmpty);
          expect(scheduler.stale, hasLength(maxPendingReminders));
          expect(scheduler.scheduled, isEmpty, reason: 'no free slot');
          expect(async.pendingTimers, hasLength(1));
          expect(async.pendingTimers.single.duration, constrainedRetryInterval);
          reminders.dispose();
        });
      });

      test('slots freed before the next due time are reused in time', () {
        fakeAsync((async) {
          setUpFull(async);
          tick(async, const Duration(minutes: 2));
          scheduler.stale.clear(); // Android delivers them all.
          tick(async, const Duration(minutes: 3)); // the 5-minute retry
          expect(scheduler.forInteraction(a.id)!.fireAt, a.followUp!.dueAt);
          expect(scheduler.forInteraction(b.id), isNotNull);
          // The overdue follow-up with nothing pending (delivered before
          // this run) is not fired again.
          expect(scheduler.scheduled, hasLength(2));
          expect(async.pendingTimers, isEmpty);
          reminders.dispose();
        });
      });

      test('a reminder held back past its time fires late, once', () {
        fakeAsync((async) {
          setUpFull(async);
          tick(async, const Duration(minutes: 35)); // A's 12:30 passes
          expect(scheduler.forInteraction(a.id), isNull);
          scheduler.stale.clear(); // delivered at last
          tick(async, const Duration(minutes: 5));
          final late = scheduler.forInteraction(a.id)!;
          expect(late.wallClock, isFalse);
          expect(late.fireAt.isAfter(a.followUp!.dueAt), isTrue);
          expect(
            late.fireAt.difference(clock.now()),
            lessThanOrEqualTo(lateReminderDelay),
          );
          expect(scheduler.forInteraction(b.id), isNotNull);
          expect(scheduler.scheduled, hasLength(2));

          // Delivered: not scheduled again.
          clock.advance(const Duration(seconds: 10));
          scheduler.deliverDue(clock.now());
          final calls = scheduler.scheduleCalls;
          reminders.reconcile();
          async.flushMicrotasks();
          expect(scheduler.forInteraction(a.id), isNull);
          expect(scheduler.scheduleCalls, calls);
          reminders.dispose();
        });
      });
    });

    test(
      'the advance timer is re-armed on change and cancelled on dispose',
      () {
        fakeAsync((async) {
          final service = CrmService.inMemory(clock: clock);
          final scheduler = FakeReminderScheduler(granted: true);
          final reminders = ReminderReconciler(
            service: service,
            scheduler: scheduler,
          );
          _add(service, 'One', DateTime(2026, 11, 15, 13), hasTime: true);
          async.flushMicrotasks();
          reminders.start();
          async.flushMicrotasks();
          expect(scheduler.scheduled, hasLength(1));
          expect(async.pendingTimers, isEmpty, reason: 'window not full');

          for (var i = 1; i <= maxScheduledReminders; i++) {
            _add(
              service,
              'i$i',
              DateTime(2026, 11, 16).add(Duration(hours: i)),
              hasTime: true,
            );
            async.flushMicrotasks();
          }
          expect(scheduler.scheduled, hasLength(maxScheduledReminders));
          expect(async.pendingTimers, hasLength(1));

          reminders.dispose();
          expect(async.pendingTimers, isEmpty);
        });
      },
    );

    test('an initialisation failure is logged and changes nothing', () async {
      scheduler.failInitialize = true;
      await reminders.start();
      expect(reminders.active, isFalse);
      await _add(service, 'Call', DateTime(2026, 11, 16));
      await settle();
      expect(scheduler.permissionRequests, 0);
      expect(scheduler.scheduled, isEmpty);
      expect(reminders.blocked, isFalse);
    });
  });

  group('createReminderScheduler', () {
    test('the demo and web builds never schedule or ask', () async {
      for (final scheduler in [
        createReminderScheduler(demo: true, platform: TargetPlatform.iOS),
        createReminderScheduler(demo: true, platform: TargetPlatform.android),
        createReminderScheduler(demo: false, web: true),
        createReminderScheduler(demo: true, web: true),
      ]) {
        expect(scheduler, isA<NoopReminderScheduler>());
        expect(scheduler.supported, isFalse);
      }
      final service = CrmService.inMemory(clock: FixedClock(_now));
      final reminders = ReminderReconciler(
        service: service,
        scheduler: createReminderScheduler(demo: true),
      );
      addTearDown(reminders.dispose);
      await reminders.start();
      await _add(service, 'Call', DateTime(2026, 11, 16));
      expect(reminders.active, isFalse);
      expect(reminders.blocked, isFalse);
    });

    test('native schedulers on Android, iOS and macOS only', () {
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      ]) {
        expect(
          createReminderScheduler(demo: false, web: false, platform: platform),
          isA<LocalNotificationScheduler>(),
        );
      }
      for (final platform in [
        TargetPlatform.linux,
        TargetPlatform.windows,
        TargetPlatform.fuchsia,
      ]) {
        expect(
          createReminderScheduler(demo: false, web: false, platform: platform),
          isA<NoopReminderScheduler>(),
        );
      }
    });
  });

  group('UI', () {
    Future<(CrmService, FakeReminderScheduler, ReminderReconciler)> pumpApp(
      WidgetTester tester, {
      required GlobalKey<NavigatorState> navigatorKey,
      FakeReminderScheduler? fake,
    }) async {
      final service = CrmService.inMemory(clock: FixedClock(_now.toUtc()));
      final scheduler = fake ?? FakeReminderScheduler(grantOnRequest: false);
      final reminders = ReminderReconciler(
        service: service,
        scheduler: scheduler,
      );
      addTearDown(reminders.dispose);
      await tester.pumpWidget(
        RemindersScope(
          reminders: reminders,
          child: MyLittleCrmApp(
            service: service,
            dateLocale: 'en',
            navigatorKey: navigatorKey,
          ),
        ),
      );
      return (service, scheduler, reminders);
    }

    testWidgets('follow-ups hint appears when blocked and asks again', (
      tester,
    ) async {
      final key = GlobalKey<NavigatorState>();
      final (service, scheduler, reminders) = await pumpApp(
        tester,
        navigatorKey: key,
      );
      await _add(service, 'Call', DateTime(2026, 11, 16));
      await tester.runAsync(reminders.start);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Follow-ups'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Reminders are off'), findsOneWidget);
      expect(scheduler.permissionRequests, 0);

      scheduler.grantOnRequest = true;
      await tester.tap(find.text('Allow notifications'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(scheduler.permissionRequests, 1);
      expect(find.textContaining('Reminders are off'), findsNothing);
      expect(scheduler.scheduled, hasLength(1));
    });

    testWidgets('the hint can be put away for the session', (tester) async {
      final key = GlobalKey<NavigatorState>();
      final (service, _, reminders) = await pumpApp(tester, navigatorKey: key);
      await _add(service, 'Call', DateTime(2026, 11, 16));
      await tester.runAsync(reminders.start);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Follow-ups'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Reminders are off'), findsNothing);
    });

    testWidgets('tapping a reminder opens its record; cold start too', (
      tester,
    ) async {
      final key = GlobalKey<NavigatorState>();
      final fake = FakeReminderScheduler(granted: true);
      final (service, scheduler, reminders) = await pumpApp(
        tester,
        navigatorKey: key,
        fake: fake,
      );
      final item = await _add(
        service,
        'Request quote',
        DateTime(2026, 11, 16),
        party: 'BrightSure',
      );
      fake.launch = buildReminders(
        openFollowUps: [item],
        partyNames: {item.partyId: 'BrightSure'},
        now: _now,
        timeZone: fake.timeZone,
      ).values.single.payload;
      await tester.pumpAndSettle();
      // Cold start: the launch notification's record opens.
      await tester.runAsync(() => startReminders(reminders, key));
      await tester.pumpAndSettle();
      final history = tester.widget<PartyHistoryScreen>(
        find.byType(PartyHistoryScreen),
      );
      expect(history.party.name, 'BrightSure');
      expect(history.highlight, item.id);
      key.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byType(PartyHistoryScreen), findsNothing);

      // While running.
      scheduler.tap('${item.id}|at:x|y');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.byType(PartyHistoryScreen), findsOneWidget);
      key.currentState!.pop();
      await tester.pumpAndSettle();

      // A deleted record explains instead of failing.
      await service.deleteInteraction(item.id);
      await tester.runAsync(
        () => openReminder(service, key, '${item.id}|at:x|y'),
      );
      await tester.pumpAndSettle();
      expect(find.text('That follow-up no longer exists.'), findsOneWidget);
      expect(find.byType(PartyHistoryScreen), findsNothing);
    });
  });
}
