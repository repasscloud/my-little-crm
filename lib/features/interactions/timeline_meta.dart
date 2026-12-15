import 'package:flutter/material.dart';

import '../../core/l10n.dart';

import '../../core/date_format.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models.dart';
import '../follow_ups/follow_ups_screen.dart' show FollowUpUrgencyLabel;
import 'communication_method_icon.dart';

/// The quiet last line of a timeline row: how and when (#70).
///
/// The method is an icon with its name for screen readers, then the name;
/// the date uses tabular figures so a column of rows lines up.
class TimelineMeta extends StatelessWidget {
  const TimelineMeta({super.key, required this.interaction});
  final Interaction interaction;
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    final format = AppDateFormat.of(context);
    return Wrap(
      spacing: AppSpace.m,
      runSpacing: AppSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(format.dateTime(interaction.timestamp), style: style),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              interaction.method.icon,
              size: 16,
              color: style?.color,
              semanticLabel: interaction.method.labelIn(context.l10n),
            ),
            const SizedBox(width: AppSpace.xs),
            ExcludeSemantics(
              child: Text(
                interaction.method.labelIn(context.l10n),
                style: style,
              ),
            ),
          ],
        ),
        if (interaction.attachments.isNotEmpty)
          Semantics(
            label: context.l10n.attachmentCount(interaction.attachments.length),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.attach_file, size: 16, color: style?.color),
                  Text('${interaction.attachments.length}', style: style),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// An interaction's follow-up as icon plus words, never colour alone (#70).
class FollowUpLine extends StatelessWidget {
  const FollowUpLine({super.key, required this.followUp, required this.now});
  final FollowUp followUp;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final format = AppDateFormat.of(context);
    final due = followUp.hasTime
        ? format.dateTime(followUp.dueAt)
        : format.date(followUp.dueAt);
    final completed = followUp.status == FollowUpStatus.completed;
    final urgency = completed ? null : followUp.urgency(now);
    final (icon, label, color) = switch (urgency) {
      null => (
        Icons.check_circle_outline,
        context.l10n.followUpCompletedDue(due),
        theme.colorScheme.onSurfaceVariant,
      ),
      FollowUpUrgency.overdue => (
        urgency.icon,
        context.l10n.followUpOverdueDue(due),
        theme.colorScheme.error,
      ),
      _ => (
        urgency.icon,
        context.l10n.followUpDue(due),
        theme.colorScheme.primary,
      ),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpace.xs),
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: urgency == FollowUpUrgency.overdue
                  ? FontWeight.w600
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
