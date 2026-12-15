import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/l10n.dart';
import 'reminder_scheduler.dart';

/// Schedules reminders with flutter_local_notifications on Android, iOS and
/// macOS (see docs/PLATFORM-SETTINGS.md for setup and limits).
class LocalNotificationScheduler implements ReminderScheduler {
  LocalNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();
  var _timeZone = 'UTC';

  /// The channel's name shows in Android's own settings, so it follows the
  /// device's language, not the one chosen in the app.
  static NotificationDetails get _details {
    final l10n = l10nFor(null);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'follow_up_reminders',
        l10n.reminderChannel,
        channelDescription: l10n.reminderChannelNote,
        category: AndroidNotificationCategory.reminder,
        // Hides the text on a secure lock screen.
        visibility: NotificationVisibility.private,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
    );
  }

  @override
  bool get supported => true;

  @override
  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    await refreshTimeZone();
    // No permission prompt here: it is asked for when a follow-up is saved.
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: darwin,
        macOS: darwin,
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) _taps.add(payload);
      },
    );
  }

  @override
  String get timeZone => _timeZone;

  @override
  Future<String> refreshTimeZone() async {
    try {
      final name = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(name));
      _timeZone = name;
    } catch (error) {
      // Unknown zone name: keep the previous one (UTC at first).
      debugPrint('Could not read the device time zone: $error');
      tz.setLocalLocation(tz.getLocation(_timeZone));
    }
    return _timeZone;
  }

  @override
  Future<ReminderPermission> permission() async {
    final bool? enabled;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        enabled = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.areNotificationsEnabled();
      case TargetPlatform.iOS:
        enabled =
            (await _plugin
                    .resolvePlatformSpecificImplementation<
                      IOSFlutterLocalNotificationsPlugin
                    >()
                    ?.checkPermissions())
                ?.isEnabled;
      case TargetPlatform.macOS:
        enabled =
            (await _plugin
                    .resolvePlatformSpecificImplementation<
                      MacOSFlutterLocalNotificationsPlugin
                    >()
                    ?.checkPermissions())
                ?.isEnabled;
      default:
        enabled = false;
    }
    return enabled == true
        ? ReminderPermission.granted
        : ReminderPermission.notGranted;
  }

  @override
  Future<ReminderPermission> requestPermission() async {
    final bool? granted;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      case TargetPlatform.iOS:
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true);
      case TargetPlatform.macOS:
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true);
      default:
        granted = false;
    }
    return granted == true
        ? ReminderPermission.granted
        : ReminderPermission.notGranted;
  }

  @override
  Future<void> openSettings() async {
    await _plugin.openAppNotificationSettings();
  }

  @override
  Future<List<PendingReminder>> pending() async => [
    for (final request in await _plugin.pendingNotificationRequests())
      PendingReminder(request.id, request.payload),
  ];

  @override
  Future<void> schedule(ScheduledReminder reminder) async {
    final at = reminder.fireAt;
    final when = reminder.wallClock
        ? tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour, at.minute)
        : tz.TZDateTime.from(at, tz.local);
    await _plugin.zonedSchedule(
      id: reminder.id,
      title: reminder.title,
      body: reminder.body,
      scheduledDate: when,
      notificationDetails: _details,
      // Inexact: no SCHEDULE_EXACT_ALARM permission needed. A reminder may
      // arrive some minutes late on Android, which suits a follow-up.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: reminder.payload,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    return details!.notificationResponse?.payload;
  }

  @override
  Stream<String> get taps => _taps.stream;
}
