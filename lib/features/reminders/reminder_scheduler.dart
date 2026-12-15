import 'dart:async';

/// One local notification for an open follow-up (#43).
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.interactionId,
    required this.title,
    required this.body,
    required this.fireAt,
    required this.wallClock,
    required this.payload,
  });

  /// Platform notification id, derived from [interactionId]
  /// (see `reminderIdFor`).
  final int id;
  final String interactionId;
  final String title;
  final String body;

  /// When [wallClock] is false, a UTC instant (timed follow-ups). When true,
  /// the year, month, day, hour and minute are a wall-clock time in the
  /// scheduler's current time zone (all-day follow-ups at 09:00).
  final DateTime fireAt;
  final bool wallClock;

  /// Returned when the notification is tapped, and read back from the
  /// platform's pending list to see whether it is still current. Starts with
  /// the interaction id; see [reminderPayloadInteraction].
  final String payload;
}

/// The interaction id carried by a reminder [payload], or null if the
/// payload is not one of ours.
String? reminderPayloadInteraction(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  final id = payload.split('|').first;
  return id.isEmpty ? null : id;
}

/// A notification the platform still has scheduled.
class PendingReminder {
  const PendingReminder(this.id, this.payload);
  final int id;
  final String? payload;
}

enum ReminderPermission { granted, notGranted }

/// Schedules local notifications. Implementations: `LocalNotificationScheduler`
/// (flutter_local_notifications), [NoopReminderScheduler] (web demo, demo mode
/// and platforms without scheduled notifications) and a fake in tests.
abstract interface class ReminderScheduler {
  /// Whether this scheduler can deliver anything at all.
  bool get supported;

  /// Sets up the platform plugin. May throw; callers must not let a failure
  /// block startup.
  Future<void> initialize();

  /// IANA name of the time zone wall-clock reminders are scheduled in.
  String get timeZone;

  /// Re-reads the device time zone (after resume); returns [timeZone].
  Future<String> refreshTimeZone();

  /// The current permission, without prompting.
  Future<ReminderPermission> permission();

  /// Prompts for permission where the platform still allows a prompt.
  Future<ReminderPermission> requestPermission();

  /// Opens the system notification settings for the app, if possible.
  Future<void> openSettings();

  Future<List<PendingReminder>> pending();

  /// Schedules [reminder], replacing any pending one with the same id.
  Future<void> schedule(ScheduledReminder reminder);
  Future<void> cancel(int id);

  /// The payload of the notification that launched the app, if any.
  Future<String?> launchPayload();

  /// Payloads of notifications tapped while the app is running.
  Stream<String> get taps;
}

/// Does nothing. The demo never asks for permission or schedules anything.
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();
  @override
  bool get supported => false;
  @override
  Future<void> initialize() async {}
  @override
  String get timeZone => 'UTC';
  @override
  Future<String> refreshTimeZone() async => timeZone;
  @override
  Future<ReminderPermission> permission() async =>
      ReminderPermission.notGranted;
  @override
  Future<ReminderPermission> requestPermission() async =>
      ReminderPermission.notGranted;
  @override
  Future<void> openSettings() async {}
  @override
  Future<List<PendingReminder>> pending() async => const [];
  @override
  Future<void> schedule(ScheduledReminder reminder) async {}
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<String?> launchPayload() async => null;
  @override
  Stream<String> get taps => const Stream.empty();
}
