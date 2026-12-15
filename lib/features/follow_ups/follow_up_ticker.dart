import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/clock.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../../core/log.dart';

/// Open follow-ups, recently completed ones and the party names they show.
class FollowUpData {
  const FollowUpData(this.items, this.partyNames, {this.completed = const []});
  final List<Interaction> items;
  final Map<PartyId, String> partyNames;

  /// Follow-ups completed in the last 14 days, most recently completed
  /// first (bounded; see [CrmService.recentlyCompletedFollowUps], #101).
  final List<Interaction> completed;
}

/// Open follow-ups grouped by urgency at one instant, so the navigation badge
/// and the follow-ups screen always agree (#68).
class FollowUpSnapshot {
  FollowUpSnapshot(this.data, this.now)
    : groups = {
        for (final urgency in FollowUpUrgency.values)
          urgency:
              data.items
                  .where((i) => i.followUp!.urgency(now) == urgency)
                  .toList()
                ..sort(
                  (a, b) => a.followUp!.effectiveDueAt.compareTo(
                    b.followUp!.effectiveDueAt,
                  ),
                ),
      };
  final FollowUpData data;
  final DateTime now;
  final Map<FollowUpUrgency, List<Interaction>> groups;
  int get overdueCount => groups[FollowUpUrgency.overdue]!.length;
}

/// Keeps a [FollowUpSnapshot] current without polling (#68).
///
/// It reloads on every service revision, and regroups when time crosses the
/// next boundary at which any item could change group: a timed deadline, the
/// end of an all-day item's day, or local midnight (when upcoming items become
/// due today). One [Timer] is armed for that instant, and re-armed after it
/// fires, after each reload and when the app resumes: timers can be late
/// after the device sleeps, and the wall clock may have jumped. The boundary
/// is measured from the snapshot's own instant, so one crossed while grouping
/// is never skipped.
class FollowUpTicker extends ChangeNotifier {
  FollowUpTicker({
    required this.clock,
    required this._load,
    this._changes,
    this.completedWindow,
  }) {
    _changes?.addListener(reload);
    _lifecycle = AppLifecycleListener(onResume: tick);
    reload();
  }

  /// Loads from [service] and reloads whenever it changes.
  factory FollowUpTicker.forService(CrmService service) => FollowUpTicker(
    clock: service.clock,
    changes: service.revision,
    completedWindow: CrmService.recentlyCompletedWindow,
    load: () async {
      final items = await service.outstandingFollowUps();
      final completed = await service.recentlyCompletedFollowUps(
        limit: recentlyCompletedLimit,
      );
      final parties = await service.parties.list();
      return FollowUpData(items, {
        for (final p in parties) p.id: p.name,
      }, completed: completed);
    },
  );

  /// How many completed follow-ups the screen lists.
  static const recentlyCompletedLimit = 20;

  final Clock clock;

  /// How long a completed follow-up stays in [FollowUpData.completed]. The
  /// loaded list is trimmed as time passes and on resume, and the timer is
  /// also armed for the next expiry, so none lingers without a reload (#101).
  /// Null keeps the loaded list as it is.
  final Duration? completedWindow;
  final Future<FollowUpData> Function() _load;
  final Listenable? _changes;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  var _generation = 0;
  var _disposed = false;

  /// The latest grouping; null until the first load finishes.
  FollowUpSnapshot? get snapshot => _snapshot;
  FollowUpSnapshot? _snapshot;

  /// The latest load failure, cleared by the next successful load.
  Object? get error => _error;
  Object? _error;

  int get overdueCount => _snapshot?.overdueCount ?? 0;

  /// Whether a boundary timer is armed (tests).
  @visibleForTesting
  bool get hasPendingTimer => _timer?.isActive ?? false;

  /// Reloads the follow-ups. Results of older, slower loads are dropped.
  Future<void> reload() async {
    final generation = ++_generation;
    try {
      final data = await _load();
      if (_disposed || generation != _generation) return;
      _error = null;
      _snapshot = FollowUpSnapshot(data, clock.now());
    } catch (error, stackTrace) {
      logError('follow_up_ticker: load failed', error, stackTrace);
      if (_disposed || generation != _generation) return;
      _error = error;
    }
    _arm();
    notifyListeners();
  }

  /// Regroups the loaded follow-ups at the current time.
  void tick() {
    if (_disposed) return;
    final data = _snapshot?.data;
    if (data != null) {
      final now = clock.now();
      _snapshot = FollowUpSnapshot(_withoutExpired(data, now), now);
    }
    _arm();
    notifyListeners();
  }

  void _arm() {
    _timer?.cancel();
    _timer = null;
    final snapshot = _snapshot;
    if (snapshot == null) return;
    // From the instant the snapshot was grouped at, not a fresh reading: a
    // boundary crossed since then (or a timer that fired early) must still
    // regroup. If it has already passed, tick straight away.
    final boundary = nextBoundary(
      snapshot.data.items.map((i) => i.followUp!),
      snapshot.now,
    );
    final expiry = _nextExpiry(snapshot.data.completed, snapshot.now);
    final next =
        boundary == null || (expiry != null && expiry.isBefore(boundary))
        ? expiry
        : boundary;
    if (next == null) return;
    final delay = next.difference(clock.now());
    _timer = Timer(delay.isNegative ? Duration.zero : delay, tick);
  }

  /// [data] without completions older than [completedWindow] at [now]. Like
  /// the query, one completed exactly [completedWindow] ago is kept.
  FollowUpData _withoutExpired(FollowUpData data, DateTime now) {
    final window = completedWindow;
    if (window == null) return data;
    final since = now.subtract(window);
    final kept = [
      for (final item in data.completed)
        if (!(item.followUp?.completedAt?.isBefore(since) ?? true)) item,
    ];
    return kept.length == data.completed.length
        ? data
        : FollowUpData(data.items, data.partyNames, completed: kept);
  }

  /// The first instant after [now] at which one of [completed] has left the
  /// window (stored times have millisecond precision).
  DateTime? _nextExpiry(List<Interaction> completed, DateTime now) {
    final window = completedWindow;
    if (window == null) return null;
    DateTime? next;
    for (final item in completed) {
      final at = item.followUp?.completedAt?.add(
        window + const Duration(milliseconds: 1),
      );
      if (at != null &&
          at.isAfter(now) &&
          (next == null || at.isBefore(next))) {
        next = at;
      }
    }
    return next;
  }

  /// The next instant after [now] at which any of [followUps] can change
  /// urgency, or null if there are none.
  ///
  /// Uses local [DateTime] constructors, so midnight stays midnight across
  /// daylight saving changes (a day can be 23 or 25 hours long).
  static DateTime? nextBoundary(Iterable<FollowUp> followUps, DateTime now) {
    if (followUps.isEmpty) return null;
    final local = now.toLocal();
    var next = DateTime(local.year, local.month, local.day + 1);
    for (final followUp in followUps) {
      final due = followUp.effectiveDueAt;
      if (due.isAfter(now) && due.isBefore(next)) next = due;
    }
    return next;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _changes?.removeListener(reload);
    _lifecycle.dispose();
    super.dispose();
  }
}
