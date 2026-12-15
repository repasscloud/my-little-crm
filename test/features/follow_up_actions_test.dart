import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';

// Local wall-clock values so grouping holds in any time zone.
final _now = DateTime(2026, 11, 15, 12);

Future<Interaction> _add(
  CrmService service,
  String summary,
  DateTime due, {
  bool hasTime = false,
}) => service.createInteraction(
  CreateInteractionCommand(
    partyName: 'Party $summary',
    summary: summary,
    followUpDueAt: due.toUtc(),
    followUpHasTime: hasTime,
  ),
);

Future<CrmService> _sqliteService() async {
  final db = await AppDatabase.inMemory();
  addTearDown(db.close);
  return CrmService(
    parties: LocalPartyRepository(db),
    interactions: LocalInteractionRepository(db),
    clock: FixedClock(_now.toUtc()),
  );
}

void main() {
  for (final (name, create) in [
    ('memory', () async => CrmService.inMemory(clock: FixedClock(_now))),
    ('SQLite', _sqliteService),
  ]) {
    group('CrmService follow-up actions ($name)', () {
      test('reopening restores the follow-up unchanged', () async {
        final service = await create();
        final item = await _add(
          service,
          'Call',
          DateTime(2026, 11, 15, 9, 30),
          hasTime: true,
        );
        final open = item.followUp!;
        final revision = service.revision.value;
        await service.completeFollowUp(item.id, expected: open);
        expect(
          (await service.getInteraction(item.id))!.followUp!.status,
          FollowUpStatus.completed,
        );
        await service.reopenFollowUp(item.id, expected: open.complete(_now));
        final reopened = (await service.getInteraction(item.id))!.followUp!;
        expect(reopened.status, FollowUpStatus.open);
        expect(reopened.dueAt, open.dueAt);
        expect(reopened.hasTime, isTrue);
        expect(service.revision.value, revision + 2);
      });

      test('reopen refuses when the follow-up changed meanwhile', () async {
        final service = await create();
        final item = await _add(service, 'Call', DateTime(2026, 11, 15));
        final open = item.followUp!;
        await service.completeFollowUp(item.id, expected: open);
        // Edited elsewhere: moved to a new date (and reopened).
        final moved = FollowUp(dueAt: DateTime(2026, 12, 1).toUtc());
        await service.interactions.save(item.copyWith(followUp: moved));
        final revision = service.revision.value;
        await expectLater(
          service.reopenFollowUp(item.id, expected: open.complete(_now)),
          throwsA(isA<FollowUpConflict>()),
        );
        final current = (await service.getInteraction(item.id))!.followUp!;
        expect(current.sameAs(moved), isTrue);
        expect(service.revision.value, revision);
      });

      test('complete refuses a stale or deleted record', () async {
        final service = await create();
        final item = await _add(service, 'Call', DateTime(2026, 11, 15));
        final open = item.followUp!;
        await service.completeFollowUp(item.id, expected: open);
        await expectLater(
          service.completeFollowUp(item.id, expected: open),
          throwsA(isA<FollowUpConflict>()),
        );
        await service.interactions.delete(item.id);
        await expectLater(
          service.reopenFollowUp(item.id, expected: open.complete(_now)),
          throwsA(isA<FollowUpConflict>()),
        );
        await expectLater(
          service.completeFollowUp(item.id),
          throwsA(isA<FollowUpConflict>()),
        );
      });

      test('lists completed follow-ups latest due first, bounded', () async {
        final service = await create();
        for (var day = 1; day <= 5; day++) {
          final item = await _add(service, 'Day $day', DateTime(2026, 11, day));
          if (day != 3) await service.completeFollowUp(item.id);
        }
        final completed = await service.recentlyCompletedFollowUps(limit: 3);
        expect(
          [for (final i in completed) i.summary],
          ['Day 5', 'Day 4', 'Day 2'],
        );
      });
    });
  }

  Future<CrmService> seed() async {
    final service = CrmService.inMemory(clock: FixedClock(_now.toUtc()));
    await _add(
      service,
      'Overdue call',
      DateTime(2026, 11, 15, 9),
      hasTime: true,
    );
    await _add(service, 'Today email', DateTime(2026, 11, 15));
    final done = await _add(service, 'Old letter', DateTime(2026, 11, 10));
    await service.completeFollowUp(done.id);
    return service;
  }

  Future<void> openFollowUps(WidgetTester tester, CrmService service) async {
    await tester.pumpWidget(MyLittleCrmApp(service: service, dateLocale: 'en'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow-ups'));
    await tester.pumpAndSettle();
  }

  Finder completeButtonFor(String summary) => find.descendant(
    of: find.ancestor(of: find.text(summary), matching: find.byType(ListTile)),
    matching: find.byTooltip('Complete follow-up'),
  );

  testWidgets('undo restores the item to its group and the badge', (
    tester,
  ) async {
    final service = await seed();
    await openFollowUps(tester, service);
    expect(find.text('Overdue (1)'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^1 overdue')), findsOneWidget);

    await tester.tap(completeButtonFor('Overdue call'));
    await tester.pumpAndSettle();
    expect(find.text('Overdue (1)'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'overdue$')), findsNothing);
    expect(find.text('Completed: Overdue call'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Overdue (1)'), findsOneWidget);
    expect(find.text('Due today (1)'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^1 overdue')), findsOneWidget);
    final restored = (await service.outstandingFollowUps()).firstWhere(
      (i) => i.summary == 'Overdue call',
    );
    expect(restored.followUp!.hasTime, isTrue);
    expect(restored.followUp!.dueAt, DateTime(2026, 11, 15, 9).toUtc());
  });

  testWidgets('undo refuses cleanly if the record changed meanwhile', (
    tester,
  ) async {
    final service = await seed();
    await openFollowUps(tester, service);
    await tester.tap(completeButtonFor('Today email'));
    await tester.pumpAndSettle();

    final item = (await service.recentlyCompletedFollowUps()).firstWhere(
      (i) => i.summary == 'Today email',
    );
    await service.interactions.delete(item.id);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('changed or deleted in the meantime'),
      findsOneWidget,
    );
    expect(await service.getInteraction(item.id), isNull);
  });

  testWidgets('tapping a row opens the editor for that interaction', (
    tester,
  ) async {
    final service = await seed();
    await openFollowUps(tester, service);
    final row = find.ancestor(
      of: find.text('Today email'),
      matching: find.byType(ListTile),
    );
    final semantics = tester.getSemantics(row);
    expect(semantics.flagsCollection.isButton, isTrue);
    expect(semantics.label, contains('Today email'));

    await tester.tap(find.text('Today email'));
    await tester.pumpAndSettle();
    final editor = tester.widget<InteractionEditor>(
      find.byType(InteractionEditor),
    );
    expect(editor.existing!.summary, 'Today email');
    expect(editor.partyName, 'Party Today email');
    // The complete button is a separate target: it did not complete it.
    expect(
      (await service.getInteraction(editor.existing!.id))!.followUp!.status,
      FollowUpStatus.open,
    );
  });

  testWidgets('recently completed is collapsible, opens and reopens items', (
    tester,
  ) async {
    final service = await seed();
    await openFollowUps(tester, service);
    expect(find.text('Recently completed (1)'), findsOneWidget);
    expect(find.text('Old letter'), findsNothing);

    await tester.tap(find.text('Recently completed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Old letter'), findsOneWidget);
    // Collapsing hides the list again.
    await tester.tap(find.text('Recently completed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Old letter'), findsNothing);
    await tester.tap(find.text('Recently completed (1)'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Old letter'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<InteractionEditor>(find.byType(InteractionEditor))
          .existing!
          .summary,
      'Old letter',
    );
    Navigator.of(tester.element(find.byType(InteractionEditor))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Reopen follow-up'));
    await tester.pumpAndSettle();
    expect(find.text('Recently completed (1)'), findsNothing);
    expect(find.text('Overdue (2)'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^2 overdue')), findsOneWidget);
  });
}
