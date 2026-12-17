import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app_bootstrap.dart';
import 'core/log.dart';
import 'data/local/settings_store.dart';
import 'demo/demo_mode.dart';
import 'features/intro/intro.dart';
import 'features/licences/licences.dart';
import 'features/reminders/reminder_reconciler.dart';
import 'features/reminders/reminders.dart';
import 'features/settings/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  registerThirdPartyNotices();
  final navigatorKey = GlobalKey<NavigatorState>();
  ReminderReconciler? reminders;
  // Local preferences first (#109): they decide whether the intro is shown,
  // and reminders start with them. Neither call ever throws; the demo keeps
  // them in memory only.
  final settings = SettingsController(
    await createSettingsStore(demo: isDemoMode),
  );
  await settings.load();
  // Startup (opening the database, seeding the demo) happens inside the app,
  // so a failure shows an error with Retry instead of no screen (#72). The
  // demo (and every web build) uses a fresh in-memory database, never the
  // real ledger: see AppBootstrap.openLedger.
  runApp(
    IntroGate(
      settings: settings,
      enabled: !isDemoMode,
      child: AppBootstrap(
        demo: isDemoMode,
        navigatorKey: navigatorKey,
        onReady: [
          // Reminders start with the service AppBootstrap built, and never
          // block or fail startup (#43): startReminders is not awaited and
          // never throws.
          (service) async {
            final started = reminders = ReminderReconciler(
              service: service,
              scheduler: createReminderScheduler(demo: isDemoMode),
              settings: settings,
            );
            unawaited(startReminders(started, navigatorKey));
          },
        ],
        // onReady has always run by the time the app is shown.
        wrapApp: (service, app) => SettingsScope(
          settings: settings,
          child: RemindersScope(reminders: reminders!, child: app),
        ),
      ),
    ),
  );
}
