import 'package:flutter/material.dart';

import '../../core/date_format.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../../core/log.dart';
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

class _FollowUpsScreenState extends State<FollowUpsScreen> {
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
    try {
      await widget.service.completeFollowUp(item.id);
    } catch (error, stackTrace) {
      logError('follow_ups_screen: _complete failed', error, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not complete follow-up. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _ticker,
    builder: (context, _) {
      final ticker = _ticker;
      final snapshot = ticker.snapshot;
      if (ticker.error != null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load follow-ups. Please try again.'),
              TextButton(onPressed: ticker.reload, child: const Text('Retry')),
            ],
          ),
        );
      }
      if (snapshot == null) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data.items.isEmpty) {
        return const Center(child: Text('No outstanding follow-ups'));
      }
      return ListView(
        children: [
          for (final MapEntry(key: urgency, value: items)
              in snapshot.groups.entries)
            if (items.isNotEmpty) ...[
              _SectionHeader(urgency: urgency, count: items.length),
              for (final item in items)
                _FollowUpTile(
                  item: item,
                  partyName:
                      snapshot.data.partyNames[item.partyId] ?? 'Unknown party',
                  urgency: urgency,
                  onComplete: _complete,
                ),
            ],
        ],
      );
    },
  );
}

extension FollowUpUrgencyLabel on FollowUpUrgency {
  String get label => switch (this) {
    FollowUpUrgency.overdue => 'Overdue',
    FollowUpUrgency.today => 'Due today',
    FollowUpUrgency.upcoming => 'Upcoming',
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
            Text(
              '${urgency.label} ($count)',
              style: theme.textTheme.titleSmall?.copyWith(color: color),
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
  });
  final Interaction item;
  final String partyName;
  final FollowUpUrgency urgency;
  final Future<void> Function(Interaction) onComplete;
  @override
  Widget build(BuildContext context) {
    final format = AppDateFormat.of(context);
    final followUp = item.followUp!;
    final due = followUp.hasTime
        ? format.dateTime(followUp.dueAt)
        : format.date(followUp.dueAt);
    final overdue = urgency == FollowUpUrgency.overdue;
    final theme = Theme.of(context);
    return ListTile(
      leading: overdue
          ? Icon(
              Icons.warning_amber_rounded,
              color: theme.colorScheme.error,
              semanticLabel: 'Overdue',
            )
          : null,
      title: Text(partyName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.summary),
          Text(
            // The word "Overdue" carries the state, not just the colour.
            overdue ? 'Overdue · was due $due' : 'Due $due',
            style: overdue
                ? TextStyle(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  )
                : null,
          ),
        ],
      ),
      trailing: IconButton(
        tooltip: 'Complete follow-up',
        icon: const Icon(Icons.check_circle_outline),
        onPressed: () => onComplete(item),
      ),
    );
  }
}
