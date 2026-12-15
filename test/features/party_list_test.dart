import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/parties/party_list_screen.dart';

Future<CrmService> _service() async {
  final service = CrmService.inMemory(clock: FixedClock(DateTime.utc(2026)));
  final acme = await service.parties.findOrCreate('Acme');
  await service.parties.findOrCreate('Empty Co');
  final bright = await service.parties.findOrCreate('BrightSure');
  await service.interactions.saveAll([
    for (final (id, party, time) in [
      ('a1', acme, DateTime.utc(2020, 3, 10, 12)),
      ('a2', acme, DateTime.utc(2020, 3, 15, 12)),
      ('b1', bright, DateTime.utc(2019, 7, 1, 12)),
    ])
      Interaction(
        id: id,
        partyId: party.id,
        summary: 'Call $id',
        timestamp: time,
        createdAt: time,
      ),
  ]);
  return service;
}

Future<void> _show(WidgetTester tester, CrmService service) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PartyListScreen(service: service, debounce: Duration.zero),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rows show interaction counts and last contact', (tester) async {
    final service = await _service();
    await _show(tester, service);

    expect(find.text('Acme'), findsOneWidget);
    expect(find.textContaining('2 interactions'), findsOneWidget);
    expect(find.textContaining('Mar 15, 2020'), findsOneWidget);
    expect(find.textContaining('1 interaction ·'), findsOneWidget);
    expect(find.text('No interactions'), findsOneWidget);
    // Only the empty party offers a delete action.
    expect(find.byTooltip('Delete Empty Co'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    // One spoken label per row.
    expect(
      find.bySemanticsLabel('Acme, 2 interactions, Last contact Mar 15, 2020'),
      findsOneWidget,
    );
  });

  testWidgets('filter narrows the list and explains no matches', (
    tester,
  ) async {
    final service = await _service();
    await _show(tester, service);

    await tester.enterText(find.byType(TextField), 'bright');
    await tester.pumpAndSettle();
    expect(find.text('BrightSure'), findsOneWidget);
    expect(find.text('Acme'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No parties match "zzz".'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear filter'));
    await tester.pumpAndSettle();
    expect(find.text('Acme'), findsOneWidget);
    expect(find.text('Empty Co'), findsOneWidget);
    expect(find.byTooltip('Clear filter'), findsNothing);
  });

  testWidgets('a new ledger shows the empty state', (tester) async {
    await _show(
      tester,
      CrmService.inMemory(clock: FixedClock(DateTime.utc(2026))),
    );
    expect(find.text('No parties yet'), findsOneWidget);
  });

  testWidgets('deleting an empty party confirms first', (tester) async {
    final service = await _service();
    await _show(tester, service);

    await tester.tap(find.byTooltip('Delete Empty Co'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Empty Co'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete Empty Co'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete party'));
    await tester.pumpAndSettle();
    expect(find.text('Empty Co'), findsNothing);
    expect(find.text('Deleted Empty Co'), findsOneWidget);
    expect((await service.parties.list()).map((p) => p.name), [
      'Acme',
      'BrightSure',
    ]);
  });

  testWidgets('a party that gained an interaction is kept', (tester) async {
    final service = await _service();
    await _show(tester, service);
    final empty = (await service.parties.list()).firstWhere(
      (p) => p.name == 'Empty Co',
    );

    await tester.tap(find.byTooltip('Delete Empty Co'));
    await tester.pumpAndSettle();
    // Logged elsewhere while the dialog was open (no revision bump).
    await service.interactions.saveAll([
      Interaction(
        id: 'late',
        partyId: empty.id,
        summary: 'Late call',
        timestamp: DateTime.utc(2020, 4, 1, 12),
        createdAt: DateTime.utc(2020, 4, 1, 12),
      ),
    ]);
    await tester.tap(find.text('Delete party'));
    await tester.pumpAndSettle();
    expect(
      find.text('Empty Co has interactions now, so it was kept.'),
      findsOneWidget,
    );
    expect(await service.parties.get(empty.id), isNotNull);
    expect(find.byTooltip('Delete Empty Co'), findsNothing);
  });
}
