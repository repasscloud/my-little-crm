import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/l10n.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../../domain/settings.dart';
import 'reminder_scheduler.dart';

/// Wall-clock time at which all-day follow-ups remind, on their due day.
const allDayReminderHour = 9;

/// iOS keeps only 64 pending notifications per app (Samsung caps alarms at
/// 500), so only the soonest reminders are scheduled; the rest follow as
/// earlier ones fire or are completed.
const maxScheduledReminders = 60;

/// The most notifications kept pending at once, counting overdue ones not
/// yet delivered: iOS's per-app limit.
const maxPendingReminders = 64;

/// How long a pending reminder whose time has passed is left for the
/// platform to deliver. Android schedules inexactly (and Doze can defer
/// alarms), so an overdue entry may still be on its way; it is cancelled
/// only when its follow-up is completed, deleted or rescheduled, or once it
/// is this far overdue (so an entry that will never fire cannot hold a slot
/// for ever).
const overdueReminderGrace = Duration(hours: 24);

/// How soon a late reminder fires: one this process held back for lack of
/// room until its time had passed (see [ReminderWindow.held]).
const lateReminderDelay = Duration(seconds: 5);

/// While undelivered overdue entries keep the window from holding every
/// reminder it should, the reconciler checks again at least this often, so
/// slots the platform frees by delivering are reused promptly.
const constrainedRetryInterval = Duration(minutes: 5);

/// What a reminder says in English when details are hidden (#109); the app's
/// other languages have their own (`reminderTitle`, `reminderBody`).
const genericReminderTitle = 'Follow-up due';
const genericReminderBody = 'Open My Little CRM to see details.';

/// The payload's last part: a hash of the shown text, so any change to it
/// (including showing or hiding details) is detected.
String _textKey(String title, String body) =>
    _fnv1a('$title\n$body').toRadixString(36);

const _maxTitle = 60;
const _maxBody = 120;

/// A stable 31-bit notification id for an interaction UUID: FNV-1a over its
/// UTF-16 code units, masked to a positive 31-bit int (Android ids are Java
/// ints).
///
/// Two UUIDs can share a hash. [buildReminders] resolves that by visiting
/// interactions in id order and taking the next free id (linear probing), so
/// the assignment is deterministic for a given set of follow-ups.
int reminderIdFor(String interactionId) => _fnv1a(interactionId) & 0x7fffffff;

int _fnv1a(String value) {
  var hash = 0x811c9dc5;
  for (final unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}

String _truncate(String value, int max) {
  final text = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.length <= max) return text;
  return '${text.substring(0, max - 1).trimRight()}…';
}

/// The reminders [openFollowUps] should have at [now], as a capped window.
class ReminderWindow {
  const ReminderWindow({
    required this.reminders,
    required this.truncated,
    required this.next,
    this.overdue = const {},
    this.held = const {},
  });

  /// The soonest [maxScheduledReminders] reminders, keyed by notification id.
  final Map<int, ScheduledReminder> reminders;

  /// Whether more reminders are due than the window holds.
  final bool truncated;

  /// The earliest due reminder's fire instant (late reminders aside), or
  /// null when none is ahead. Once it passes, a reconcile lets the next one
  /// into a full window.
  final DateTime? next;

  /// Open follow-ups whose reminder time has passed within
  /// [overdueReminderGrace]: interaction id to the payload prefix
  /// (`id|when|`) a still-pending notification for it would carry. Such an
  /// entry may not have been delivered yet, so it is kept.
  final Map<String, String> overdue;

  /// Payload prefixes (`id|when|`) of the reminders left out of the window
  /// for lack of room. They were never scheduled, so if one is still left out
  /// when its time passes, it is late: pass it back as `late` and it fires
  /// [lateReminderDelay] after the next reconcile that has room for it.
  final Set<String> held;
}

/// The reminders [openFollowUps] should have at [now]: one per follow-up
/// whose reminder time is still ahead, keyed by notification id. See
/// [buildReminderWindow].
Map<int, ScheduledReminder> buildReminders({
  required Iterable<Interaction> openFollowUps,
  required Map<PartyId, String> partyNames,
  required DateTime now,
  required String timeZone,
  int Function(String interactionId) idFor = reminderIdFor,
  bool showDetails = true,
  AppLocalizations? l10n,
}) => buildReminderWindow(
  openFollowUps: openFollowUps,
  partyNames: partyNames,
  now: now,
  timeZone: timeZone,
  idFor: idFor,
  showDetails: showDetails,
  l10n: l10n,
).reminders;

/// The reminders [openFollowUps] should have at [now]: one per follow-up
/// whose reminder time is still ahead, keeping only the soonest
/// [limit] (at most [maxScheduledReminders]). Ids in [reserved] (held by
/// overdue entries that are kept) are not assigned. Overdue follow-ups whose
/// payload prefix is in [late] (held back earlier and never scheduled) are
/// candidates too, firing [lateReminderDelay] after [now]; they sort first.
///
/// Timed follow-ups fire at their due instant. All-day ones fire at
/// [allDayReminderHour] local time on the due day, scheduled as a wall-clock
/// time in [timeZone], so a time-zone change reschedules them.
///
/// The text is only the party name and the summary, truncated: notifications
/// can show on a lock screen. With [showDetails] off it is only
/// [genericReminderTitle] and [genericReminderBody]; the payload still
/// carries the interaction id, so a tap opens the record.
ReminderWindow buildReminderWindow({
  required Iterable<Interaction> openFollowUps,
  required Map<PartyId, String> partyNames,
  required DateTime now,
  required String timeZone,
  int Function(String interactionId) idFor = reminderIdFor,
  int limit = maxScheduledReminders,
  Set<int> reserved = const {},
  Set<String> late = const {},
  bool showDetails = true,
  AppLocalizations? l10n,
}) {
  final words = l10n ?? englishL10n;
  final overdue = <String, String>{};
  final prefixes = <String, String>{};
  final lateIds = <String>{};
  final candidates = <ScheduledReminder>[];
  final instants = <String, DateTime>{};
  for (final item in openFollowUps) {
    final followUp = item.followUp;
    if (followUp == null || followUp.status != FollowUpStatus.open) continue;
    final DateTime fireAt;
    final DateTime instant;
    final String when;
    if (followUp.hasTime) {
      fireAt = followUp.dueAt.toUtc();
      instant = fireAt;
      when = 'at:${fireAt.toIso8601String()}';
    } else {
      final day = followUp.dueAt.toLocal();
      fireAt = DateTime(day.year, day.month, day.day, allDayReminderHour);
      instant = fireAt;
      when =
          'day:${fireAt.year}-${fireAt.month}-${fireAt.day}'
          'T$allDayReminderHour:00@$timeZone';
    }
    final prefix = '${item.id}|$when|';
    var isLate = false;
    if (!instant.isAfter(now)) {
      if (!instant.isAfter(now.subtract(overdueReminderGrace))) continue;
      if (!late.contains(prefix)) {
        overdue[item.id] = prefix;
        continue;
      }
      isLate = true;
    }
    final title = showDetails
        ? _truncate(partyNames[item.partyId] ?? words.followUp, _maxTitle)
        : words.reminderTitle;
    final body = showDetails
        ? _truncate(item.summary, _maxBody)
        : words.reminderBody;
    final text = _textKey(title, body);
    // A late reminder keeps its original payload, so once scheduled it is
    // recognised as an overdue entry and kept until delivered.
    final at = isLate ? now.toUtc().add(lateReminderDelay) : fireAt;
    if (isLate) lateIds.add(item.id);
    prefixes[item.id] = prefix;
    instants[item.id] = isLate ? at : instant;
    candidates.add(
      ScheduledReminder(
        id: 0,
        interactionId: item.id,
        title: title,
        body: body,
        fireAt: at,
        wallClock: !isLate && !followUp.hasTime,
        payload: '$prefix$text',
      ),
    );
  }
  candidates.sort((a, b) {
    final byTime = instants[a.interactionId]!.compareTo(
      instants[b.interactionId]!,
    );
    return byTime != 0 ? byTime : a.interactionId.compareTo(b.interactionId);
  });
  final ahead = candidates.where((r) => !lateIds.contains(r.interactionId));
  final next = ahead.isEmpty ? null : instants[ahead.first.interactionId];
  final truncated = candidates.length > limit;
  final held = {
    for (final r in candidates.skip(limit)) prefixes[r.interactionId]!,
  };
  final kept = candidates.take(limit).toList()
    ..sort((a, b) => a.interactionId.compareTo(b.interactionId));
  final result = <int, ScheduledReminder>{};
  for (final r in kept) {
    var id = idFor(r.interactionId);
    while (result.containsKey(id) || reserved.contains(id)) {
      id = (id + 1) & 0x7fffffff;
    }
    result[id] = ScheduledReminder(
      id: id,
      interactionId: r.interactionId,
      title: r.title,
      body: r.body,
      fireAt: r.fireAt,
      wallClock: r.wallClock,
      payload: r.payload,
    );
  }
  return ReminderWindow(
    reminders: result,
    truncated: truncated,
    next: next,
    overdue: overdue,
    held: held,
  );
}

/// Keeps the platform's scheduled notifications in step with the open
/// follow-ups (#43): at start, on every service revision and on resume (when
/// the time zone may have changed). It schedules new reminders, reschedules
/// changed ones and cancels those that were completed, deleted or changed.
/// A pending reminder whose time has passed is left for the platform to
/// deliver (Android delivers inexactly) unless its follow-up changed or it is
/// more than [overdueReminderGrace] overdue.
///
/// When more reminders are due than the platform can hold, only the soonest
/// [maxScheduledReminders] are scheduled, and a one-shot timer reconciles
/// just after the earliest of them fires, so the window moves forward while
/// the app runs. While it is closed, the window moves at the next launch or
/// resume.
///
/// It never prompts at start. The first time a revision adds a reminder, it
/// asks for permission once per session; after that, the follow-ups screen
/// shows a hint with a way to ask again.
class ReminderReconciler extends ChangeNotifier {
  ReminderReconciler({
    required this.service,
    required this.scheduler,
    this.settings,
  });

  final CrmService service;
  final ReminderScheduler scheduler;

  /// The preferences; a change (showing or hiding details, #109) reschedules
  /// pending reminders with the new text. Null means the defaults.
  final ValueListenable<AppSettings>? settings;

  bool get _showDetails =>
      (settings?.value ?? AppSettings.defaults).showReminderDetails;

  AppLifecycleListener? _lifecycle;
  Set<String>? _known;
  var _requested = false;
  var _started = false;
  var _disposed = false;
  Future<void>? _running;
  var _rerun = false;
  var _rerunMayRequest = false;
  var _rerunRefreshZone = false;
  Timer? _advance;

  /// Prefixes of reminders the last reconcile left out for lack of room
  /// (never scheduled by this process); see [ReminderWindow.held].
  Set<String> _held = const {};

  /// Whether reminders are working: the scheduler initialised and the
  /// platform supports them.
  bool get active => _active;
  var _active = false;

  ReminderPermission? get permission => _permission;
  ReminderPermission? _permission;

  /// Whether there are reminders to deliver but no permission to do so.
  bool get blocked =>
      _active && _permission == ReminderPermission.notGranted && _wanted > 0;
  var _wanted = 0;

  /// Initialises the scheduler and reconciles. Never throws: a failure is
  /// logged and reminders stay off for this session.
  Future<void> start() async {
    if (_started || !scheduler.supported) return;
    _started = true;
    try {
      await scheduler.initialize();
    } catch (error, stack) {
      debugPrint('Reminders unavailable: $error\n$stack');
      return;
    }
    if (_disposed) return;
    _active = true;
    service.revision.addListener(_onRevision);
    settings?.addListener(_onSettings);
    _lifecycle = AppLifecycleListener(
      onResume: () => reconcile(refreshTimeZone: true),
    );
    await reconcile();
  }

  void _onRevision() => reconcile(mayRequest: true);
  void _onSettings() => reconcile();

  /// Asks for permission again (the hint's button), then reconciles.
  Future<void> requestPermission() async {
    if (!_active) return;
    try {
      _permission = await scheduler.requestPermission();
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
    }
    _requested = true;
    if (!_disposed) notifyListeners();
    await reconcile();
  }

  /// Whether the user put the permission hint away for this session.
  bool get hintDismissed => _hintDismissed;
  var _hintDismissed = false;
  void dismissHint() {
    _hintDismissed = true;
    notifyListeners();
  }

  Future<void> openSettings() async {
    try {
      await scheduler.openSettings();
    } catch (error) {
      debugPrint('Could not open notification settings: $error');
    }
  }

  /// Runs one reconciliation at a time; calls made meanwhile are coalesced
  /// into one more run afterwards.
  Future<void> reconcile({
    bool mayRequest = false,
    bool refreshTimeZone = false,
  }) {
    if (!_active || _disposed) return Future.value();
    if (_running != null) {
      _rerun = true;
      _rerunMayRequest |= mayRequest;
      _rerunRefreshZone |= refreshTimeZone;
      return _running!;
    }
    return _running = _loop(mayRequest, refreshTimeZone);
  }

  Future<void> _loop(bool mayRequest, bool refreshZone) async {
    try {
      while (true) {
        try {
          await _reconcileOnce(mayRequest, refreshZone);
        } catch (error, stack) {
          debugPrint('Reminder reconciliation failed: $error\n$stack');
        }
        if (!_rerun || _disposed) break;
        mayRequest = _rerunMayRequest;
        refreshZone = _rerunRefreshZone;
        _rerun = _rerunMayRequest = _rerunRefreshZone = false;
      }
    } finally {
      _running = null;
    }
  }

  Future<void> _reconcileOnce(bool mayRequest, bool refreshZone) async {
    final zone = refreshZone
        ? await scheduler.refreshTimeZone()
        : scheduler.timeZone;
    final items = await service.outstandingFollowUps();
    final parties = await service.parties.list();
    final now = service.clock.now();
    final partyNames = {for (final p in parties) p.id: p.name};
    final showDetails = _showDetails;
    final l10n = l10nFor(settings?.value.language);
    var window = buildReminderWindow(
      openFollowUps: items,
      partyNames: partyNames,
      now: now,
      timeZone: zone,
      showDetails: showDetails,
      l10n: l10n,
    );
    final pending = await scheduler.pending();
    // Overdue entries still pending for open, unchanged follow-ups may not
    // have been delivered yet (Android is inexact): keep them, and shrink
    // the window so the total stays within the platform's limit.
    //
    // With details hidden, an overdue entry still pending with the details
    // has not been shown yet, so it must not show them: it is replaced by a
    // generic one that fires late (#121). The replacement matches the generic
    // text, so it is kept from then on.
    final generic = _textKey(l10n.reminderTitle, l10n.reminderBody);
    final overdueKept = <int>{};
    final keptPrefixes = <String>{};
    final redacted = <String>{};
    for (final p in pending) {
      final payload = p.payload;
      final prefix = window.overdue[reminderPayloadInteraction(payload)];
      if (payload != null && prefix != null && payload.startsWith(prefix)) {
        if (!showDetails && payload != '$prefix$generic') {
          redacted.add(prefix);
          continue;
        }
        overdueKept.add(p.id);
        keptPrefixes.add(prefix);
      }
    }
    // Reminders held back for lack of room until their time passed were
    // never scheduled, so they cannot have been delivered: fire them now.
    final late = {
      for (final prefix in window.overdue.values)
        if (_held.contains(prefix) && !keptPrefixes.contains(prefix)) prefix,
      ...redacted.difference(keptPrefixes),
    };
    if (overdueKept.isNotEmpty || late.isNotEmpty) {
      window = buildReminderWindow(
        openFollowUps: items,
        partyNames: partyNames,
        now: now,
        timeZone: zone,
        limit: (maxPendingReminders - overdueKept.length).clamp(
          0,
          maxScheduledReminders,
        ),
        reserved: overdueKept,
        late: late,
        showDetails: showDetails,
        l10n: l10n,
      );
    }
    final desired = window.reminders;
    final interactions = {for (final r in desired.values) r.interactionId};
    final added = _known == null
        ? const <String>{}
        : interactions.difference(_known!);
    _known = interactions;

    var permission = await scheduler.permission();
    if (permission != ReminderPermission.granted &&
        mayRequest &&
        added.isNotEmpty &&
        !_requested) {
      _requested = true;
      permission = await scheduler.requestPermission();
    }
    if (_disposed) return;
    final granted = permission == ReminderPermission.granted;
    _held = granted ? window.held : const {};
    _armAdvance(
      window,
      now,
      granted: granted,
      constrained: overdueKept.isNotEmpty || late.isNotEmpty,
    );
    final changed = permission != _permission || desired.length != _wanted;
    _permission = permission;
    _wanted = desired.length;
    if (changed) notifyListeners();

    final pendingPayloads = <int, String?>{};
    for (final p in pending) {
      if (granted && overdueKept.contains(p.id)) continue;
      pendingPayloads[p.id] = p.payload;
      final want = granted ? desired[p.id] : null;
      if (want == null || want.payload != p.payload) {
        await scheduler.cancel(p.id);
        pendingPayloads.remove(p.id);
      }
    }
    if (!granted) return;
    for (final reminder in desired.values) {
      if (pendingPayloads[reminder.id] == reminder.payload) continue;
      await scheduler.schedule(reminder);
    }
  }

  /// Re-arms the timer that moves a truncated window forward: it reconciles
  /// one second after the earliest due reminder fires. When undelivered
  /// overdue or late entries are taking room ([constrained]), it reconciles
  /// within [constrainedRetryInterval] instead, if that is sooner, so slots
  /// freed by delivery are reused before held reminders fall due.
  void _armAdvance(
    ReminderWindow window,
    DateTime now, {
    required bool granted,
    required bool constrained,
  }) {
    _advance?.cancel();
    _advance = null;
    if (!granted || !window.truncated) return;
    final next = window.next;
    Duration? delay;
    if (next != null) delay = next.difference(now) + const Duration(seconds: 1);
    if (constrained && (delay == null || delay > constrainedRetryInterval)) {
      delay = constrainedRetryInterval;
    }
    if (delay == null) return;
    if (delay.isNegative) delay = Duration.zero;
    _advance = Timer(delay, () {
      _advance = null;
      reconcile();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _advance?.cancel();
    _advance = null;
    service.revision.removeListener(_onRevision);
    settings?.removeListener(_onSettings);
    _lifecycle?.dispose();
    super.dispose();
  }
}
