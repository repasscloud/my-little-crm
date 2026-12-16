import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/app_version.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/settings.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/reminders/reminder_reconciler.dart';
import 'package:my_little_crm/features/reminders/reminder_scheduler.dart';
import 'package:my_little_crm/features/reminders/reminders.dart';
import 'package:my_little_crm/features/settings/settings.dart';

import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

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

    test('an unchanged update, then a changed one, is saved (#121)', () async {
      final store = MemorySettingsStore();
      final settings = SettingsController(store);
      await settings.load();
      await settings.update(settings.value);
      await settings.update(const AppSettings(showReminderDetails: false));
      expect(store.value, const AppSettings(showReminderDetails: false));
      settings.update(settings.value); // not awaited
      await settings.update(AppSettings.defaults);
      expect(store.value, AppSettings.defaults);
      expect(store.saves, 2);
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
    Future<void> drain(_GatedStore store, Future<void> done) async {
      var finished = false;
      unawaited(done.whenComplete(() => finished = true));
      while (!finished) {
        await _settle();
        if (store.waiting) store.release();
      }
    }

    test(
      'rapid toggles save one at a time and persist the last choice',
      () async {
        for (final count in [4, 5]) {
          final store = _GatedStore();
          final settings = SettingsController(store);
          var show = true;
          final updates = [
            for (var i = 0; i < count; i++)
              settings.update(AppSettings(showReminderDetails: show = !show)),
          ];
          expect(store.running, 1);
          await drain(store, Future.wait(updates));
          expect(store.maxRunning, 1);
          expect(store.stored, settings.value, reason: '$count toggles');
          expect(settings.value.showReminderDetails, count.isEven);
          // The first save, then at most one more for the latest value.
          expect(store.saved, hasLength(count.isEven ? 2 : 1));
          expect(settings.saveFailed, isFalse);
        }
      },
    );

    test('any mix of unchanged and changed updates, idle or saving, ends '
        'with the last value stored', () async {
      final random = Random(121);
      for (var round = 0; round < 200; round++) {
        final store = _GatedStore();
        final settings = SettingsController(store);
        await settings.load();
        Future<void> last = Future.value();
        for (var step = random.nextInt(8); step >= 0; step--) {
          final next = switch (random.nextInt(3)) {
            0 => settings.value, // unchanged
            1 => AppSettings.defaults,
            _ => const AppSettings(showReminderDetails: false),
          };
          last = settings.update(next);
          if (random.nextBool()) await drain(store, last); // idle again
        }
        await drain(store, last);
        expect(store.maxRunning, lessThanOrEqualTo(1), reason: 'round $round');
        expect(store.stored, settings.value, reason: 'round $round');
        // Nothing was saved that did not differ from what was stored.
        var stored = AppSettings.defaults;
        for (final saved in store.saved) {
          expect(saved, isNot(stored), reason: 'round $round');
          stored = saved;
        }
      }
    });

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
    late ManualClock clock;
    late FakeReminderScheduler scheduler;
    late SettingsController settings;
    late ReminderReconciler reminders;

    setUp(() {
      clock = ManualClock(_now.toUtc());
      service = CrmService.inMemory(clock: clock);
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

    test('hiding details also redacts a due reminder that is still pending '
        '(#121)', () async {
      final id = (await service.createInteraction(
        CreateInteractionCommand(
          partyName: 'BrightSure',
          summary: 'Ask about the claim',
          followUpDueAt: DateTime(2026, 11, 15, 13).toUtc(),
          followUpHasTime: true,
        ),
      )).id;
      await reminders.start();
      expect(scheduler.forInteraction(id)!.title, 'BrightSure');

      // Due, but not delivered yet (Android schedules inexactly).
      clock.advance(const Duration(hours: 1, minutes: 5));
      await reminders.reconcile();
      expect(scheduler.forInteraction(id)!.title, 'BrightSure');

      await settings.update(const AppSettings(showReminderDetails: false));
      await _settle();
      final hidden = scheduler.forInteraction(id)!;
      expect(hidden.title, genericReminderTitle);
      expect(hidden.body, genericReminderBody);
      expect('${hidden.title} ${hidden.body}', isNot(contains('BrightSure')));
      expect(hidden.fireAt, clock.now().add(lateReminderDelay));
      expect(scheduler.scheduled, hasLength(1));

      // Once redacted it is kept as it is until delivered.
      final scheduledOnce = Map.of(scheduler.scheduled);
      clock.advance(const Duration(seconds: 1));
      await reminders.reconcile();
      expect(scheduler.scheduled, scheduledOnce);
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

    testWidgets('Appearance switches at once, is saved, and System follows '
        'the device', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final store = MemorySettingsStore();
      await tester.pumpWidget(
        SettingsScope(
          settings: SettingsController(store),
          child: MyLittleCrmApp(service: CrmService.inMemory()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      Brightness shown() =>
          Theme.of(tester.element(find.byType(SettingsDialog))).brightness;
      expect(shown(), Brightness.dark);
      for (final (label, appearance, brightness) in [
        ('Light', AppAppearance.light, Brightness.light),
        ('Dark', AppAppearance.dark, Brightness.dark),
        ('System', AppAppearance.system, Brightness.dark),
      ]) {
        await tester.tap(find.byKey(const Key('settings-appearance')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(shown(), brightness, reason: label);
        expect(store.value.appearance, appearance);
      }
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(shown(), Brightness.light);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the version, and Contact support opens an email', (
      tester,
    ) async {
      final launcher = _FakeLauncher();
      UrlLauncherPlatform.instance = launcher;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsDialog(
              settings: SettingsController(MemorySettingsStore()),
            ),
          ),
        ),
      );
      final [version, build] = appVersion.split('+');
      expect(find.text('Version $version ($build)'), findsOneWidget);

      final contact = find.text('Contact support');
      await tester.ensureVisible(contact);
      await tester.tap(contact);
      await tester.pumpAndSettle();
      expect(launcher.opened, [
        'mailto:hello@repasscloud.com?subject=My%20Little%20CRM%20Support',
      ]);
      expect(find.textContaining("Couldn't open"), findsNothing);

      // No email app: the address is still there to copy.
      for (final failure in [false, null]) {
        launcher.result = failure;
        await tester.tap(contact);
        await tester.pumpAndSettle();
        expect(
          find.text(
            "Couldn't open an email app. Write to hello@repasscloud.com.",
          ),
          findsOneWidget,
        );
      }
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

/// Records what is opened. A null [result] fails like a missing plugin.
class _FakeLauncher extends UrlLauncherPlatform {
  final opened = <String>[];
  bool? result = true;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return result ?? (throw StateError('no handler'));
  }
}

/// Holds each save until [release] is called, counting overlapping saves.
class _GatedStore implements SettingsStore {
  final saved = <AppSettings>[];
  final _gates = <Completer<void>>[];
  var running = 0;
  var maxRunning = 0;

  AppSettings get stored => saved.isEmpty ? AppSettings.defaults : saved.last;
  bool get waiting => _gates.isNotEmpty;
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
