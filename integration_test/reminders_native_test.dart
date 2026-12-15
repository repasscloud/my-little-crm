// Manual smoke test of the native reminder scheduler (#43). Run it only on a
// disposable iOS simulator or Android emulator, never on the macOS app (it
// would use the real app's notification settings):
//
//     flutter test integration_test/reminders_native_test.dart -d <simulator>
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_little_crm/features/reminders/local_notification_scheduler.dart';
import 'package:my_little_crm/features/reminders/reminder_scheduler.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'initialises, schedules, lists and cancels a reminder',
    (tester) async {
      final scheduler = LocalNotificationScheduler();
      await scheduler.initialize();
      expect(scheduler.timeZone, isNotEmpty);
      // Reading the permission never prompts.
      final granted =
          await scheduler.permission() == ReminderPermission.granted;
      final fireAt = DateTime.now().toUtc().add(const Duration(hours: 1));
      const id = 424242;
      await scheduler.schedule(
        ScheduledReminder(
          id: id,
          interactionId: 'smoke',
          title: 'Fictional Party',
          body: 'Smoke-test reminder',
          fireAt: fireAt,
          wallClock: false,
          payload: 'smoke|at:${fireAt.toIso8601String()}|x',
        ),
      );
      final pending = await scheduler.pending();
      final mine = pending.where((p) => p.id == id);
      debugPrint('Pending after schedule: ${mine.map((p) => p.payload)}');
      if (granted) {
        expect(mine.single.payload, startsWith('smoke|'));
      } else {
        // iOS drops requests while notifications are not allowed, which is
        // why the reconciler only schedules once permission is granted.
        debugPrint('Notifications not allowed: nothing kept, as expected.');
      }
      await scheduler.cancel(id);
      expect((await scheduler.pending()).where((p) => p.id == id), isEmpty);
      expect(await scheduler.launchPayload(), isNull);
    },
    skip:
        kIsWeb ||
        !{
          TargetPlatform.iOS,
          TargetPlatform.android,
        }.contains(defaultTargetPlatform),
  );
}
