import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';
import 'package:my_little_crm/features/search/search_screen.dart';

const _initial = 'Search by party, contact, summary or reference number.';
const _cleared = 'Search cleared. Type to search again.';
const _debounce = Duration(milliseconds: 250);

/// Holds every search until the test completes it, recording each request.
class _HeldSearch extends MemoryInteractionRepository {
  final requests = <String>[];
  final cursors = <SearchCursor?>[];
  final pending = <Completer<List<SearchEntry>>>[];
  @override
  Future<List<SearchEntry>> search(
    String query, {
    int? limit = 50,
    SearchCursor? after,
  }) {
    requests.add(query);
    cursors.add(after);
    final completer = Completer<List<SearchEntry>>();
    pending.add(completer);
    return completer.future;
  }
}

/// Records each request and answers from memory.
class _SpySearch extends MemoryInteractionRepository {
  final requests = <(String, SearchCursor?)>[];
  @override
  Future<List<SearchEntry>> search(
    String query, {
    int? limit = 50,
    SearchCursor? after,
  }) {
    requests.add((query, after));
    return super.search(query, limit: limit, after: after);
  }
}

/// Counts party reads made through the service (the screen's only access).
class _CountingParties implements PartyRepository {
  _CountingParties(this._inner);
  final PartyRepository _inner;
  int gets = 0;
  @override
  Future<Party?> get(PartyId id) {
    gets++;
    return _inner.get(id);
  }

  @override
  Future<Party> findOrCreate(String name) => _inner.findOrCreate(name);
  @override
  Future<List<Party>> list() => _inner.list();
  @override
  Future<List<PartySummary>> summaries({String filter = ''}) =>
      _inner.summaries(filter: filter);
  @override
  Future<Party> restore(Party party) => _inner.restore(party);
  @override
  Future<Party> rename(PartyId id, String name) => _inner.rename(id, name);
  @override
  Future<MergeRecord> merge({
    required PartyId source,
    required PartyId target,
  }) => _inner.merge(source: source, target: target);
  @override
  Future<void> unmerge(MergeRecord record) => _inner.unmerge(record);
  @override
  Future<PartyArchive?> delete(PartyId id) => _inner.delete(id);
  @override
  Future<void> restoreArchive(PartyArchive archive) =>
      _inner.restoreArchive(archive);
}

SearchEntry _entry(String summary) => SearchEntry(
  party: const Party(id: 'acme', name: 'Acme'),
  interaction: Interaction(
    id: summary,
    partyId: 'acme',
    summary: summary,
    timestamp: DateTime.utc(2026, 11, 11),
    createdAt: DateTime.utc(2026, 11, 11),
  ),
  rank: 2,
);

Future<void> _pump(
  WidgetTester tester,
  CrmService service, {
  int pageSize = 50,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SearchScreen(service: service, pageSize: pageSize),
    ),
  ),
);

CrmService _service(InteractionRepository interactions) => CrmService(
  parties: MemoryPartyRepository(),
  interactions: interactions,
  clock: FixedClock(DateTime.utc(2026, 11, 11)),
);

void main() {
  testWidgets('typing is debounced into a single request', (tester) async {
    final search = _HeldSearch();
    await _pump(tester, _service(search));
    expect(find.text(_initial), findsOneWidget);

    for (final text in ['r', 're', 'ref']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(search.requests, isEmpty);
    expect(find.text('Searching…'), findsOneWidget);
    await tester.pump(_debounce);
    expect(search.requests, ['ref']);

    search.pending.single.complete([]);
    await tester.pump();
    expect(find.text('No matches'), findsOneWidget);
    expect(find.textContaining('Nothing matches "ref".'), findsOneWidget);
  });

  testWidgets('a stale response never replaces a newer one', (tester) async {
    final search = _HeldSearch();
    await _pump(tester, _service(search));

    await tester.enterText(find.byType(TextField), 'ref');
    await tester.pump(_debounce);
    await tester.enterText(find.byType(TextField), 'refund');
    await tester.pump(_debounce);
    expect(search.requests, ['ref', 'refund']);
    final [older, newer] = search.pending;

    // The older request finishes first while the newer one is in flight.
    older.complete([_entry('Stale ref result')]);
    await tester.pump();
    expect(find.text('Stale ref result'), findsNothing);
    expect(find.text('Searching…'), findsOneWidget);

    newer.complete([_entry('Refund agreed')]);
    await tester.pump();
    expect(find.text('Refund agreed'), findsOneWidget);
    expect(find.text('Acme'), findsOneWidget);

    // And the other way round: a newer query, then the old one finishes late.
    await tester.enterText(find.byType(TextField), 'refunds');
    await tester.pump(_debounce);
    await tester.enterText(find.byType(TextField), 'refund');
    await tester.pump(_debounce);
    search.pending[3].complete([_entry('Refund agreed again')]);
    await tester.pump();
    search.pending[2].complete([_entry('Late refunds result')]);
    await tester.pump();
    expect(find.text('Refund agreed again'), findsOneWidget);
    expect(find.text('Late refunds result'), findsNothing);
  });

  testWidgets('clearing discards in-flight and pending searches', (
    tester,
  ) async {
    final search = _HeldSearch();
    await _pump(tester, _service(search));

    await tester.enterText(find.byType(TextField), 'refund');
    await tester.pump(_debounce);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text(_cleared), findsOneWidget);

    search.pending.single.complete([_entry('Refund agreed')]);
    await tester.pump();
    expect(find.text('Refund agreed'), findsNothing);
    expect(find.text(_cleared), findsOneWidget);

    // Cleared before the pause ends: nothing is sent at all.
    await tester.enterText(find.byType(TextField), 'claim');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), ' ');
    await tester.pump(_debounce * 2);
    expect(search.requests, ['refund']);
    expect(find.text(_cleared), findsOneWidget);
  });

  testWidgets('failures offer a retry', (tester) async {
    final search = _HeldSearch();
    await _pump(tester, _service(search));
    await tester.enterText(find.byType(TextField), 'refund');
    await tester.pump(_debounce);
    search.pending.single.completeError(StateError('Disk unavailable'));
    await tester.pump();
    expect(find.text('Could not search. Please try again.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(search.requests, ['refund', 'refund']);
    expect(find.text('Searching…'), findsOneWidget);
    search.pending.last.complete([_entry('Refund agreed')]);
    await tester.pump();
    expect(find.text('Refund agreed'), findsOneWidget);
    expect(find.text('Could not search. Please try again.'), findsNothing);
  });

  testWidgets('no page loads from the old cursor while a refresh is in '
      'flight', (tester) async {
    final search = _HeldSearch();
    final service = _service(search);
    await _pump(tester, service, pageSize: 20);
    await tester.enterText(find.byType(TextField), 'refund');
    await tester.pump(_debounce);
    search.pending.single.complete([
      for (var i = 0; i < 20; i++) _entry('Old refund $i'),
    ]);
    await tester.pump();
    expect(search.requests, hasLength(1)); // the next page is off screen

    // A change elsewhere refreshes the results; meanwhile the user scrolls to
    // the end of the stale rows.
    await service.createInteraction(
      const CreateInteractionCommand(partyName: 'Acme', summary: 'Other'),
    );
    expect(search.requests, hasLength(2));
    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pump();
    await tester.pump();
    expect(search.requests, hasLength(2), reason: 'stale cursor not used');

    search.pending[1].complete([
      for (var i = 0; i < 20; i++) _entry('New refund $i'),
    ]);
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pump();
    await tester.pump();
    expect(search.requests, hasLength(3));
    expect(search.cursors.last?.id, 'New refund 19');
  });

  testWidgets('an edit re-runs the current query at once', (tester) async {
    final search = _SpySearch();
    final service = _service(search);
    search.parties = service.parties;
    final kept = await service.createInteraction(
      const CreateInteractionCommand(partyName: 'Acme', summary: 'Refund one'),
    );
    final edited = await service.createInteraction(
      const CreateInteractionCommand(partyName: 'Acme', summary: 'Refund two'),
    );
    await _pump(tester, service);
    await tester.enterText(find.byType(TextField), 'refund');
    await tester.pumpAndSettle();
    expect(find.text('Refund one'), findsOneWidget);
    expect(find.text('Refund two'), findsOneWidget);

    await service.updateInteraction(
      UpdateInteractionCommand(interaction: edited, summary: 'Claim closed'),
    );
    // Sent straight away, without waiting out the typing pause.
    expect(search.requests.map((r) => r.$1), ['refund', 'refund']);
    await tester.pumpAndSettle();
    expect(find.text('Refund two'), findsNothing);
    expect(find.text('Refund one'), findsOneWidget);
    expect(kept.summary, 'Refund one');
  });

  testWidgets('results page in lazily without per-row party reads', (
    tester,
  ) async {
    final search = _SpySearch();
    final raw = MemoryPartyRepository(search);
    search.parties = raw;
    final parties = _CountingParties(raw);
    final service = CrmService(
      parties: parties,
      interactions: search,
      clock: FixedClock(DateTime.utc(2026, 11, 11)),
    );
    final party = await raw.findOrCreate('Acme');
    await search.saveAll([
      for (var i = 0; i < 120; i++)
        Interaction(
          id: 'i${i.toString().padLeft(3, '0')}',
          partyId: party.id,
          summary: 'Refund call $i',
          // Pairs share a timestamp, so pages split ties.
          timestamp: DateTime.utc(2026).add(Duration(hours: i ~/ 2)),
          createdAt: DateTime.utc(2026),
        ),
    ]);
    await _pump(tester, service, pageSize: 25);
    await tester.enterText(find.byType(TextField), 'refund');
    await tester.pumpAndSettle();
    expect(search.requests, hasLength(1));
    expect(find.text('Refund call 119'), findsOneWidget);
    final built = find.byType(ListTile, skipOffstage: false);
    expect(built.evaluate().length, lessThan(25));

    final seen = <String>{};
    for (var i = 0; i < 60; i++) {
      for (final element in built.evaluate()) {
        final tile = element.widget as ListTile;
        seen.add((tile.key! as ValueKey<String>).value);
      }
      if (seen.length == 120) break;
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(built.evaluate().length, lessThan(25));
    }
    expect(seen, hasLength(120));
    // Five pages of 25, each continuing after the last row of the previous.
    expect(search.requests, hasLength(5));
    expect(search.requests.skip(1).every((r) => r.$2 != null), isTrue);
    expect(parties.gets, 0);
  });
}
