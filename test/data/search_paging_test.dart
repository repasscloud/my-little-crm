import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _time = DateTime.utc(2026, 11, 11, 9);

/// Rank 0 (exact reference), then rank 2 with one newer record and seven
/// records that share a timestamp and differ only by ID. Inserted out of order
/// so the result order cannot come from insertion order.
const _expected = [
  'ref-a',
  'ref-b',
  'newer',
  't0',
  't1',
  't2',
  't3',
  't4',
  't5',
  't6',
];

List<Interaction> _records(PartyId party) => [
  for (final id in ['t4', 'ref-b', 't0', 't6', 'newer', 't2', 'ref-a'])
    _record(id, party),
  for (final id in ['t5', 't1', 't3']) _record(id, party),
];

Interaction _record(String id, PartyId party) {
  final time = id == 'newer' ? _time.add(const Duration(minutes: 1)) : _time;
  return Interaction(
    id: id,
    partyId: party,
    summary: id.startsWith('ref') ? 'Support call' : 'CASE-1 follow up $id',
    referenceNumbers: id.startsWith('ref') ? const ['CASE-1'] : const [],
    timestamp: time,
    createdAt: time,
  );
}

Future<List<String>> _pageThrough(
  Future<List<SearchEntry>> Function(SearchCursor? after) page,
) async {
  final ids = <String>[];
  SearchCursor? after;
  while (true) {
    final entries = await page(after);
    ids.addAll(entries.map((e) => e.interaction.id));
    if (entries.length < 3) return ids;
    after = SearchCursor.after(entries.last);
  }
}

/// A file database whose search index uses [module] (fts4 or fts5), or null
/// when this SQLite build lacks the module.
Future<AppDatabase?> _openWith(String module) async {
  final directory = await Directory.systemTemp.createTemp('crm-$module-');
  addTearDown(() => directory.delete(recursive: true));
  final path = '${directory.path}/$module.sqlite';
  final initial = await AppDatabase.open(path: path, useFfi: true);
  await initial.close();
  final raw = await databaseFactoryFfi.openDatabase(path);
  await raw.execute('DROP TABLE interaction_search');
  try {
    await raw.execute(
      'CREATE VIRTUAL TABLE interaction_search USING '
      '${module == 'fts4' ? 'fts4(id, summary)' : 'fts5(id UNINDEXED, summary)'}',
    );
  } on DatabaseException {
    return null;
  } finally {
    await raw.close();
  }
  final db = await AppDatabase.open(path: path, useFfi: true);
  addTearDown(db.close);
  return db;
}

void main() {
  for (final module in ['fts5', 'fts4']) {
    test('$module: pages ties across page boundaries without gaps or '
        'repeats', () async {
      final db = await _openWith(module);
      if (db == null) {
        // The bundled FFI SQLite has no FTS4; the macOS integration test
        // pages the same ties through the native FTS4 index.
        markTestSkipped('$module is not available in this SQLite build');
        return;
      }
      final party = await LocalPartyRepository(db).findOrCreate('Acme');
      await db.saveInteractions(_records(party.id));
      final repository = LocalInteractionRepository(db);

      final all = await repository.search('case-1', limit: null);
      expect(all.map((e) => e.interaction.id), _expected);
      expect(all.map((e) => e.rank), [0, 0, 2, 2, 2, 2, 2, 2, 2, 2]);
      expect(all.every((e) => e.party.name == 'Acme'), isTrue);
      expect(
        await _pageThrough(
          (after) => repository.search('case-1', limit: 3, after: after),
        ),
        _expected,
      );
      // FTS prefix tokens in this dialect, in any word order.
      expect(
        await _pageThrough(
          (after) => repository.search('foll cas', limit: 3, after: after),
        ),
        ['newer', for (var i = 0; i < 7; i++) 't$i'],
      );
    });
  }

  test('wildcards are literal in paged search', () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    final party = await LocalPartyRepository(db).findOrCreate('Acme');
    for (final (id, summary) in [
      ('percent', 'Discount 50% agreed'),
      ('underscore', 'File a_b sent'),
      ('slash', r'Path c:\temp checked'),
      ('plain', 'Discount 500 agreed, ab sent'),
    ]) {
      await db.saveInteraction(
        Interaction(
          id: id,
          partyId: party.id,
          summary: summary,
          timestamp: _time,
          createdAt: _time,
        ),
      );
    }
    final repository = LocalInteractionRepository(db);
    Future<List<String>> ids(String query) async => [
      for (final e in await repository.search(query)) e.interaction.id,
    ];
    expect(await ids('0%'), ['percent']);
    expect(await ids('a_b'), ['underscore']);
    expect(await ids(r'c:\t'), ['slash']);
    expect(await ids('%'), ['percent']);
    expect(await ids('_'), ['underscore']);
  });

  test('memory repository pages ties like SQLite', () async {
    final interactions = MemoryInteractionRepository();
    final parties = MemoryPartyRepository(interactions);
    interactions.parties = parties;
    final party = await parties.findOrCreate('Acme');
    await interactions.saveAll(_records(party.id));
    expect(
      (await interactions.search(
        'CASE-1',
        limit: null,
      )).map((e) => e.interaction.id),
      ['newer', for (var i = 0; i < 7; i++) 't$i'],
      reason: 'memory search matches summaries only',
    );
    expect(
      await _pageThrough(
        (after) => interactions.search('case-1', limit: 3, after: after),
      ),
      ['newer', for (var i = 0; i < 7; i++) 't$i'],
    );
    final exact = await interactions.search('support call');
    expect(exact.map((e) => (e.interaction.id, e.rank)), [
      ('ref-a', 1),
      ('ref-b', 1),
    ]);
    expect(exact.first.party.name, 'Acme');
  });

  test(
    'a page of 10,000 matches costs two queries and no party reads',
    () async {
      late final _CountingDatabase counting;
      final db = await AppDatabase.debugInMemory(
        (database) => counting = _CountingDatabase(database),
      );
      addTearDown(db.close);
      final parties = LocalPartyRepository(db);
      for (var p = 0; p < 500; p++) {
        await parties.restore(Party(id: 'p$p', name: 'Party $p'));
      }
      await db.saveInteractions([
        for (var i = 0; i < 10000; i++)
          Interaction(
            id: 'i${i.toString().padLeft(5, '0')}',
            partyId: 'p${i % 500}',
            summary: 'Call $i about the refund',
            // Many records share a timestamp, so pages split ties.
            timestamp: _time.add(Duration(minutes: i ~/ 7)),
            createdAt: _time,
            referenceNumbers: i % 2 == 0 ? ['R-$i'] : const [],
          ),
      ]);
      final service = CrmService(
        parties: parties,
        interactions: LocalInteractionRepository(db),
        clock: FixedClock(_time),
      );

      counting.statements.clear();
      final seen = <String>{};
      SearchCursor? after;
      const pages = 5;
      for (var page = 0; page < pages; page++) {
        final entries = await service.searchPage(
          'refund',
          limit: 50,
          after: after,
        );
        expect(entries, hasLength(50));
        for (final entry in entries) {
          expect(seen.add(entry.interaction.id), isTrue);
          final index = int.parse(entry.interaction.id.substring(1));
          expect(entry.party.name, 'Party ${index % 500}');
          expect(entry.interaction.referenceNumbers, [
            if (index.isEven) 'R-$index',
          ]);
        }
        after = SearchCursor.after(entries.last);
      }
      final statements = List.of(counting.statements);

      // One-off FTS dialect check, then per page: the joined search and one
      // batched reference read. Never a per-row party (or reference) query.
      expect(
        statements.where((s) => s.contains('sqlite_master')),
        hasLength(1),
      );
      expect(statements, hasLength(1 + 2 * pages));
      expect(
        statements.where((s) => RegExp(r'FROM\s+parties\b').hasMatch(s)),
        isEmpty,
      );
      // Newest first: the first page starts with the newest record.
      expect(seen, contains('i09999'));

      // For comparison, the previous screen loaded every match (one search
      // plus a reference read per 500 rows) and then read the party of each
      // built row: 71 queries for the first 50 rows on screen.
      counting.statements.clear();
      final everything = await db.searchInteractions('refund');
      for (final item in everything.take(50)) {
        await parties.get(item.partyId);
      }
      expect(everything, hasLength(10000));
      expect(counting.statements, hasLength(1 + 10000 ~/ 500 + 50));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

/// Records the SQL of every read and forwards what AppDatabase uses.
class _CountingDatabase implements Database {
  _CountingDatabase(this._inner);
  final Database _inner;
  final statements = <String>[];

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) {
    statements.add(sql);
    return _inner.rawQuery(sql, arguments);
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) {
    statements.add('SELECT FROM $table WHERE $where');
    return _inner.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      _inner.execute(sql, arguments);

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) => _inner.insert(
    table,
    values,
    nullColumnHack: nullColumnHack,
    conflictAlgorithm: conflictAlgorithm,
  );

  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) action, {
    bool? exclusive,
  }) => _inner.transaction(action, exclusive: exclusive);

  @override
  Future<void> close() => _inner.close();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
