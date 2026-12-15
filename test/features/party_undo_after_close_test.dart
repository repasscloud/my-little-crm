// Undo of a party delete or merge is tapped after the party screen that
// offered it has closed (#81): the pushed route was popped or replaced, or the
// embedded pane was removed. The callbacks must not depend on that State.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';

const _phone = Size(400, 800);
const _desktop = Size(1280, 800);

Future<CrmService> _pump(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime.utc(2026, 11, 15, 12)),
  );
  for (final (party, summary, day) in [
    ('BrightSure', 'Quote call', 10),
    ('BrightSure', 'Renewal letter', 11),
    ('Brightsure Ins.', 'Typo record', 12),
  ]) {
    await service.createInteraction(
      CreateInteractionCommand(
        partyName: party,
        summary: summary,
        referenceNumbers: ['REF-$day'],
        timestamp: DateTime.utc(2026, 11, day),
      ),
    );
  }
  await tester.pumpWidget(MyLittleCrmApp(service: service));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Parties'));
  await tester.pumpAndSettle();
  return service;
}

Finder _screenFor(PartyId id) =>
    find.byWidgetPredicate((w) => w is PartyHistoryScreen && w.party.id == id);

Future<String> _ledger(CrmService service) async {
  final json = (await service.snapshot()).toJson();
  return json.replaceAll(RegExp(r'"generatedAt": "[^"]+"'), '');
}

Future<void> _openActions(WidgetTester tester, String party) async {
  await tester.tap(find.text(party).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Party actions'));
  await tester.pumpAndSettle();
}

void main() {
  for (final (layout, size) in [
    ('pushed route', _phone),
    ('embedded pane', _desktop),
  ]) {
    testWidgets('Undo restores a deleted party after its $layout closed', (
      tester,
    ) async {
      final service = await _pump(tester, size);
      final before = await _ledger(service);
      final party = (await service.parties.list()).firstWhere(
        (p) => p.name == 'BrightSure',
      );
      await _openActions(tester, 'BrightSure');
      await tester.tap(find.text('Delete party'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete party and 2'));
      await tester.pumpAndSettle();
      expect(_screenFor(party.id), findsNothing, reason: 'screen unmounted');

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Undone'), findsOneWidget);
      expect(await _ledger(service), before);
      expect(
        (await service.searchInteractions('REF-10')).single.partyId,
        party.id,
      );
    });

    testWidgets('Undo reverses a merge after its $layout closed', (
      tester,
    ) async {
      final service = await _pump(tester, size);
      final before = await _ledger(service);
      final source = (await service.parties.list()).firstWhere(
        (p) => p.name == 'Brightsure Ins.',
      );
      await _openActions(tester, 'Brightsure Ins.');
      await tester.tap(find.text('Merge into another party'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('BrightSure'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Merge'));
      await tester.pumpAndSettle();
      expect(_screenFor(source.id), findsNothing, reason: 'screen unmounted');

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Undone'), findsOneWidget);
      expect(await _ledger(service), before);
      expect(
        (await service.searchInteractions('REF-12')).single.partyId,
        source.id,
      );
    });
  }
}
