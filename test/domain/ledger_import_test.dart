import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';

final _clock = FixedClock(DateTime.utc(2026, 11, 15, 12));

/// A store under test, plus a way to count every row it holds.
typedef _Store = ({CrmService service, Future<int> Function() rows});

final _stores = <String, Future<_Store> Function()>{
  'memory': () async {
    final service = CrmService.inMemory(clock: _clock);
    return (
      service: service,
      rows: () async =>
          (await service.parties.list()).length +
          await service.interactions.count(),
    );
  },
  'SQLite': () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    return (
      service: CrmService(
        parties: LocalPartyRepository(db),
        interactions: LocalInteractionRepository(db),
        clock: _clock,
      ),
      rows: () async {
        var total = 0;
        for (final table in [
          'parties',
          'interactions',
          'interaction_references',
          'interaction_search',
        ]) {
          total += await db.debugCount(table);
        }
        return total;
      },
    );
  },
};

String _fixture() => File('test/fixtures/ledger_v1.json').readAsStringSync();

/// The fixture as a mutable JSON map, for building broken variants.
Map<String, Object?> _json() => jsonDecode(_fixture()) as Map<String, Object?>;
List<Map<String, Object?>> _parties(Map<String, Object?> json) =>
    (json['parties']! as List).cast<Map<String, Object?>>();
List<Map<String, Object?>> _interactions(Map<String, Object?> json) =>
    (json['interactions']! as List).cast<Map<String, Object?>>();

Interaction _interaction(String id, String partyId, {List<String>? refs}) =>
    Interaction(
      id: id,
      partyId: partyId,
      summary: 'Summary $id',
      timestamp: DateTime.utc(2026, 1, 2),
      createdAt: DateTime.utc(2026, 1, 2),
      referenceNumbers: refs ?? const [],
    );

Matcher _formatError(Pattern message) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(message)),
);

void main() {
  group('LedgerSnapshot.fromJson (#63)', () {
    test('reads a real version 1 export', () {
      final ledger = LedgerSnapshot.fromJson(_fixture());
      expect(ledger.generatedAt, DateTime.utc(2026, 11, 15, 12));
      expect(ledger.parties.map((p) => p.name), [
        'BrightSure Insurance',
        'Quiet Party',
        'Ärzte Kammer',
      ]);
      expect(ledger.interactions, hasLength(3));
      final first = ledger.interactions.first;
      expect(first.referenceNumbers, ['CLM-1001', 'POL-77']);
      expect(first.followUp!.hasTime, isTrue);
      expect(first.followUp!.status, FollowUpStatus.completed);
      expect(ledger.interactions[1].contactName, isNull);
      expect(ledger.interactions[1].method, CommunicationMethod.email);
      expect(ledger.interactions[2].followUp, isNull);
    });

    test('a version 1 file without followUp.hasTime still reads', () {
      final json = _json();
      (_interactions(json).first['followUp']! as Map).remove('hasTime');
      final ledger = LedgerSnapshot.fromJson(jsonEncode(json));
      expect(ledger.interactions.first.followUp!.hasTime, isFalse);
    });

    test('a newer version gets the newer-version message', () {
      final json = _json()
        ..['formatVersion'] = LedgerSnapshot.formatVersion + 1;
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(json)),
        _formatError('made by a newer version'),
      );
    });

    for (final version in <Object?>[0, -1, '1', 1.5, null]) {
      test('rejects format version ${jsonEncode(version)}', () {
        final json = _json()..['formatVersion'] = version;
        expect(
          () => LedgerSnapshot.fromJson(jsonEncode(json)),
          _formatError('unsupported format version'),
        );
      });
    }

    test('rejects duplicate interaction IDs, even with other references', () {
      final json = _json();
      final list = _interactions(json);
      list[2]['id'] = list[0]['id'];
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(json)),
        _formatError('two interactions share the ID'),
      );
    });

    test('rejects duplicate party IDs', () {
      final json = _json();
      final list = _parties(json);
      list[1]['id'] = list[0]['id'];
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(json)),
        _formatError('two parties share the ID'),
      );
    });

    test('rejects blank IDs', () {
      final blankParty = _json();
      _parties(blankParty)[1]['id'] = '  ';
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(blankParty)),
        _formatError('blank ID'),
      );
      final blankInteraction = _json();
      _interactions(blankInteraction)[0]['id'] = '';
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(blankInteraction)),
        _formatError('blank ID'),
      );
    });

    test('rejects an interaction whose party is missing', () {
      final json = _json();
      _interactions(json)[1]['partyId'] = 'nobody';
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(json)),
        _formatError('missing party "nobody"'),
      );
    });

    final damaged = <String, void Function(Map<String, Object?>)>{
      'missing generatedAt': (json) => json.remove('generatedAt'),
      'missing parties': (json) => json.remove('parties'),
      'missing interactions': (json) => json.remove('interactions'),
      'party without name': (json) => _parties(json)[0].remove('name'),
      'party name not text': (json) => _parties(json)[0]['name'] = 7,
      'interaction without summary': (json) =>
          _interactions(json)[0].remove('summary'),
      'interaction without partyId': (json) =>
          _interactions(json)[0].remove('partyId'),
      'invalid timestamp': (json) =>
          _interactions(json)[0]['timestamp'] = 'yesterday',
      'unknown method': (json) => _interactions(json)[0]['method'] = 'fax',
      'references not a list': (json) =>
          _interactions(json)[0]['referenceNumbers'] = 'CLM-1',
      'reference not text': (json) =>
          _interactions(json)[0]['referenceNumbers'] = [1],
      'unknown follow-up status': (json) =>
          (_interactions(json)[0]['followUp']! as Map)['status'] = 'maybe',
      'contact name not text': (json) =>
          _interactions(json)[0]['contactName'] = 3,
      'interaction not an object': (json) =>
          (json['interactions']! as List)[0] = 'oops',
    };
    damaged.forEach((name, damage) {
      test('rejects a file with $name', () {
        final json = _json();
        damage(json);
        expect(
          () => LedgerSnapshot.fromJson(jsonEncode(json)),
          _formatError('incomplete or damaged'),
        );
      });
    });

    test('rejects a blank summary or party name', () {
      final summary = _json();
      _interactions(summary)[0]['summary'] = ' ';
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(summary)),
        _formatError('no summary'),
      );
      final name = _json();
      _parties(name)[0]['name'] = '';
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(name)),
        _formatError('no name'),
      );
    });

    test('rejects a reference listed twice on one interaction', () {
      final json = _json();
      _interactions(json)[0]['referenceNumbers'] = ['CLM-1', 'CLM-1'];
      expect(
        () => LedgerSnapshot.fromJson(jsonEncode(json)),
        _formatError('lists the reference "CLM-1" twice'),
      );
    });
  });

  group('party name clashes (#77)', () {
    for (final (first, second) in [
      ('Acme', 'acme'),
      ('Ärzte', 'ärzte'),
      ('ÉNERGIE', 'énergie'),
    ]) {
      test('rejects "$first" and "$second" and names both', () {
        final json = _json();
        _parties(json)[0]['name'] = first;
        _parties(json)[1]['name'] = second;
        expect(
          () => LedgerSnapshot.fromJson(jsonEncode(json)),
          throwsA(
            isA<FormatException>()
                .having((e) => e.message, 'message', contains('"$first"'))
                .having((e) => e.message, 'message', contains('"$second"')),
          ),
        );
      });
    }

    test('names that differ by more than case are fine', () {
      final json = _json();
      _parties(json)[0]['name'] = 'Ärzte';
      _parties(json)[1]['name'] = 'Arzte';
      expect(LedgerSnapshot.fromJson(jsonEncode(json)).parties, hasLength(3));
    });
  });

  for (final MapEntry(key: storeName, value: open) in _stores.entries) {
    group('import into $storeName', () {
      test('a version 1 export round-trips unchanged', () async {
        final store = await open();
        await store.service.importLedger(LedgerSnapshot.fromJson(_fixture()));
        expect(store.service.revision.value, 1);
        final again = (await store.service.snapshot()).toJson();
        // The re-export adds each party's createdAt (#76), filled in from
        // its earliest interaction or else the import time.
        final reread = jsonDecode(again) as Map<String, Object?>;
        expect(
          [for (final p in _parties(reread)) p['createdAt']],
          [
            '2026-03-01T09:35:12.123Z',
            '2026-11-15T12:00:00.000Z',
            '2026-04-12T14:01:00.000Z',
          ],
        );
        // Otherwise byte-for-byte identical to the original file.
        String strip(String s) => s
            .trim()
            .replaceAll(RegExp(r'"generatedAt": "[^"]+"'), '')
            .replaceAll(RegExp(r',\n      "createdAt": "[^"]+"\n'), '\n');
        expect(strip(again), strip(_fixture()));
        expect(
          (await store.service.searchInteractions('CLM-1001')).map((i) => i.id),
          [
            '7c2e9a4b-1d6f-4b8c-9e3a-5f7d2b1c8e13',
            '9e3b1c7a-4d2f-4e8a-b5c6-1a7d9f2e4b11',
          ],
        );
      });

      final invalid = <String, LedgerSnapshot>{
        'duplicate interaction IDs with different references': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [Party(id: 'p', name: 'P')],
          interactions: [
            _interaction('same', 'p', refs: ['A-1']),
            _interaction('same', 'p', refs: ['B-2']),
          ],
        ),
        'duplicate party IDs': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [
            Party(id: 'p', name: 'One'),
            Party(id: 'p', name: 'Two'),
          ],
          interactions: const [],
        ),
        'a blank party ID': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [Party(id: ' ', name: 'Blank')],
          interactions: const [],
        ),
        'a blank interaction ID': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [Party(id: 'p', name: 'P')],
          interactions: [_interaction('', 'p')],
        ),
        'a missing parent party': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [Party(id: 'p', name: 'P')],
          interactions: [_interaction('ok', 'p'), _interaction('x', 'gone')],
        ),
        'an ASCII name clash': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [
            Party(id: 'a', name: 'Acme'),
            Party(id: 'b', name: 'ACME'),
          ],
          interactions: const [],
        ),
        'a non-ASCII name clash': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [
            Party(id: 'a', name: 'Ärzte'),
            Party(id: 'b', name: 'ärzte'),
          ],
          interactions: [_interaction('i', 'a')],
        ),
        'a duplicate reference': LedgerSnapshot(
          generatedAt: DateTime.utc(2026),
          parties: const [Party(id: 'p', name: 'P')],
          interactions: [
            _interaction('i', 'p', refs: ['R', 'R']),
          ],
        ),
      };
      invalid.forEach((name, ledger) {
        test('direct import with $name writes nothing', () async {
          final store = await open();
          await expectLater(
            store.service.importLedger(ledger),
            throwsFormatException,
          );
          expect(await store.rows(), 0);
          expect(store.service.revision.value, 0);
          // Still empty, so a valid import is accepted afterwards.
          await store.service.importLedger(LedgerSnapshot.fromJson(_fixture()));
          expect(await store.service.interactions.count(), 3);
        });
      });

      test('the name clash error names both parties', () async {
        final store = await open();
        await expectLater(
          store.service.importLedger(invalid['a non-ASCII name clash']!),
          _formatError(RegExp('"Ärzte".*"ärzte"')),
        );
      });

      test('a non-empty ledger is refused without changes', () async {
        final store = await open();
        await store.service.createInteraction(
          const CreateInteractionCommand(partyName: 'Existing', summary: 'Hi'),
        );
        final before = await store.rows();
        final revision = store.service.revision.value;
        await expectLater(
          store.service.importLedger(LedgerSnapshot.fromJson(_fixture())),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              ledgerNotEmptyMessage,
            ),
          ),
        );
        expect(await store.rows(), before);
        expect(store.service.revision.value, revision);
      });
    });
  }

  group('AppDatabase.importLedger (#63)', () {
    Future<AppDatabase> empty() async {
      final db = await AppDatabase.inMemory();
      addTearDown(db.close);
      return db;
    }

    Future<int> rows(AppDatabase db) async =>
        await db.debugCount('parties') +
        await db.debugCount('interactions') +
        await db.debugCount('interaction_references') +
        await db.debugCount('interaction_search');

    test('a duplicate interaction ID fails instead of replacing', () async {
      final db = await empty();
      await expectLater(
        db.importLedger(
          parties: [Party(id: 'p', name: 'P', createdAt: DateTime.utc(2026))],
          interactions: [
            _interaction('same', 'p', refs: ['A-1']),
            _interaction('same', 'p', refs: ['B-2']),
          ],
        ),
        throwsA(anything),
      );
      expect(await rows(db), 0);
    });

    test('a duplicate party ID fails instead of replacing', () async {
      final db = await empty();
      await expectLater(
        db.importLedger(
          parties: [
            Party(id: 'p', name: 'One', createdAt: DateTime.utc(2026)),
            Party(id: 'p', name: 'Two', createdAt: DateTime.utc(2026)),
          ],
          interactions: const [],
        ),
        throwsA(anything),
      );
      expect(await rows(db), 0);
    });

    test('a Unicode-folded name clash fails', () async {
      final db = await empty();
      await expectLater(
        db.importLedger(
          parties: [
            Party(id: 'a', name: 'Ärzte', createdAt: DateTime.utc(2026)),
            Party(id: 'b', name: 'ärzte', createdAt: DateTime.utc(2026)),
          ],
          interactions: const [],
        ),
        throwsA(anything),
      );
      expect(await rows(db), 0);
    });
  });
}
