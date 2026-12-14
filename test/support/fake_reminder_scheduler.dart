import 'dart:async';

import 'package:my_little_crm/features/reminders/reminder_scheduler.dart';

/// An in-memory [ReminderScheduler] that records what it was asked to do.
class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({
    this.granted = false,
    this.grantOnRequest = true,
    this.timeZone = 'Australia/Sydney',
    this.failInitialize = false,
  });

  /// Current permission; [requestPermission] sets it to [grantOnRequest].
  bool granted;
  bool grantOnRequest;
  bool failInitialize;
  @override
  String timeZone;

  /// The zone [refreshTimeZone] will report next (a device zone change).
  String? deviceTimeZone;

  final Map<int, ScheduledReminder> scheduled = {};

  /// Delivers every scheduled reminder due by [now], as the platform does:
  /// a delivered one-shot notification leaves the pending list.
  void deliverDue(DateTime now) =>
      scheduled.removeWhere((_, r) => !r.fireAt.isAfter(now));

  /// Entries left over from an earlier run (cold start), by id.
  final Map<int, String?> stale = {};
  int permissionRequests = 0;
  int scheduleCalls = 0;
  final List<int> cancelled = [];
  String? launch;
  final _taps = StreamController<String>.broadcast();

  void tap(String payload) => _taps.add(payload);

  @override
  bool get supported => true;
  @override
  Future<void> initialize() async {
    if (failInitialize) throw StateError('No notification service');
  }

  @override
  Future<String> refreshTimeZone() async =>
      timeZone = deviceTimeZone ?? timeZone;
  @override
  Future<ReminderPermission> permission() async =>
      granted ? ReminderPermission.granted : ReminderPermission.notGranted;
  @override
  Future<ReminderPermission> requestPermission() async {
    permissionRequests++;
    granted = grantOnRequest;
    return permission();
  }

  @override
  Future<void> openSettings() async {}
  @override
  Future<List<PendingReminder>> pending() async => [
    for (final e in stale.entries) PendingReminder(e.key, e.value),
    for (final r in scheduled.values) PendingReminder(r.id, r.payload),
  ];
  @override
  Future<void> schedule(ScheduledReminder reminder) async {
    scheduleCalls++;
    stale.remove(reminder.id);
    scheduled[reminder.id] = reminder;
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    stale.remove(id);
    scheduled.remove(id);
  }

  @override
  Future<String?> launchPayload() async => launch;
  @override
  Stream<String> get taps => _taps.stream;

  ScheduledReminder? forInteraction(String id) =>
      scheduled.values.where((r) => r.interactionId == id).firstOrNull;
}
