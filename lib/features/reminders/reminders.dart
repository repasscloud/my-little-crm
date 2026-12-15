import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../domain/crm_service.dart';
import '../parties/party_history_screen.dart';
import 'local_notification_scheduler.dart';
import 'reminder_reconciler.dart';
import 'reminder_scheduler.dart';

/// The scheduler for this build. The demo (and so every web build) and
/// platforms without scheduled local notifications (Linux, Windows; see
/// docs/PLATFORM-SETTINGS.md) get [NoopReminderScheduler]: they never ask for
/// permission or schedule anything.
ReminderScheduler createReminderScheduler({
  required bool demo,
  bool web = kIsWeb,
  TargetPlatform? platform,
}) {
  if (demo || web) return const NoopReminderScheduler();
  return switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS => LocalNotificationScheduler(),
    _ => const NoopReminderScheduler(),
  };
}

/// Starts reminders after the app is running: initialises and reconciles,
/// then opens the record of a notification that launched the app or is
/// tapped later. Never throws, so it cannot block or break startup.
Future<void> startReminders(
  ReminderReconciler reminders,
  GlobalKey<NavigatorState> navigatorKey,
) async {
  try {
    await reminders.start();
    if (!reminders.active) return;
    final scheduler = reminders.scheduler;
    scheduler.taps.listen(
      (payload) => openReminder(reminders.service, navigatorKey, payload),
    );
    final launch = await scheduler.launchPayload();
    if (launch != null) {
      await openReminder(reminders.service, navigatorKey, launch);
    }
  } catch (error, stack) {
    debugPrint('Reminders failed to start: $error\n$stack');
  }
}

/// Opens the party history with the reminded interaction highlighted.
Future<void> openReminder(
  CrmService service,
  GlobalKey<NavigatorState> navigatorKey,
  String payload,
) async {
  final id = reminderPayloadInteraction(payload);
  if (id == null) return;
  var navigator = navigatorKey.currentState;
  for (var i = 0; navigator == null && i < 10; i++) {
    await WidgetsBinding.instance.endOfFrame;
    navigator = navigatorKey.currentState;
  }
  if (navigator == null) return;
  final item = await service.getInteraction(id);
  final party = item == null ? null : await service.parties.get(item.partyId);
  if (!navigator.mounted) return;
  if (item == null || party == null) {
    ScaffoldMessenger.maybeOf(navigator.context)?.showSnackBar(
      const SnackBar(content: Text('That follow-up no longer exists.')),
    );
    return;
  }
  // Not awaited: the route's future only completes when it is closed.
  unawaited(
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PartyHistoryScreen(service: service, party: party, highlight: id),
      ),
    ),
  );
}

/// Makes the reminders available to screens (the follow-ups hint).
class RemindersScope extends InheritedNotifier<ReminderReconciler> {
  const RemindersScope({
    super.key,
    required ReminderReconciler reminders,
    required super.child,
  }) : super(notifier: reminders);

  static ReminderReconciler? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RemindersScope>()?.notifier;
}

/// Shown on the follow-ups screen when reminders are due but notifications
/// are not allowed, with a way to ask again. Dismissable for the session.
class ReminderPermissionHint extends StatelessWidget {
  const ReminderPermissionHint({super.key});

  @override
  Widget build(BuildContext context) {
    final reminders = RemindersScope.maybeOf(context);
    if (reminders == null || !reminders.blocked || reminders.hintDismissed) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_off_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Reminders are off. Allow notifications to be reminded '
                    'when follow-ups are due. If you have turned them off, '
                    'turn them on again in Settings.',
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  onPressed: reminders.dismissHint,
                  child: const Text('Not now'),
                ),
                TextButton(
                  onPressed: reminders.openSettings,
                  child: const Text('Settings'),
                ),
                TextButton(
                  onPressed: reminders.requestPermission,
                  child: const Text('Allow notifications'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
