import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app_bootstrap.dart';
import 'core/log.dart';
import 'demo/demo_mode.dart';
import 'features/reminders/reminder_reconciler.dart';
import 'features/reminders/reminders.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  final navigatorKey = GlobalKey<NavigatorState>();
  ReminderReconciler? reminders;
  // Startup (opening the database, seeding the demo) happens inside the app,
  // so a failure shows an error with Retry instead of no screen (#72). The
  // demo (and every web build) uses a fresh in-memory database, never the
  // real ledger: see AppBootstrap.openLedger.
  runApp(
    AppBootstrap(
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
          );
          unawaited(startReminders(started, navigatorKey));
        },
      ],
      // onReady has always run by the time the app is shown.
      wrapApp: (service, app) =>
          RemindersScope(reminders: reminders!, child: app),
    ),
  );
}
