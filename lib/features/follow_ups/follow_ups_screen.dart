import 'package:flutter/material.dart';

import '../../core/l10n.dart';

import '../../core/date_format.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../../core/log.dart';
import '../interactions/interaction_editor.dart';
import '../reminders/reminders.dart';
import 'follow_up_ticker.dart';

class FollowUpsScreen extends StatefulWidget {
  const FollowUpsScreen({super.key, required this.service, this.ticker});
  final CrmService service;

  /// Shared with the navigation badge so both agree (#68); when null the
  /// screen keeps its own.
  final FollowUpTicker? ticker;
  @override
  State<FollowUpsScreen> createState() => _FollowUpsScreenState();
}

class _FollowUpsScreenState extends State<FollowUpsScreen> with L10nState {
  FollowUpTicker? _own;
  FollowUpTicker get _ticker =>
      widget.ticker ?? (_own ??= FollowUpTicker.forService(widget.service));

  @override
  void didUpdateWidget(FollowUpsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ticker != null && _own != null) {
      _own!.dispose();
      _own = null;
    }
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  Future<void> _complete(Interaction item) async {
    final messenger = ScaffoldMessenger.of(context);
    final service = widget.service;
    final open = item.followUp!;
    final l10n = this.l10n;
    try {
      await service.completeFollowUp(item.id, expected: open);
    } catch (error, stackTrace) {
      logError('follow_ups_screen: _complete failed', error, stackTrace);
      _report(messenger, l10n, error, l10n.completeFailed);
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.completedSummary(item.summary)),
          action: SnackBarAction(
            label: l10n.undo,
            // Runs even if this screen has gone; uses only captured values.
            onPressed: () => _reopen(
              messenger,
              l10n,
              service,
              item.id,
              // Matched on due date, time and status (sameAs).
              open.complete(service.clock.now()),
            ),
          ),
        ),
      );
  }

  static Future<void> _reopen(
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    CrmService service,
    InteractionId id,
    FollowUp completed,
  ) async {
    try {
      await service.reopenFollowUp(id, expected: completed);
    } catch (error, stackTrace) {
      logError('follow_ups_screen: _reopen failed', error, stackTrace);
      _report(messenger, l10n, error, l10n.reopenFailed);
    }
  }

  static void _report(
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    Object error,
    String fallback,
  ) {
    if (!messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            error is FollowUpConflict ? l10n.followUpConflict : fallback,
          ),
        ),
      );
  }

  Future<void> _open(Interaction item, String partyName) => editInteraction(
    context,
    widget.service,
    existing: item,
    partyName: partyName,
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _ticker,
    builder: (context, _) => StateSwitcher(child: _content(context)),
  );

  Widget _content(BuildContext context) {
    final ticker = _ticker;
    final snapshot = ticker.snapshot;
    if (ticker.error != null) {
      return ErrorView(
        message: l10n.loadFollowUpsFailed,
        onRetry: ticker.reload,
      );
    }
    if (snapshot == null) {
      return LoadingView(label: l10n.loadingFollowUps);
    }
    final data = snapshot.data;
    final allCaughtUp = EmptyView(
      icon: Icons.task_alt,
      title: l10n.noFollowUps,
      message: l10n.noFollowUpsBody,
    );
    if (data.items.isEmpty && data.completed.isEmpty) return allCaughtUp;
    String partyName(Interaction item) =>
        data.partyNames[item.partyId] ?? l10n.unknownParty;
    return ListView(
      // Room under the last row for the floating Add button.
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        // The hint only shows when there are open follow-ups to remind about.
        const ReminderPermissionHint(),
        if (data.items.isEmpty)
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text(l10n.noFollowUps)),
          ),
        for (final MapEntry(key: urgency, value: items)
            in snapshot.groups.entries)
          if (items.isNotEmpty) ...[
            _SectionHeader(urgency: urgency, count: items.length),
            for (final item in items)
              _FollowUpTile(
                item: item,
                partyName: partyName(item),
                urgency: urgency,
                onComplete: _complete,
                onOpen: () => _open(item, partyName(item)),
              ),
          ],
        if (data.completed.isNotEmpty)
          _RecentlyCompleted(
            items: data.completed,
            partyName: partyName,
            onOpen: (item) => _open(item, partyName(item)),
            onReopen: (item) => _reopen(
              ScaffoldMessenger.of(context),
              l10n,
              widget.service,
              item.id,
              item.followUp!,
            ),
          ),
      ],
    );
  }
}

extension FollowUpUrgencyLabel on FollowUpUrgency {
  String labelIn(AppLocalizations l10n) => switch (this) {
    FollowUpUrgency.overdue => l10n.overdue,
    FollowUpUrgency.today => l10n.dueToday,
    FollowUpUrgency.upcoming => l10n.upcoming,
  };
  IconData get icon => switch (this) {
    FollowUpUrgency.overdue => Icons.warning_amber_rounded,
    FollowUpUrgency.today => Icons.today_outlined,
    FollowUpUrgency.upcoming => Icons.event_outlined,
  };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.urgency, required this.count});
  final FollowUpUrgency urgency;
  final int count;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = urgency == FollowUpUrgency.overdue
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Row(
          children: [
            Icon(urgency.icon, size: 20, color: color),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                context.l10n.sectionCount(urgency.labelIn(context.l10n), count),
                style: theme.textTheme.titleSmall?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowUpTile extends StatelessWidget {
  const _FollowUpTile({
    required this.item,
    required this.partyName,
    required this.urgency,
    required this.onComplete,
    required this.onOpen,
  });
  final Interaction item;
  final String partyName;
  final FollowUpUrgency urgency;
  final Future<void> Function(Interaction) onComplete;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final format = AppDateFormat.of(context);
    final followUp = item.followUp!;
    final due = followUp.hasTime
        ? format.dateTime(followUp.dueAt)
        : format.date(followUp.dueAt);
    final overdue = urgency == FollowUpUrgency.overdue;
    final theme = Theme.of(context);
    // The row opens the interaction; completing is its own button.
    return ListTile(
      onTap: onOpen,
      leading: overdue
          ? Icon(
              Icons.warning_amber_rounded,
              color: theme.colorScheme.error,
              semanticLabel: context.l10n.overdue,
            )
          : null,
      title: Text(partyName, style: theme.textTheme.titleMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.summary,
            style: TextStyle(color: theme.colorScheme.onSurface),
          ),
          Text(
            // The word "Overdue" carries the state, not just the colour.
            overdue ? context.l10n.overdueWasDue(due) : context.l10n.dueAt(due),
            style: theme.textTheme.labelMedium?.copyWith(
              color: overdue ? theme.colorScheme.error : null,
              fontWeight: overdue ? FontWeight.w600 : null,
            ),
          ),
        ],
      ),
      trailing: IconButton(
        tooltip: context.l10n.completeFollowUp,
        icon: const Icon(Icons.check_circle_outline),
        onPressed: () => onComplete(item),
      ),
    );
  }
}

/// Collapsed by default. It lists the follow-ups completed in the last 14
/// days, most recently completed first (see
/// [CrmService.recentlyCompletedFollowUps], #101).
class _RecentlyCompleted extends StatelessWidget {
  const _RecentlyCompleted({
    required this.items,
    required this.partyName,
    required this.onOpen,
    required this.onReopen,
  });
  final List<Interaction> items;
  final String Function(Interaction) partyName;
  final void Function(Interaction) onOpen;
  final Future<void> Function(Interaction) onReopen;
  @override
  Widget build(BuildContext context) {
    final format = AppDateFormat.of(context);
    return ExpansionTile(
      key: const PageStorageKey('recently-completed'),
      leading: const Icon(Icons.task_alt),
      title: Semantics(
        header: true,
        child: Text(context.l10n.recentlyCompleted(items.length)),
      ),
      children: [
        for (final item in items)
          ListTile(
            onTap: () => onOpen(item),
            title: Text(partyName(item)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.summary),
                Text(
                  context.l10n.completedWasDue(
                    item.followUp!.hasTime
                        ? format.dateTime(item.followUp!.dueAt)
                        : format.date(item.followUp!.dueAt),
                  ),
                ),
              ],
            ),
            trailing: IconButton(
              tooltip: context.l10n.reopenFollowUp,
              icon: const Icon(Icons.undo),
              onPressed: () => onReopen(item),
            ),
          ),
      ],
    );
  }
}
