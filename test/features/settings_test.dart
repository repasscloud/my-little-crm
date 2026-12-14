import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/settings.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/reminders/reminder_reconciler.dart';
import 'package:my_little_crm/features/reminders/reminder_scheduler.dart';
import 'package:my_little_crm/features/reminders/reminders.dart';
import 'package:my_little_crm/features/settings/settings.dart';

import '../support/fake_reminder_scheduler.dart';

final _now = DateTime(2026, 11, 15, 12);

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsController', () {
    test('loads, applies a change at once and saves it', () async {
      final store = MemorySettingsStore(
        const AppSettings(showReminderDetails: false),
      );
      final settings = SettingsController(store);
      expect(settings.value, AppSettings.defaults);
      await settings.load();
      expect(settings.value.showReminderDetails, isFalse);
      await settings.update(AppSettings.defaults);
      expect(settings.value, AppSettings.defaults);
      expect(store.value, AppSettings.defaults);
      await settings.update(AppSettings.defaults);
      expect(store.saves, 1, reason: 'unchanged settings are not saved');
    });

    test('a failing store keeps the change for this run', () async {
      final settings = SettingsController(_FailingStore());
      await settings.load();
      expect(settings.value, AppSettings.defaults);
      await settings.update(const AppSettings(showReminderDetails: false));
      expect(settings.value.showReminderDetails, isFalse);
    });
  });

  group('SettingsController saves', () {
    test(
      'rapid toggles save one at a time and persist the last choice',
      () async {
        final store = _GatedStore();
        final settings = SettingsController(store);
        var show = true;
        final updates = [
          for (var i = 0; i < 5; i++)
            settings.update(AppSettings(showReminderDetails: show = !show)),
        ];
        expect(settings.value.showReminderDetails, isFalse);
        expect(store.running, 1);
        store.release();
        await _settle();
        store.release();
        await Future.wait(updates);
        expect(store.maxRunning, 1);
        expect(store.saved, hasLength(2), reason: 'the rest are coalesced');
        expect(store.saved.last, const AppSettings(showReminderDetails: false));
        expect(settings.saveFailed, isFalse);
      },
    );

    test('a failed save is reported, and cleared by a later success', () async {
      final store = _FlakyStore()..fail = true;
      final settings = SettingsController(store);
      var notified = 0;
      settings.addListener(() => notified++);
      await settings.update(const AppSettings(showReminderDetails: false));
      expect(settings.saveFailed, isTrue);
      expect(settings.value.showReminderDetails, isFalse);
      store.fail = false;
      await settings.update(AppSettings.defaults);
      expect(settings.saveFailed, isFalse);
      expect(store.value, AppSettings.defaults);
      expect(notified, greaterThanOrEqualTo(3));
    });
  });

  group('hidden reminder details', () {
    late CrmService service;
    late FakeReminderScheduler scheduler;
    late SettingsController settings;
    late ReminderReconciler reminders;

    setUp(() {
      service = CrmService.inMemory(clock: ManualClock(_now.toUtc()));
      scheduler = FakeReminderScheduler(granted: true);
      settings = SettingsController(MemorySettingsStore());
      reminders = ReminderReconciler(
        service: service,
        scheduler: scheduler,
        settings: settings,
      );
    });
    tearDown(() => reminders.dispose());

    Future<String> addFollowUp() async => (await service.createInteraction(
      CreateInteractionCommand(
        partyName: 'BrightSure',
        summary: 'Ask about the claim',
        followUpDueAt: DateTime(2026, 11, 16).toUtc(),
      ),
    )).id;

    test('reminders say only "Follow-up due" when details are off', () async {
      await settings.update(const AppSettings(showReminderDetails: false));
      final id = await addFollowUp();
      await reminders.start();
      final r = scheduler.forInteraction(id)!;
      expect(r.title, genericReminderTitle);
      expect(r.body, genericReminderBody);
      expect('${r.title} ${r.body}', isNot(contains('BrightSure')));
      expect('${r.title} ${r.body}', isNot(contains('claim')));
      expect(reminderPayloadInteraction(r.payload), id);
      expect(r.payload, isNot(contains('BrightSure')));
    });

    test('toggling reschedules pending reminders with the new text', () async {
      final id = await addFollowUp();
      await reminders.start();
      final shown = scheduler.forInteraction(id)!;
      expect(shown.title, 'BrightSure');

      await settings.update(const AppSettings(showReminderDetails: false));
      await _settle();
      final hidden = scheduler.forInteraction(id)!;
      expect(hidden.id, shown.id);
      expect(hidden.title, genericReminderTitle);
      expect(hidden.payload, isNot(shown.payload));
      expect(hidden.fireAt, shown.fireAt);

      await settings.update(AppSettings.defaults);
      await _settle();
      expect(scheduler.forInteraction(id)!.payload, shown.payload);
      expect(scheduler.permissionRequests, 0);
    });

    test('settings changes after dispose are ignored', () async {
      await addFollowUp();
      await reminders.start();
      final calls = scheduler.scheduleCalls;
      reminders.dispose();
      await settings.update(const AppSettings(showReminderDetails: false));
      await _settle();
      expect(scheduler.scheduleCalls, calls);
      // tearDown disposes again; make that harmless.
      reminders = ReminderReconciler(service: service, scheduler: scheduler);
    });
  });

  group('UI', () {
    testWidgets('Settings in the menu toggles reminder details, and a hidden '
        "reminder's tap still opens its record", (tester) async {
      final service = CrmService.inMemory(clock: FixedClock(_now.toUtc()));
      final scheduler = FakeReminderScheduler(granted: true);
      final store = MemorySettingsStore();
      final settings = SettingsController(store);
      final reminders = ReminderReconciler(
        service: service,
        scheduler: scheduler,
        settings: settings,
      );
      addTearDown(reminders.dispose);
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        SettingsScope(
          settings: settings,
          child: RemindersScope(
            reminders: reminders,
            child: MyLittleCrmApp(
              service: service,
              dateLocale: 'en',
              navigatorKey: key,
            ),
          ),
        ),
      );
      final item = await tester.runAsync(
        () => service.createInteraction(
          CreateInteractionCommand(
            partyName: 'BrightSure',
            summary: 'Request quote',
            followUpDueAt: DateTime(2026, 11, 16).toUtc(),
          ),
        ),
      );
      await tester.runAsync(() => startReminders(reminders, key));
      await tester.pumpAndSettle();
      expect(scheduler.forInteraction(item!.id)!.title, 'BrightSure');

      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Show details in reminders'), findsOneWidget);
      expect(find.textContaining('lock screen'), findsOneWidget);
      final toggle = find.byType(Switch);
      expect(tester.widget<Switch>(toggle).value, isTrue);

      await tester.tap(toggle);
      await tester.runAsync(_settle);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(toggle).value, isFalse);
      expect(store.value.showReminderDetails, isFalse);
      final hidden = scheduler.forInteraction(item.id)!;
      expect(hidden.title, genericReminderTitle);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsDialog), findsNothing);

      scheduler.tap(hidden.payload);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      final history = tester.widget<PartyHistoryScreen>(
        find.byType(PartyHistoryScreen),
      );
      expect(history.highlight, item.id);
    });

    testWidgets('the dialog says when a setting could not be saved', (
      tester,
    ) async {
      final settings = SettingsController(_FailingStore());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SettingsDialog(settings: settings)),
        ),
      );
      expect(find.textContaining("Couldn't save"), findsNothing);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.textContaining("Couldn't save"), findsOneWidget);
    });

    testWidgets('no Settings entry without a settings scope', (tester) async {
      await tester.pumpWidget(
        MyLittleCrmApp(
          service: CrmService.inMemory(clock: FixedClock(_now.toUtc())),
          dateLocale: 'en',
        ),
      );
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsNothing);
    });
  });
}

/// Holds each save until [release] is called, counting overlapping saves.
class _GatedStore implements SettingsStore {
  final saved = <AppSettings>[];
  final _gates = <Completer<void>>[];
  var running = 0;
  var maxRunning = 0;

  void release() => _gates.removeAt(0).complete();

  @override
  Future<AppSettings> load() async => AppSettings.defaults;
  @override
  Future<void> save(AppSettings settings) async {
    running++;
    if (running > maxRunning) maxRunning = running;
    final gate = Completer<void>();
    _gates.add(gate);
    await gate.future;
    saved.add(settings);
    running--;
  }
}

class _FlakyStore extends MemorySettingsStore {
  var fail = false;
  @override
  Future<void> save(AppSettings settings) =>
      fail ? Future.error(StateError('disk full')) : super.save(settings);
}

class _FailingStore implements SettingsStore {
  @override
  Future<AppSettings> load() => throw StateError('unreadable');
  @override
  Future<void> save(AppSettings settings) => throw StateError('read-only');
}
