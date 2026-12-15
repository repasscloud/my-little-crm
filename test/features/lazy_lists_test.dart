import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/reveal_selected.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/parties/party_list_screen.dart';

const _count = 5000;

/// One party with [_count] interactions whose rows differ in height.
Future<(CrmService, Party, List<Interaction>)> _ledger() async {
  final service = CrmService.inMemory(clock: FixedClock(DateTime.utc(2026)));
  final party = await service.parties.findOrCreate('Acme');
  final items = [
    for (var i = 0; i < _count; i++)
      Interaction(
        id: 'i${i.toString().padLeft(4, '0')}',
        partyId: party.id,
        summary: 'Call $i',
        timestamp: DateTime.utc(2020).add(Duration(hours: i)),
        createdAt: DateTime.utc(2020),
        contactName: i % 3 == 0 ? 'Contact $i' : null,
        referenceNumbers: [for (var r = 0; r < i % 4; r++) 'R-$i-$r'],
        commitment: i % 5 == 0 ? 'Send the form' : null,
      ),
  ];
  await service.interactions.saveAll(items);
  // Newest first, as the history shows them.
  return (service, party, items.reversed.toList());
}

int _builtTiles() =>
    find.byType(ListTile, skipOffstage: false).evaluate().length;

ListTile _tile(WidgetTester tester, String summary) => tester.widget<ListTile>(
  find.ancestor(of: find.text(summary), matching: find.byType(ListTile)),
);

void main() {
  testWidgets('party history builds a bounded number of rows and reveals '
      'the highlighted record', (tester) async {
    final (service, party, newestFirst) = await _ledger();
    Future<void> show(InteractionId? highlight) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PartyHistoryScreen(
            service: service,
            party: party,
            highlight: highlight,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(null);
    expect(find.text('Call 4999'), findsOneWidget);
    expect(_builtTiles(), lessThan(40));

    // Deep in the list: index 3,600 of 5,000 has never been built.
    final deep = newestFirst[3600];
    await show(deep.id);
    expect(find.text(deep.summary).hitTestable(), findsOneWidget);
    expect(_tile(tester, deep.summary).selected, isTrue);
    expect(_builtTiles(), lessThan(40));

    // Moving the highlight back up scrolls to it again.
    final near = newestFirst[40];
    await show(near.id);
    expect(find.text(near.summary).hitTestable(), findsOneWidget);
    expect(_tile(tester, near.summary).selected, isTrue);
    expect(find.text(deep.summary), findsNothing);

    // The oldest record, at the very end.
    final last = newestFirst.last;
    await show(last.id);
    expect(find.text(last.summary).hitTestable(), findsOneWidget);
    expect(_builtTiles(), lessThan(40));
    // It ends the list at the bottom edge, with no gap under it.
    expect(
      tester
          .getBottomLeft(
            find.ancestor(
              of: find.text(last.summary),
              matching: find.byType(ListTile),
            ),
          )
          .dy,
      moreOrLessEquals(
        tester.getBottomLeft(find.byType(CustomScrollView)).dy,
        epsilon: 0.5,
      ),
    );

    // Near the top the list starts at the first row.
    final top = newestFirst[1];
    await show(top.id);
    expect(find.text(top.summary).hitTestable(), findsOneWidget);
    expect(find.text(newestFirst.first.summary).hitTestable(), findsOneWidget);
  });

  testWidgets('a highlight below a very tall row is revealed, and a short '
      'history starts at its first row', (tester) async {
    final service = CrmService.inMemory(clock: FixedClock(DateTime.utc(2026)));
    final party = await service.parties.findOrCreate('Acme');
    Interaction item(int i, {int references = 0}) => Interaction(
      id: 'i$i',
      partyId: party.id,
      summary: 'Call $i',
      timestamp: DateTime.utc(2020).add(Duration(hours: i)),
      createdAt: DateTime.utc(2020),
      referenceNumbers: [for (var r = 0; r < references; r++) 'R-$i-$r'],
    );
    // The newest record is far taller than the screen and its cache.
    await service.interactions.saveAll([
      for (var i = 0; i < 30; i++) item(i, references: i == 29 ? 120 : 0),
    ]);
    Future<void> show(InteractionId highlight) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PartyHistoryScreen(
            service: service,
            party: party,
            highlight: highlight,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show('i28'); // index 1, right under the tall row
    expect(find.text('Call 28').hitTestable(), findsOneWidget);
    expect(_tile(tester, 'Call 28').selected, isTrue);

    // A history that fits on screen is shown from the top.
    final short = await service.parties.findOrCreate('Brief');
    await service.interactions.saveAll([
      for (var i = 0; i < 3; i++) item(100 + i).copyWith(partyId: short.id),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: PartyHistoryScreen(
          service: service,
          party: short,
          highlight: 'i100',
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final summary in ['Call 100', 'Call 101', 'Call 102']) {
      expect(find.text(summary).hitTestable(), findsOneWidget);
    }
    expect(
      tester.getTopLeft(find.byType(ListTile).first).dy,
      tester.getTopLeft(find.byType(CustomScrollView)).dy,
    );
  });

  testWidgets('the last history row scrolls clear of the bottom inset', (
    tester,
  ) async {
    const inset = 34.0; // An iPhone home indicator.
    final service = CrmService.inMemory(clock: FixedClock(DateTime.utc(2026)));
    final party = await service.parties.findOrCreate('Acme');
    await service.interactions.saveAll([
      for (var i = 0; i < 30; i++)
        Interaction(
          id: 'i$i',
          partyId: party.id,
          summary: 'Call $i',
          timestamp: DateTime.utc(2020).add(Duration(hours: i)),
          createdAt: DateTime.utc(2020),
        ),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(padding: const EdgeInsets.only(bottom: inset)),
          child: child!,
        ),
        home: PartyHistoryScreen(service: service, party: party),
      ),
    );
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();

    // Newest first, so the oldest record is the last row.
    final last = find.ancestor(
      of: find.text('Call 0'),
      matching: find.byType(ListTile),
    );
    final screen = tester.getSize(find.byType(PartyHistoryScreen)).height;
    expect(tester.getBottomLeft(last).dy, lessThanOrEqualTo(screen - inset));
  });

  testWidgets('an edit refreshes the lazy history in place', (tester) async {
    final (service, party, newestFirst) = await _ledger();
    final target = newestFirst[2500];
    await tester.pumpWidget(
      MaterialApp(
        home: PartyHistoryScreen(
          service: service,
          party: party,
          highlight: target.id,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await service.updateInteraction(
      UpdateInteractionCommand(interaction: target, summary: 'Edited call'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edited call').hitTestable(), findsOneWidget);
    expect(_tile(tester, 'Edited call').selected, isTrue);
    expect(_builtTiles(), lessThan(40));
  });

  testWidgets('party list builds a bounded number of rows', (tester) async {
    final service = CrmService.inMemory(clock: FixedClock(DateTime.utc(2026)));
    for (var i = 0; i < _count; i++) {
      await service.parties.restore(
        Party(id: 'p$i', name: 'Party ${i.toString().padLeft(4, '0')}'),
      );
    }
    Party? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PartyListScreen(service: service, onSelect: (p) => tapped = p),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Party 0000'), findsOneWidget);
    expect(_builtTiles(), lessThan(40));

    await tester.fling(find.byType(ListView), const Offset(0, -20000), 5000);
    await tester.pumpAndSettle();
    expect(_builtTiles(), lessThan(40));
    // Each row is a RevealSelected (C2 #66) keyed by party ID.
    final shown = tester.widget<RevealSelected>(
      find.byType(RevealSelected).first,
    );
    expect((shown.key! as ValueKey<PartyId>).value, isNot('p0'));
    await tester.tap(find.byType(ListTile).first);
    expect(tapped?.id, (shown.key! as ValueKey<PartyId>).value);
  });
}
