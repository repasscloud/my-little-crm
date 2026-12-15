import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';
import 'package:my_little_crm/features/export/history_export_service.dart';
import 'package:my_little_crm/features/export/ledger_transfer.dart';

final _now = DateTime.utc(2026, 11, 15, 12);

/// A service plus a switch that makes the next write fail at [point]:
/// `party-inserted` (after a new party row) or `reference-written` (part-way
/// through the references). The memory store can only fail the whole save.
class _Store {
  _Store(this.service, this.failAt);
  final CrmService service;
  final void Function(String? point) failAt;
}

class _FailingMemory extends MemoryInteractionRepository {
  bool fail = false;
  @override
  Future<Interaction> save(Interaction value) async {
    if (fail) throw StateError('injected failure');
    return super.save(value);
  }
}

final _stores = <String, Future<_Store> Function()>{
  'memory': () async {
    final items = _FailingMemory();
    final parties = MemoryPartyRepository(items, FixedClock(_now));
    final service = CrmService(
      parties: parties,
      interactions: items,
      clock: FixedClock(_now),
    );
    return _Store(service, (point) => items.fail = point != null);
  },
  'SQLite': () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    final service = CrmService(
      parties: LocalPartyRepository(db),
      interactions: LocalInteractionRepository(db),
      clock: FixedClock(_now),
    );
    return _Store(service, (point) {
      db.debugFailpoint = point == null
          ? null
          : (at) {
              if (at == point) throw StateError('injected failure at $at');
            };
    });
  },
};

/// Everything observable about the ledger, to compare before and after.
Future<String> _state(CrmService service) async {
  final snapshot = await service.snapshot();
  final searches = {
    for (final q in ['Original', 'Moved', 'REF-1', 'REF-2', 'Acme', 'New Co'])
      q: (await service.searchInteractions(q)).map((i) => i.id).toList(),
  };
  return jsonEncode({
    'ledger': jsonDecode(snapshot.toJson())..remove('generatedAt'),
    'search': searches,
  });
}

void main() {
  for (final MapEntry(key: name, value: open) in _stores.entries) {
    group('$name (#74)', () {
      late _Store store;
      late CrmService service;
      late Interaction original;
      setUp(() async {
        store = await open();
        service = store.service;
        original = await service.createInteraction(
          const CreateInteractionCommand(
            partyName: 'Acme',
            summary: 'Original call',
            referenceNumbers: ['REF-1'],
          ),
        );
      });

      for (final point in ['party-inserted', 'reference-written']) {
        test('a create failing at $point keeps nothing', () async {
          final before = await _state(service);
          final revision = service.revision.value;
          store.failAt(point);
          await expectLater(
            service.createInteraction(
              const CreateInteractionCommand(
                partyName: 'New Co',
                summary: 'Moved call',
                referenceNumbers: ['REF-2', 'REF-3'],
              ),
            ),
            throwsStateError,
          );
          store.failAt(null);
          expect(await _state(service), before);
          expect(await service.parties.list(), hasLength(1));
          expect(service.revision.value, revision);
        });

        test('a move failing at $point keeps the original', () async {
          final before = await _state(service);
          final revision = service.revision.value;
          store.failAt(point);
          await expectLater(
            service.updateInteraction(
              UpdateInteractionCommand(
                interaction: Interaction(
                  id: original.id,
                  partyId: original.partyId,
                  summary: 'Moved call',
                  timestamp: original.timestamp,
                  createdAt: original.createdAt,
                  referenceNumbers: const ['REF-2', 'REF-3'],
                ),
                summary: 'Moved call',
                targetPartyName: 'New Co',
              ),
            ),
            throwsStateError,
          );
          store.failAt(null);
          expect(await _state(service), before);
          expect(
            (await service.getInteraction(original.id))!.partyId,
            original.partyId,
          );
          expect(service.revision.value, revision);
        });
      }

      test('a successful create or move notifies exactly once', () async {
        var notifications = 0;
        service.revision.addListener(() => notifications++);
        final created = await service.createInteraction(
          const CreateInteractionCommand(partyName: 'New Co', summary: 'Hi'),
        );
        expect(notifications, 1);
        final moved = await service.updateInteraction(
          UpdateInteractionCommand(
            interaction: original,
            summary: 'Moved call',
            targetPartyName: 'new co',
          ),
        );
        expect(notifications, 2);
        expect(moved.partyId, created.partyId);
        expect(moved.createdAt, original.createdAt);
        expect(await service.parties.list(), hasLength(2));
      });

      test('completing a follow-up changes only its status', () async {
        final item = await service.createInteraction(
          CreateInteractionCommand(
            partyName: 'Acme',
            summary: 'Promised a call',
            followUpDueAt: DateTime.utc(2026, 12),
            referenceNumbers: const ['REF-9'],
          ),
        );
        var notifications = 0;
        service.revision.addListener(() => notifications++);
        await service.completeFollowUp(item.id);
        await service.completeFollowUp(item.id);
        await service.completeFollowUp(original.id);
        expect(notifications, 1);
        final done = (await service.getInteraction(item.id))!;
        expect(done.followUp!.status, FollowUpStatus.completed);
        expect(done.summary, 'Promised a call');
        expect(done.referenceNumbers, ['REF-9']);
        expect(await service.outstandingFollowUps(), isEmpty);
      });

      test('restoring into a deleted party fails without changes', () async {
        final deleted = (await service.deleteInteraction(original.id))!;
        await service.deleteParty(original.partyId);
        final revision = service.revision.value;
        await expectLater(
          service.restoreInteraction(deleted),
          throwsStateError,
        );
        expect(await service.interactions.count(), 0);
        expect(service.revision.value, revision);
      });

      test('an export interleaved with changes is self-consistent', () async {
        final other = await service.createInteraction(
          const CreateInteractionCommand(partyName: 'Typo Co', summary: 'X'),
        );
        // Start the export, then change the ledger before it finishes: a new
        // party, a merge and a rename.
        final exporting = service.snapshot();
        final changes = Future.wait([
          service.createInteraction(
            const CreateInteractionCommand(
              partyName: 'Late Party',
              summary: 'Late call',
            ),
          ),
          service.mergeParties(source: other.partyId, target: original.partyId),
          service.renameParty(original.partyId, 'Acme Renamed'),
        ]);
        final snapshot = await exporting;
        await changes;

        final partyIds = {for (final p in snapshot.parties) p.id};
        for (final item in snapshot.interactions) {
          expect(partyIds, contains(item.partyId), reason: item.summary);
        }
        // The JSON passes import validation and loads into an empty store.
        final copy = await open();
        await copy.service.importLedger(
          LedgerSnapshot.fromJson(snapshot.toJson()),
        );
        expect(
          await copy.service.interactions.count(),
          snapshot.interactions.length,
        );
        // The PDF groups this same snapshot: every interaction appears once.
        final sections = HistoryExportService(service)
            .ledgerSections(snapshot.parties, snapshot.interactions);
        expect(
          sections.fold<int>(0, (n, s) => n + s.entries.length),
          snapshot.interactions.length,
        );
        expect(sections.map((s) => s.name), [
          for (final p in snapshot.parties) p.name,
        ]);
        // And the live ledger reflects every change afterwards.
        final after = await service.snapshot();
        expect(after.parties.map((p) => p.name), [
          'Acme Renamed',
          'Late Party',
        ]);
        expect(after.interactions, hasLength(3));
      });

      test('"Export everything" counts its own snapshot', () async {
        final file = await LedgerTransfer(service).build();
        final decoded = LedgerSnapshot.fromJson(utf8.decode(file.bytes));
        expect(file.parties, decoded.parties.length);
        expect(file.interactions, decoded.interactions.length);
      });
    });

    group('$name party dates (#76)', () {
      test('new parties use the service clock and keep it', () async {
        final store = await open();
        final service = store.service;
        final item = await service.createInteraction(
          const CreateInteractionCommand(partyName: 'Acme', summary: 'Hi'),
        );
        expect((await service.parties.get(item.partyId))!.createdAt, _now);
        await service.renameParty(item.partyId, 'Acme Ltd');
        expect((await service.parties.get(item.partyId))!.createdAt, _now);
        final entry = (await service.recentInteractions()).single;
        expect(entry.party.createdAt, _now);
      });

      test('export and import keep each party createdAt', () async {
        final source = await open();
        final created = DateTime.utc(2024, 2, 29, 8, 30, 0, 123);
        await source.service.importLedger(
          LedgerSnapshot(
            generatedAt: _now,
            parties: [
              Party(id: 'p', name: 'Old Friend', createdAt: created),
              const Party(id: 'q', name: 'No Date'),
            ],
            interactions: [
              Interaction(
                id: 'i',
                partyId: 'q',
                summary: 'First contact',
                timestamp: DateTime.utc(2025),
                createdAt: DateTime.utc(2025, 3, 4),
              ),
            ],
          ),
        );
        final json = (await source.service.snapshot()).toJson();
        expect(json, contains('"createdAt": "2024-02-29T08:30:00.123Z"'));

        final target = await open();
        await target.service.importLedger(LedgerSnapshot.fromJson(json));
        expect((await target.service.parties.get('p'))!.createdAt, created);
        expect(
          (await target.service.parties.get('q'))!.createdAt,
          DateTime.utc(2025, 3, 4),
        );
      });

      test('a direct import or restore keeps the given createdAt', () async {
        final store = await open();
        final created = DateTime.utc(2023, 5, 6);
        await store.service.interactions.importAll(
          parties: [Party(id: 'p', name: 'Kept', createdAt: created)],
          interactions: const [],
        );
        await store.service.parties.restore(
          Party(id: 'r', name: 'Restored', createdAt: created),
        );
        for (final id in ['p', 'r']) {
          expect((await store.service.parties.get(id))!.createdAt, created);
        }
      });
    });
  }

  test(
    'the snapshot does not read parties and interactions separately',
    () async {
      // A party store whose list() returns a stale result after a delay, as a
      // separate read would if a write landed between the two reads.
      final db = await AppDatabase.inMemory();
      addTearDown(db.close);
      final gate = Completer<void>();
      final parties = _StaleParties(LocalPartyRepository(db), gate.future);
      final service = CrmService(
        parties: parties,
        interactions: LocalInteractionRepository(db),
        clock: FixedClock(_now),
      );
      await service.createInteraction(
        const CreateInteractionCommand(partyName: 'Acme', summary: 'First'),
      );
      final exporting = service.snapshot();
      await service.createInteraction(
        const CreateInteractionCommand(partyName: 'Late', summary: 'Second'),
      );
      gate.complete();
      final snapshot = await exporting;
      final ids = {for (final p in snapshot.parties) p.id};
      expect(
        snapshot.interactions.every((i) => ids.contains(i.partyId)),
        isTrue,
      );
      LedgerSnapshot.fromJson(snapshot.toJson());
    },
  );

  group('createdAt in the JSON (#76)', () {
    String file(Object? createdAt) => jsonEncode({
      'format': LedgerSnapshot.format,
      'formatVersion': 1,
      'generatedAt': '2026-01-01T00:00:00.000Z',
      'parties': [
        {'id': 'p', 'name': 'P', 'createdAt': ?createdAt},
      ],
      'interactions': <Object?>[],
    });

    test('is optional and read when present', () {
      expect(
        LedgerSnapshot.fromJson(file(null)).parties.single.createdAt,
        isNull,
      );
      expect(
        LedgerSnapshot.fromJson(file('2025-06-07T08:09:10.000Z'))
            .parties
            .single
            .createdAt,
        DateTime.utc(2025, 6, 7, 8, 9, 10),
      );
    });

    test('an invalid value is refused', () {
      expect(
        () => LedgerSnapshot.fromJson(file('soon')),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('"createdAt" of party 1'),
          ),
        ),
      );
    });

    test('is the only key added to the version 1 party shape', () {
      final json = LedgerSnapshot(
        generatedAt: _now,
        parties: [Party(id: 'p', name: 'P', createdAt: _now)],
        interactions: const [],
      ).toJson();
      final party =
          ((jsonDecode(json) as Map)['parties'] as List).single as Map;
      expect(party.keys, ['id', 'name', 'createdAt']);
      expect((jsonDecode(json) as Map)['formatVersion'], 1);
    });
  });
}

class _StaleParties implements PartyRepository {
  _StaleParties(this._inner, this._gate);
  final PartyRepository _inner;
  final Future<void> _gate;
  @override
  Future<List<Party>> list() async {
    final result = await _inner.list();
    await _gate;
    return result;
  }

  @override
  Future<List<PartySummary>> summaries({String filter = ''}) =>
      _inner.summaries(filter: filter);
  @override
  Future<Party> findOrCreate(String name) => _inner.findOrCreate(name);
  @override
  Future<Party?> get(PartyId id) => _inner.get(id);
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
