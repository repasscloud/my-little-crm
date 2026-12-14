import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/clock.dart';
import 'data/local/app_database.dart';
import 'data/local/interaction_repository.dart';
import 'data/local/party_repository.dart';
import 'data/local/settings_store.dart';
import 'demo/demo_data.dart';
import 'demo/demo_mode.dart';
import 'domain/crm_service.dart';
import 'features/reminders/reminder_reconciler.dart';
import 'features/reminders/reminders.dart';
import 'features/settings/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The demo (and every web build) never touches the real ledger: it gets a
  // fresh in-memory database, seeded with sample records, on each launch.
  final database = isDemoMode
      ? await AppDatabase.inMemory()
      : await AppDatabase.open();
  final service = CrmService(
    parties: LocalPartyRepository(database),
    interactions: LocalInteractionRepository(database),
    clock: const SystemClock(),
  );
  if (isDemoMode) await seedDemoLedger(service);
  // Local preferences (#109); the demo keeps them in memory only.
  final settings = SettingsController(
    await createSettingsStore(demo: isDemoMode),
  );
  await settings.load();
  // Reminders start alongside the app and never block startup (#43).
  final reminders = ReminderReconciler(
    service: service,
    scheduler: createReminderScheduler(demo: isDemoMode),
    settings: settings,
  );
  final navigatorKey = GlobalKey<NavigatorState>();
  runApp(
    SettingsScope(
      settings: settings,
      child: RemindersScope(
        reminders: reminders,
        child: MyLittleCrmApp(
          service: service,
          demo: isDemoMode,
          navigatorKey: navigatorKey,
        ),
      ),
    ),
  );
  unawaited(startReminders(reminders, navigatorKey));
}
