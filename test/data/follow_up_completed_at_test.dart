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
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'legacy_databases.dart';

Future<String> _tempPath() async {
  final directory = await Directory.systemTemp.createTemp('crm-v5-');
  addTearDown(() => directory.delete(recursive: true));
  return '${directory.path}/crm.sqlite';
}

Future<List<Map<String, Object?>>> _raw(String path, String sql) async {
  final db = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
  );
  try {
    return await db.rawQuery(sql);
  } finally {
    await db.close();
  }
}

/// A clock the test can move.
class _Clock implements Clock {
  DateTime value = DateTime.utc(2026, 12, 15, 9);
  @override
  DateTime now() => value;
}

void main() {
  setUpAll(sqfliteFfiInit);

  group('migration to schema 5 (#101)', () {
    for (final version in [1, 2, 3, 4]) {
      test('from schema $version keeps every record and field, adds a NULL '
          'completion time, and keeps a pre-migration copy', () async {
        final path = await _tempPath();
        await writeLegacyDatabase(path, version: version);
        final parties = await _raw(path, 'SELECT * FROM parties ORDER BY id');
        final items = await _raw(
          path,
          'SELECT * FROM interactions ORDER BY id',
        );
        final references = await _raw(
          path,
          'SELECT interaction_id, value FROM interaction_references '
          'ORDER BY interaction_id, value',
        );

        final db = await AppDatabase.open(path: path, useFfi: true);
        addTearDown(db.close);

        final copies = Directory(File(path).parent.path)
            .listSync()
            .map((e) => e.uri.pathSegments.last)
            .where((n) => n.startsWith('crm.sqlite.pre-v$version-'))
            .toList();
        expect(copies, hasLength(1), reason: 'the A3 copy before upgrading');
        expect(
          (await _raw(
            '${File(path).parent.path}/${copies.single}',
            'PRAGMA user_version',
          )).single.values.single,
          version,
        );

        final (storedParties, storedItems) = await db.snapshot();
        expect(storedParties.map((p) => p.id), parties.map((r) => r['id']));
        for (final (index, row) in parties.indexed) {
          expect(storedParties[index].name, row['name']);
          expect(
            storedParties[index].createdAt,
            DateTime.parse(row['created_at']! as String),
          );
        }
        final byId = {for (final i in storedItems) i.id: i};
        expect(byId.keys.toSet(), items.map((r) => r['id']).toSet());
        for (final row in items) {
          final item = byId[row['id']]!;
          DateTime? date(String column) => row[column] == null
              ? null
              : DateTime.parse(row[column]! as String);
          expect(item.partyId, row['party_id']);
          expect(item.summary, row['summary']);
          expect(item.timestamp, date('timestamp'));
          expect(item.createdAt, date('created_at'));
          expect(item.method.name, row['method']);
          expect(item.contactName, row['contact_name']);
          expect(item.commitment, row['commitment']);
          expect(item.followUp?.dueAt, date('follow_up_due_at'));
          expect(item.followUp?.status.name, row['follow_up_status']);
          expect(
            item.followUp?.hasTime ?? false,
            (row['follow_up_has_time'] as int? ?? 0) == 1,
          );
          expect(item.followUpCompletedAt, isNull, reason: 'none invented');
          expect(item.referenceNumbers, [
            for (final r in references)
              if (r['interaction_id'] == row['id']) r['value'],
          ]);
        }
        expect(byId['later']!.followUp!.status, FollowUpStatus.completed);

        final after = await _raw(
          path,
          'SELECT follow_up_completed_at FROM interactions',
        );
        expect(
          after.map((r) => r['follow_up_completed_at']),
          everyElement(isNull),
        );
        expect(
          (await _raw(path, 'PRAGMA user_version')).single.values.single,
          AppDatabase.schemaVersion,
        );
        expect(
          await db.debugIndexExists('interactions_follow_up_completed'),
          isTrue,
        );
      });
    }

    test('a failed schema-5 step rolls back to a usable schema-4 file and '
        'keeps the copy', () async {
      final path = await _tempPath();
      await writeLegacyDatabase(path, version: 4);
      final before = await _raw(path, 'SELECT * FROM interactions ORDER BY id');
      AppDatabase.debugMigrationFailpoint = (point) {
        if (point == 'v5-column-added') throw StateError('injected');
      };
      addTearDown(() => AppDatabase.debugMigrationFailpoint = null);

      await expectLater(
        AppDatabase.open(path: path, useFfi: true),
        throwsA(isA<StateError>()),
      );

      expect((await _raw(path, 'PRAGMA user_version')).single.values.single, 4);
      final columns = [
        for (final c in await _raw(path, 'PRAGMA table_info(interactions)'))
          c['name'],
      ];
      expect(columns, isNot(contains('follow_up_completed_at')));
      expect(
        await _raw(path, 'SELECT * FROM interactions ORDER BY id'),
        before,
      );
      expect(
        Directory(File(path).parent.path)
            .listSync()
            .where((e) => e.path.contains('.pre-v4-')),
        hasLength(1),
      );

      // Once the cause is gone, the same file upgrades normally.
      AppDatabase.debugMigrationFailpoint = null;
      final db = await AppDatabase.open(path: path, useFfi: true);
      addTearDown(db.close);
      expect(await db.countInteractions(), before.length);
    });
  });

  final stores = <String, Future<CrmService> Function(Clock)>{
    'memory': (clock) async => CrmService.inMemory(clock: clock),
    'sqlite': (clock) async {
      final db = await AppDatabase.open(path: await _tempPath(), useFfi: true);
      addTearDown(db.close);
      return CrmService(
        parties: LocalPartyRepository(db, clock: clock),
        interactions: LocalInteractionRepository(db, clock: clock),
        clock: clock,
      );
    },
  };

  for (final MapEntry(key: name, value: open) in stores.entries) {
    group('completion time ($name)', () {
      late _Clock clock;
      late CrmService service;
      late Interaction item;

      setUp(() async {
        clock = _Clock();
        service = await open(clock);
        item = await service.createInteraction(
          CreateInteractionCommand(
            partyName: 'Acme Insurance',
            summary: 'Premium disputed',
            followUpDueAt: DateTime.utc(2026, 12, 20),
          ),
        );
      });

      Future<Interaction> reload() async =>
          (await service.getInteraction(item.id))!;

      Future<Interaction> edit(FollowUp? followUp) async {
        final current = await reload();
        return service.updateInteraction(
          UpdateInteractionCommand(
            interaction: Interaction(
              id: current.id,
              partyId: current.partyId,
              summary: current.summary,
              timestamp: current.timestamp,
              createdAt: current.createdAt,
              followUp: followUp,
            ),
            summary: 'Edited',
          ),
        );
      }

      test('is set from the service clock when completed', () async {
        expect((await reload()).followUpCompletedAt, isNull);
        clock.value = DateTime.utc(2026, 12, 16, 14, 30);
        await service.completeFollowUp(item.id);
        expect(
          (await reload()).followUpCompletedAt,
          DateTime.utc(2026, 12, 16, 14, 30),
        );
      });

      test(
        'is kept through an edit, even of the date, while completed',
        () async {
          clock.value = DateTime.utc(2026, 12, 16);
          await service.completeFollowUp(item.id);
          clock.value = DateTime.utc(2026, 12, 18);
          // The editor builds a new FollowUp that keeps the status only.
          await edit(
            FollowUp(
              dueAt: DateTime.utc(2027, 1, 5),
              status: FollowUpStatus.completed,
            ),
          );
          final edited = await reload();
          expect(edited.followUp!.dueAt, DateTime.utc(2027, 1, 5));
          expect(edited.followUpCompletedAt, DateTime.utc(2026, 12, 16));
        },
      );

      test('is cleared when the follow-up is reopened or removed', () async {
        await service.completeFollowUp(item.id);
        await edit(FollowUp(dueAt: DateTime.utc(2026, 12, 20)));
        expect((await reload()).followUp!.status, FollowUpStatus.open);
        expect((await reload()).followUpCompletedAt, isNull);

        await service.completeFollowUp(item.id);
        await edit(null);
        expect((await reload()).followUp, isNull);
        expect((await reload()).followUpCompletedAt, isNull);
      });

      test('recently completed covers the last 14 days', () async {
        Future<String> add(String summary, DateTime done) async {
          final created = await service.createInteraction(
            CreateInteractionCommand(
              partyName: 'Acme Insurance',
              summary: summary,
              followUpDueAt: DateTime.utc(2026, 11, 1),
            ),
          );
          clock.value = done;
          await service.completeFollowUp(created.id);
          return created.id;
        }

        final old = await add('Old', DateTime.utc(2026, 11, 30));
        final edge = await add('Edge', DateTime.utc(2026, 12, 1, 9));
        final fresh = await add('Fresh', DateTime.utc(2026, 12, 14));
        clock.value = DateTime.utc(2026, 12, 15, 9);
        expect(CrmService.recentlyCompletedWindow, const Duration(days: 14));
        final recent = await service.recentlyCompletedFollowUps();
        expect(recent.map((i) => i.id), [fresh, edge]);
        expect(recent.map((i) => i.id), isNot(contains(old)));
      });
    });
  }

  group('export and import', () {
    test('the completion time round-trips as an optional field', () async {
      final service = CrmService.inMemory(
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9, 30)),
      );
      final item = await service.createInteraction(
        CreateInteractionCommand(
          partyName: 'Acme Insurance',
          summary: 'Premium disputed',
          followUpDueAt: DateTime.utc(2026, 12, 20),
        ),
      );
      await service.createInteraction(
        CreateInteractionCommand(
          partyName: 'Acme Insurance',
          summary: 'Still open',
          followUpDueAt: DateTime.utc(2026, 12, 21),
        ),
      );
      await service.completeFollowUp(item.id);
      final json = (await service.snapshot()).toJson();
      final followUps = {
        for (final i in (jsonDecode(json) as Map)['interactions'] as List)
          (i as Map)['id']: i['followUp'] as Map,
      };
      expect(followUps[item.id]!['completedAt'], '2026-12-15T09:30:00.000Z');
      expect(
        followUps.values.where((f) => !f.containsKey('completedAt')),
        hasLength(1),
        reason: 'left out while open',
      );

      final copy = CrmService.inMemory();
      await copy.importLedger(LedgerSnapshot.fromJson(json));
      expect(
        (await copy.getInteraction(item.id))!.followUpCompletedAt,
        DateTime.utc(2026, 12, 15, 9, 30),
      );
    });

    Map<String, Object?> exportWith(Map<String, Object?> followUp) => {
      'format': 'my-little-crm-ledger',
      'formatVersion': 1,
      'encrypted': false,
      'generatedAt': '2026-12-15T00:00:00.000Z',
      'parties': [
        {'id': 'p', 'name': 'Acme'},
      ],
      'interactions': [
        {
          'id': 'i',
          'partyId': 'p',
          'timestamp': '2026-12-01T00:00:00.000Z',
          'createdAt': '2026-12-01T00:00:00.000Z',
          'method': 'phone',
          'contactName': null,
          'summary': 'Call',
          'referenceNumbers': <String>[],
          'commitment': null,
          'followUp': followUp,
        },
      ],
    };

    test('an older export without it imports with none', () {
      final ledger = LedgerSnapshot.fromJson(
        jsonEncode(
          exportWith({
            'dueAt': '2026-12-02T00:00:00.000Z',
            'hasTime': false,
            'status': 'completed',
          }),
        ),
      );
      expect(ledger.interactions.single.followUpCompletedAt, isNull);
    });

    test('it is dropped for an open follow-up', () {
      final ledger = LedgerSnapshot.fromJson(
        jsonEncode(
          exportWith({
            'dueAt': '2026-12-02T00:00:00.000Z',
            'status': 'open',
            'completedAt': '2026-12-03T00:00:00.000Z',
          }),
        ),
      );
      expect(ledger.interactions.single.followUpCompletedAt, isNull);
    });

    test('an invalid one is refused', () {
      expect(
        () => LedgerSnapshot.fromJson(
          jsonEncode(
            exportWith({
              'dueAt': '2026-12-02T00:00:00.000Z',
              'status': 'completed',
              'completedAt': 'yesterday',
            }),
          ),
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('completion time'),
          ),
        ),
      );
    });
  });
}
