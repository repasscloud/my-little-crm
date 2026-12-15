// A 10,000-interaction ledger on a real database file (#7). The bounds are
// deliberately generous: they catch order-of-magnitude regressions (a lost
// index, a per-row query) without flaking on slow CI machines.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';

const _interactions = 10000;
const _parties = 200;
const _bound = Duration(seconds: 5);

Future<T> _within<T>(String name, Future<T> Function() query) async {
  final watch = Stopwatch()..start();
  final result = await query();
  watch.stop();
  expect(
    watch.elapsed,
    lessThan(_bound),
    reason: '$name took ${watch.elapsedMilliseconds} ms',
  );
  return result;
}

void main() {
  late Directory directory;
  late AppDatabase db;
  late CrmService service;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('crm-large-');
    db = await AppDatabase.open(
      path: '${directory.path}/large.sqlite',
      useFfi: true,
    );
    service = CrmService(
      parties: LocalPartyRepository(db),
      interactions: LocalInteractionRepository(db),
      clock: FixedClock(DateTime.utc(2026, 11, 11, 10)),
    );
    final parties = [
      for (var p = 0; p < _parties; p++)
        Party(id: 'p$p', name: 'Synthetic Party $p'),
    ];
    final start = DateTime.utc(2024);
    await service.importLedger(
      // Through the same atomic import path a restored export uses.
      LedgerSnapshot(
        generatedAt: DateTime.utc(2026, 11, 11),
        parties: parties,
        interactions: [
          for (var i = 0; i < _interactions; i++)
            Interaction(
              id: 'i$i',
              partyId: 'p${i % _parties}',
              summary:
                  'Synthetic call $i about invoice INV-${i.toString().padLeft(5, '0')}',
              timestamp: start.add(Duration(minutes: 97 * i)),
              createdAt: start,
              method: CommunicationMethod
                  .values[i % CommunicationMethod.values.length],
              contactName: i % 7 == 0 ? 'Contact $i' : null,
              referenceNumbers: i % 11 == 0 ? ['REF-$i'] : const [],
              followUp: i % 50 == 0
                  ? FollowUp(
                      dueAt: DateTime.utc(2026, 12, 1 + i % 28),
                      status: i % 100 == 0
                          ? FollowUpStatus.completed
                          : FollowUpStatus.open,
                    )
                  : null,
            ),
        ],
      ),
    );
  });

  tearDownAll(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test('holds every seeded record', () async {
    expect(await service.interactions.count(), _interactions);
    expect(await service.parties.list(), hasLength(_parties));
  });

  test('pages recent interactions quickly', () async {
    final first = await _within(
      'recent page',
      () => service.recentInteractions(limit: 50),
    );
    expect(first, hasLength(50));
    expect(first.first.interaction.id, 'i${_interactions - 1}');
    final next = await _within(
      'next recent page',
      () => service.recentInteractions(
        limit: 50,
        after: RecentCursor.after(first.last.interaction),
      ),
    );
    expect(next.first.interaction.id, 'i${_interactions - 51}');
  });

  test('lists open follow-ups quickly', () async {
    final open = await _within('open follow-ups', service.outstandingFollowUps);
    expect(open, hasLength(_interactions ~/ 100));
    await _within('overdue count', service.overdueFollowUpCount);
  });

  test('searches quickly', () async {
    final one = await _within(
      'narrow search',
      () => service.searchInteractions('INV-04242'),
    );
    expect(one.single.id, 'i4242');
    final party = await _within(
      'party name search',
      () => service.searchInteractions('Synthetic Party 7'),
    );
    expect(party, isNotEmpty);
    await _within('broad search', () => service.searchInteractions('call'));
  });

  test('opens a busy party history quickly', () async {
    final history = await _within(
      'party history',
      () => service.partyHistory('p0'),
    );
    expect(history, hasLength(_interactions ~/ _parties));
  });

  test('takes a full snapshot quickly', () async {
    final snapshot = await _within('snapshot', service.snapshot);
    expect(snapshot.interactions, hasLength(_interactions));
    final json = await _within('export JSON', () async => snapshot.toJson());
    expect(json.length, greaterThan(_interactions * 100));
  });
}
