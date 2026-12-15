import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/log.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';

class _CountFails extends MemoryInteractionRepository {
  @override
  Future<int> countForParty(PartyId partyId) =>
      Future.error(StateError('count unavailable'));
}

void main() {
  testWidgets('a failing count during merge shows an error (#79)', (
    tester,
  ) async {
    final logged = <String>[];
    final originalSink = logSink;
    logSink = (message, error, stackTrace) => logged.add(message);
    addTearDown(() => logSink = originalSink);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);

    final interactions = _CountFails();
    final parties = MemoryPartyRepository(interactions);
    final service = CrmService(
      parties: parties,
      interactions: interactions,
      clock: FixedClock(DateTime.utc(2026, 11, 15)),
    );
    for (final party in ['BrightSure', 'Brightsure Ins.']) {
      await service.createInteraction(
        CreateInteractionCommand(partyName: party, summary: 'Call $party'),
      );
    }
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brightsure Ins.'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Party actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Merge into another party'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('BrightSure'),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Could not merge. Please try again.'), findsOneWidget);
    expect(find.textContaining('will move'), findsNothing);
    expect(logged, contains('party_history_screen: merge count failed'));
    expect(await service.parties.list(), hasLength(2));
  });
}
