import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:sqflite_common/sqlite_api.dart';

import '../../domain/models.dart';
import 'database_opener_io.dart'
    if (dart.library.js_interop) 'database_opener_web.dart'
    as platform;

/// Versioned SQLite store with Dart-normalized Unicode search values.
class AppDatabase {
  AppDatabase._(this._database, {this.filePath, this.useFfi = false});

  static const schemaVersion = 7;

  /// Replaced only by [replaceFile] (backup restore, #44).
  Database _database;

  /// The database file, or null for an in-memory database.
  final String? filePath;

  /// Whether the file is opened through sqflite_common_ffi.
  final bool useFfi;

  /// Opens the persistent database (native platforms only; the web build is
  /// in-memory only and throws [UnsupportedError]).
  ///
  /// Before upgrading an older schema, a self-contained backup is written to
  /// `crm.sqlite.pre-v<old>-<time>.bak` beside it (newest 3 kept); if that
  /// fails, nothing is upgraded (#80). [writeBackup] replaces the backup
  /// writer in tests. A failed open or upgrade closes its connection and leaves the
  /// file as it was; it is never reset.
  static Future<AppDatabase> open({
    String? path,
    bool useFfi = false,
    @visibleForTesting
    Future<void> Function(String from, String to)? writeBackup,
    bool upgradeBackup = true,
  }) async {
    final database = await _openFile(
      path,
      useFfi: useFfi,
      writeBackup: writeBackup,
      upgradeBackup: upgradeBackup,
    );
    return AppDatabase._(database, filePath: database.path, useFfi: useFfi);
  }

  static Future<Database> _openFile(
    String? path, {
    required bool useFfi,
    Future<void> Function(String from, String to)? writeBackup,
    bool upgradeBackup = true,
  }) => platform.openFileDatabase(
    path,
    fileName: fileName,
    useFfi: useFfi,
    writeBackup: writeBackup,
    upgradeBackup: upgradeBackup,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await db.execute('PRAGMA recursive_triggers = ON');
      },
      onCreate: (db, version) => _createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _addUnicodeSearchColumns(db);
        if (oldVersion < 3) await _normalizeTimestamps(db);
        if (oldVersion < 4) await _addFollowUpTimeAndIndexes(db);
        if (oldVersion < 5) await _addFollowUpCompletedAt(db);
        if (oldVersion < 6) await _addAttachments(db);
        if (oldVersion < 7) await _addContactAddress(db);
      },
    ),
  );

  /// Writes a consistent, self-contained copy of the whole database to the
  /// new file [target]: `VACUUM INTO`, or on SQLite before 3.27 a copy taken
  /// under an exclusive lock (see `snapshotInto`, #44, #116).
  Future<void> snapshotInto(String target) => platform.snapshotInto(
    _database,
    target,
    useFfi: useFfi,
    vacuumInto: !debugNoVacuumInto,
  );

  /// Test-only: behave like SQLite before 3.27, which has no `VACUUM INTO`.
  @visibleForTesting
  bool debugNoVacuumInto = false;

  /// Throws a [StateError] unless SQLite's integrity and foreign-key checks
  /// both pass.
  Future<void> checkIntegrity() async {
    final integrity = await _database.rawQuery('PRAGMA integrity_check');
    if (integrity.length != 1 || integrity.single.values.single != 'ok') {
      throw StateError('The database failed its integrity check');
    }
    if ((await _database.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
      throw StateError('The database has records with missing links');
    }
  }

  /// The derived full-text search table and the triggers that keep it in
  /// step with `interactions`: FTS5 where SQLite has it, otherwise FTS4.
  static Future<void> _createSearch(DatabaseExecutor database) async {
    try {
      await database.execute(
        'CREATE VIRTUAL TABLE interaction_search USING fts5(id UNINDEXED, summary)',
      );
    } on DatabaseException {
      await database.execute(
        'CREATE VIRTUAL TABLE interaction_search USING fts4(id, summary)',
      );
    }
    await database.execute(
      'CREATE TRIGGER interaction_search_insert AFTER INSERT ON interactions BEGIN INSERT INTO interaction_search(id, summary) VALUES(new.id, new.summary); END',
    );
    await database.execute(
      'CREATE TRIGGER interaction_search_delete AFTER DELETE ON interactions BEGIN DELETE FROM interaction_search WHERE id = old.id; END',
    );
    await database.execute(
      'CREATE TRIGGER interaction_search_update AFTER UPDATE ON interactions BEGIN DELETE FROM interaction_search WHERE id = old.id; INSERT INTO interaction_search(id, summary) VALUES(new.id, new.summary); END',
    );
  }

  /// Rebuilds the database file at [path] when this SQLite cannot load its
  /// search table, for example an FTS5 table restored on a device whose
  /// SQLite has only FTS4 (#44). Returns whether it was rebuilt.
  ///
  /// Only for a restore candidate, never the live file. A virtual table whose
  /// module is missing can't be dropped or renamed, and the platforms'
  /// SQLite builds refuse `writable_schema` edits, so the records are copied
  /// instead, column for column, into a new file created by the app's own
  /// schema code (FTS5, else FTS4). The new file's triggers refill the search
  /// table, which is derived from `interactions`. IDs, dates and every
  /// column the schema knows are kept as they were.
  static Future<bool> rebuildUnloadableSearch(
    String path, {
    required bool useFfi,
  }) async {
    final raw = await platform
        .fileDatabaseFactory(useFfi: useFfi)
        .openDatabase(
          path,
          options: OpenDatabaseOptions(singleInstance: false),
        );
    try {
      try {
        await raw.rawQuery('SELECT 1 FROM interaction_search LIMIT 1');
        return false;
      } on DatabaseException catch (error) {
        if (!error.toString().contains('no such module')) return false;
      }
      // Without them an older schema can be upgraded: no migration touches
      // the search table itself.
      for (final trigger in [
        'interaction_search_insert',
        'interaction_search_delete',
        'interaction_search_update',
      ]) {
        await raw.execute('DROP TRIGGER IF EXISTS $trigger');
      }
    } finally {
      await raw.close();
    }
    final old = await _openFile(path, useFfi: useFfi, upgradeBackup: false);
    await old.close();

    final rebuilt = '$path.rebuilt';
    platform.deleteDatabaseFiles(rebuilt);
    final fresh = await _openFile(
      rebuilt,
      useFfi: useFfi,
      upgradeBackup: false,
    );
    try {
      await fresh.execute('ATTACH DATABASE ? AS old', [path]);
      await fresh.transaction((transaction) async {
        for (final table in [
          'parties',
          'interactions',
          'interaction_references',
          'attachments',
          'attachment_chunks',
        ]) {
          final columns = [
            for (final column in await transaction.rawQuery(
              'PRAGMA main.table_info($table)',
            ))
              '"${column['name']}"',
          ].join(', ');
          await transaction.execute(
            'INSERT INTO main.$table ($columns) SELECT $columns FROM old.$table',
          );
        }
      });
      await fresh.execute('DETACH DATABASE old');
    } catch (_) {
      await fresh.close();
      platform.deleteDatabaseFiles(rebuilt);
      rethrow;
    }
    await fresh.close();
    platform.deleteDatabaseFiles(path);
    platform.renameDatabaseFile(rebuilt, path);
    return true;
  }

  /// Throws a [StateError] unless this database has every table, column,
  /// index, trigger and the search table that a newly created database at
  /// [schemaVersion] has. Extra objects are allowed, and the search table may
  /// be FTS5 or FTS4. Used before a restore replaces the live ledger (#44).
  Future<void> checkSchema() async {
    final canonical = await inMemory();
    try {
      final expected = await _schemaObjects(canonical._database);
      final actual = await _schemaObjects(_database);
      for (final MapEntry(key: object, value: columns) in expected.entries) {
        final found = actual[object];
        if (found == null) {
          throw StateError('The database has no $object');
        }
        final missing = columns.difference(found);
        if (missing.isNotEmpty) {
          throw StateError('$object has no ${missing.join(', ')}');
        }
      }
    } finally {
      await canonical.close();
    }
  }

  /// Schema objects by `type name`, with each table's column names. SQLite's
  /// own objects and the search table's FTS shadow tables (which differ
  /// between FTS5 and FTS4) are left out.
  static Future<Map<String, Set<String>>> _schemaObjects(Database db) async {
    final objects = <String, Set<String>>{};
    for (final row in await db.rawQuery(
      'SELECT type, name FROM sqlite_master',
    )) {
      final type = row['type']! as String;
      final name = row['name']! as String;
      if (name.startsWith('sqlite_')) continue;
      if (type == 'table' && name.startsWith('interaction_search_')) continue;
      objects['$type $name'] = type == 'table'
          ? {
              for (final column in await db.rawQuery(
                'PRAGMA table_info("${name.replaceAll('"', '""')}")',
              ))
                column['name']! as String,
            }
          : const {};
    }
    return objects;
  }

  /// Saves, finds, changes and deletes a synthetic interaction through the
  /// app's own write path, inside a transaction that is always rolled back.
  /// Throws if any step fails, for example a trigger that names a missing
  /// table (#44).
  Future<void> checkWritable() async {
    const id = 'restore-write-check-6f1d0b8e';
    final now = DateTime.utc(2000);
    try {
      await _database.transaction((transaction) async {
        await _insertParty(
          Party(id: id, name: '$id party', createdAt: now),
          transaction,
        );
        final item = await _insertInteraction(
          transaction,
          Interaction(
            id: id,
            partyId: id,
            summary: 'zqxwritecheck',
            timestamp: now,
            createdAt: now,
            contactName: 'Check',
            contactAddress: '021 555 123',
            referenceNumbers: const ['ZQX-CHECK'],
            followUp: FollowUp(dueAt: now),
          ),
        );
        await _update(transaction, item.copyWith(summary: 'zqxchanged'));
        final found = await transaction.rawQuery(
          'SELECT id FROM interaction_search WHERE interaction_search MATCH ?',
          ['zqxchanged'],
        );
        if (found.length != 1) {
          throw StateError('The search index does not follow changes');
        }
        await transaction.delete(
          'interactions',
          where: 'id = ?',
          whereArgs: [id],
        );
        await transaction.delete('parties', where: 'id = ?', whereArgs: [id]);
        throw const _RollBack();
      });
    } on _RollBack {
      return;
    }
  }

  /// Closes the connection, runs [swap] (which replaces the file at
  /// [filePath]), then reopens the file, upgrading it if needed. Repositories
  /// keep working on the new connection (#44). If reopening fails the
  /// connection stays closed and the error is rethrown; the caller restores
  /// a kept copy with another [replaceFile].
  Future<void> replaceFile(Future<void> Function() swap) async {
    final path =
        filePath ??
        (throw UnsupportedError('An in-memory database has no file'));
    if (_database.isOpen) await _database.close();
    // The new file's search table may use another FTS dialect (#115).
    _fts4 = null;
    await swap();
    _database = await _openFile(path, useFfi: useFfi);
  }

  /// The live database's file name. Changing it (or its directory, see
  /// `defaultDatabasePath` in database_opener_io.dart) would leave existing
  /// users' data behind, so both are pinned by tests (#54).
  static const fileName = 'crm.sqlite';

  /// A private, throwaway database that is never written to disk or browser
  /// storage: tests, and the demo (#30).
  static Future<AppDatabase> inMemory() async =>
      _memory(await platform.openMemoryDatabase());

  /// An in-memory database used through [wrap], such as a wrapper that
  /// counts the queries a feature runs.
  @visibleForTesting
  static Future<AppDatabase> debugInMemory(
    Database Function(Database database) wrap,
  ) async => _memory(wrap(await platform.openMemoryDatabase()));

  static Future<AppDatabase> _memory(Database database) async {
    try {
      await _createSchema(database);
      await database.execute('PRAGMA foreign_keys = ON');
      await database.execute('PRAGMA recursive_triggers = ON');
    } catch (_) {
      await database.close();
      rethrow;
    }
    return AppDatabase._(database);
  }

  static Future<void> _createSchema(Database database) async {
    await database.execute(
      'CREATE TABLE parties (id TEXT PRIMARY KEY, name TEXT NOT NULL COLLATE NOCASE UNIQUE, created_at TEXT NOT NULL)',
    );
    await database.execute('''CREATE TABLE interactions (
      id TEXT PRIMARY KEY, party_id TEXT NOT NULL REFERENCES parties(id) ON DELETE CASCADE,
      summary TEXT NOT NULL, timestamp TEXT NOT NULL, created_at TEXT NOT NULL,
      method TEXT NOT NULL, contact_name TEXT, commitment TEXT,
      follow_up_due_at TEXT, follow_up_status TEXT)''');
    await _createSearch(database);
    await database.execute(
      'CREATE TABLE interaction_references (interaction_id TEXT NOT NULL REFERENCES interactions(id) ON DELETE CASCADE, value TEXT NOT NULL, PRIMARY KEY (interaction_id, value))',
    );
    await database.execute(
      'CREATE INDEX interactions_party_timestamp ON interactions(party_id, timestamp DESC)',
    );
    await database.execute(
      'CREATE INDEX interaction_references_value ON interaction_references(value)',
    );
    await _addUnicodeSearchColumns(database);
    await _addFollowUpTimeAndIndexes(database);
    await _addFollowUpCompletedAt(database);
    await _addAttachments(database);
    await _addContactAddress(database);
  }

  /// Test-only failure injection inside a schema migration.
  @visibleForTesting
  static void Function(String point)? debugMigrationFailpoint;

  /// Schema 7: the phone number or email address an interaction used, and its
  /// [foldContactAddress] form for search. Older interactions have none.
  static Future<void> _addContactAddress(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(interactions)');
    for (final column in ['contact_address', 'contact_address_search']) {
      if (!columns.any((c) => c['name'] == column)) {
        await database.execute(
          'ALTER TABLE interactions ADD COLUMN $column TEXT',
        );
      }
      debugMigrationFailpoint?.call('v7-$column-added');
    }
  }

  /// Schema 6: files attached to interactions.
  ///
  /// `attachments` describes each file and goes with its interaction.
  /// `attachment_chunks` holds the contents in pieces, because Android can't
  /// read a row over about 2 MB. It deliberately has no foreign key: contents
  /// stay behind when an interaction is deleted, so undo works without
  /// holding files in memory, and [purgeAttachmentContents] drops them later.
  /// Keeping files in the database means backups, restores, rollbacks and
  /// pre-upgrade copies always include them.
  static Future<void> _addAttachments(Database database) async {
    await database.execute(
      'CREATE TABLE IF NOT EXISTS attachments (id TEXT PRIMARY KEY, interaction_id TEXT NOT NULL REFERENCES interactions(id) ON DELETE CASCADE, name TEXT NOT NULL, size INTEGER NOT NULL, added_at TEXT NOT NULL)',
    );
    debugMigrationFailpoint?.call('v6-attachments-added');
    await database.execute(
      'CREATE TABLE IF NOT EXISTS attachment_chunks (attachment_id TEXT NOT NULL, seq INTEGER NOT NULL, data BLOB NOT NULL, PRIMARY KEY (attachment_id, seq))',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS attachments_interaction ON attachments(interaction_id)',
    );
  }

  /// Schema 5: when a follow-up was completed (#101). Follow-ups completed
  /// earlier keep NULL: the time was never recorded, so none is invented.
  /// Like every step, it runs inside sqflite's upgrade transaction, so a
  /// failure rolls the whole upgrade back.
  static Future<void> _addFollowUpCompletedAt(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(interactions)');
    if (!columns.any((c) => c['name'] == 'follow_up_completed_at')) {
      await database.execute(
        'ALTER TABLE interactions ADD COLUMN follow_up_completed_at TEXT',
      );
    }
    debugMigrationFailpoint?.call('v5-column-added');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS interactions_follow_up_completed ON interactions(follow_up_status, follow_up_completed_at)',
    );
  }

  /// Schema 4: optional follow-up due time (#34) and indexes for the paged
  /// home list and the follow-up list (#39).
  static Future<void> _addFollowUpTimeAndIndexes(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(interactions)');
    if (!columns.any((c) => c['name'] == 'follow_up_has_time')) {
      await database.execute(
        'ALTER TABLE interactions ADD COLUMN follow_up_has_time INTEGER NOT NULL DEFAULT 0',
      );
    }
    // Chosen from tool/benchmark/ledger_benchmark_test.dart; see
    // docs/delivery/STAGE-1-REVIEW.md for before/after timings.
    await database.execute(
      'CREATE INDEX IF NOT EXISTS interactions_timestamp_id ON interactions(timestamp DESC, id DESC)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS interactions_follow_up ON interactions(follow_up_status, follow_up_due_at)',
    );
  }

  static Future<void> _addUnicodeSearchColumns(Database database) async {
    // The same Dart lowercase mapping is applied once on migration and on every
    // write/query; SQLite lower() only maps ASCII on these native builds.
    for (final entry in {
      'parties': ['name'],
      'interactions': ['summary', 'contact_name'],
      'interaction_references': ['value'],
    }.entries) {
      for (final column in entry.value) {
        await database.execute(
          'ALTER TABLE ${entry.key} ADD COLUMN ${column}_search TEXT',
        );
      }
      for (final row in await database.rawQuery(
        'SELECT rowid AS migration_rowid, * FROM ${entry.key}',
      )) {
        await database.update(
          entry.key,
          {
            for (final column in entry.value)
              '${column}_search': (row[column] as String?)?.toLowerCase(),
          },
          where: 'rowid = ?',
          whereArgs: [row['migration_rowid']],
        );
      }
    }
    await database.execute(
      'CREATE INDEX parties_name_search ON parties(name_search)',
    );
    await database.execute(
      'CREATE INDEX interactions_contact_search ON interactions(contact_name_search)',
    );
    await database.execute(
      'CREATE INDEX references_value_search ON interaction_references(value_search)',
    );
  }

  static Future<void> _normalizeTimestamps(Database database) async {
    for (final entry in {
      'parties': ['created_at'],
      'interactions': ['timestamp', 'created_at', 'follow_up_due_at'],
    }.entries) {
      for (final row in await database.query(entry.key)) {
        await database.update(
          entry.key,
          {
            for (final column in entry.value)
              if (row[column] != null)
                column: _utc(DateTime.parse(row[column] as String)),
          },
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }
  }

  /// Test-only failure injection (#74): called at named points inside write
  /// transactions (`party-inserted`, `reference-written`). Throwing from it
  /// simulates a crash or constraint failure part-way through a write.
  @visibleForTesting
  void Function(String point)? debugFailpoint;

  Future<Party> findOrCreateParty(Party candidate) => _database.transaction(
    (transaction) async =>
        await _partyByName(candidate.name, transaction) ??
        await _insertParty(candidate, transaction),
  );

  Future<Party?> _partyByName(String name, DatabaseExecutor executor) async {
    // Version 1's ASCII-only uniqueness allowed distinct Unicode spellings
    // that now fold together. Preserve their IDs and prefer an exact spelling;
    // otherwise select the smallest immutable ID for a stable fallback.
    final rows = await executor.rawQuery(
      '''SELECT * FROM parties
      WHERE name_search = ?
      ORDER BY CASE WHEN name COLLATE BINARY = ? THEN 0 ELSE 1 END, id COLLATE BINARY
      LIMIT 1''',
      [name.toLowerCase(), name],
    );
    return rows.isEmpty ? null : _party(rows.single);
  }

  Future<Party?> partyById(PartyId id) async {
    final rows = await _database.query(
      'parties',
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : _party(rows.single);
  }

  Future<List<Party>> allParties() async => Future.wait(
    (await _database.query(
      'parties',
      orderBy: 'name COLLATE NOCASE',
    )).map(_party),
  );

  /// Every party whose folded name contains [filter], with its interaction
  /// count and latest interaction time, in one grouped query (#88).
  Future<List<PartySummary>> partySummaries({String filter = ''}) async {
    final folded = filter.trim().toLowerCase();
    final rows = await _database.rawQuery(
      '''SELECT p.id, p.name, COUNT(i.id) AS interaction_count,
        MAX(i.timestamp) AS last_contact
      FROM parties p LEFT JOIN interactions i ON i.party_id = p.id
      ${folded.isEmpty ? '' : "WHERE p.name_search LIKE ? ESCAPE '\\'"}
      GROUP BY p.id
      ORDER BY p.name COLLATE NOCASE, p.id''',
      [if (folded.isNotEmpty) '%${_escapeLike(folded)}%'],
    );
    return [
      for (final row in rows)
        PartySummary(
          party: Party(id: row['id']! as String, name: row['name']! as String),
          interactionCount: row['interaction_count']! as int,
          lastContact: row['last_contact'] == null
              ? null
              : DateTime.parse(row['last_contact']! as String).toUtc(),
        ),
    ];
  }

  /// Makes `%`, `_` and `\` literal in a `LIKE … ESCAPE '\'` pattern.
  static String _escapeLike(String value) => value
      .replaceAll('\\', '\\\\')
      .replaceAll('%', '\\%')
      .replaceAll('_', '\\_');

  Future<Party> restoreParty(Party party) async {
    await _insertParty(party, _database);
    return party;
  }

  Future<Party> renameParty(PartyId id, String name) => _database.transaction((
    transaction,
  ) async {
    final current = await transaction.query(
      'parties',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (current.isEmpty) throw StateError('Party no longer exists');
    final clash = await transaction.query(
      'parties',
      where: 'name_search = ? AND id != ?',
      whereArgs: [name.toLowerCase(), id],
      limit: 1,
    );
    if (clash.isNotEmpty) throw PartyNameConflict(await _party(clash.single));
    await transaction.update(
      'parties',
      {'name': name, 'name_search': name.toLowerCase()},
      where: 'id = ?',
      whereArgs: [id],
    );
    return (await _party(current.single)).copyWith(name: name);
  });

  /// Returns the removed source party and exactly the IDs that moved (#81).
  Future<MergeRecord> mergeParties({
    required PartyId source,
    required PartyId target,
  }) => _database.transaction((transaction) async {
    final found = await transaction.query(
      'parties',
      where: 'id IN (?, ?)',
      whereArgs: [source, target],
    );
    if (found.length != 2) throw StateError('Party no longer exists');
    final moved = [
      for (final row in await transaction.query(
        'interactions',
        columns: ['id'],
        where: 'party_id = ?',
        whereArgs: [source],
        orderBy: 'id',
      ))
        row['id']! as String,
    ];
    await transaction.update(
      'interactions',
      {'party_id': target},
      where: 'party_id = ?',
      whereArgs: [source],
    );
    await transaction.delete('parties', where: 'id = ?', whereArgs: [source]);
    return MergeRecord(
      source: await _party(found.singleWhere((r) => r['id'] == source)),
      target: target,
      moved: moved,
    );
  });

  /// Undoes [mergeParties] in one transaction, or refuses without changes.
  Future<void> unmergeParties(MergeRecord record) => _database.transaction((
    transaction,
  ) async {
    await _refuseClash(record.source, transaction);
    for (final slice in _slices(record.moved)) {
      final rows = await transaction.query(
        'interactions',
        columns: ['id'],
        where:
            'party_id = ? AND id IN (${List.filled(slice.length, '?').join(', ')})',
        whereArgs: [record.target, ...slice],
      );
      if (rows.length != slice.length) {
        throw StateError(undoChangedMessage);
      }
    }
    await _insertParty(record.source, transaction);
    for (final slice in _slices(record.moved)) {
      await transaction.update(
        'interactions',
        {'party_id': record.source.id},
        where: 'id IN (${List.filled(slice.length, '?').join(', ')})',
        whereArgs: slice,
      );
    }
  });

  /// Deletes a party and its interactions, returning everything removed so
  /// the delete can be undone (#81).
  Future<PartyArchive?> deleteParty(PartyId id) =>
      _database.transaction((transaction) async {
        final rows = await transaction.query(
          'parties',
          where: 'id = ?',
          whereArgs: [id],
        );
        if (rows.isEmpty) return null;
        final interactions = await _load(
          await transaction.query(
            'interactions',
            where: 'party_id = ?',
            whereArgs: [id],
            orderBy: 'timestamp ASC, id ASC',
          ),
          transaction,
        );
        // Delete interactions explicitly (rather than relying only on the
        // cascade) so the FTS delete trigger runs for each row.
        await transaction.delete(
          'interactions',
          where: 'party_id = ?',
          whereArgs: [id],
        );
        await transaction.delete('parties', where: 'id = ?', whereArgs: [id]);
        return PartyArchive(
          party: await _party(rows.single),
          interactions: interactions,
        );
      });

  /// Undoes [deleteParty] with the original IDs in one transaction, or
  /// refuses without changes.
  Future<void> restorePartyArchive(PartyArchive archive) =>
      _database.transaction((transaction) async {
        await _refuseClash(archive.party, transaction);
        final ids = [for (final i in archive.interactions) i.id];
        for (final slice in _slices(ids)) {
          final existing = await transaction.query(
            'interactions',
            columns: ['id'],
            where: 'id IN (${List.filled(slice.length, '?').join(', ')})',
            whereArgs: slice,
            limit: 1,
          );
          if (existing.isNotEmpty) throw StateError(undoChangedMessage);
        }
        await _insertParty(archive.party, transaction);
        for (final item in archive.interactions) {
          await _insertInteraction(transaction, item);
        }
      });

  /// Refuses an undo when a party with [party]'s ID or folded name exists.
  Future<void> _refuseClash(Party party, Transaction transaction) async {
    final clash = await transaction.query(
      'parties',
      where: 'id = ? OR name_search = ?',
      whereArgs: [party.id, party.name.toLowerCase()],
      limit: 1,
    );
    if (clash.isNotEmpty) {
      throw UndoNameClash(clash.single['name']! as String);
    }
  }

  static Iterable<List<String>> _slices(List<String> ids) sync* {
    const size = 500;
    for (var start = 0; start < ids.length; start += size) {
      yield ids.sublist(start, (start + size).clamp(0, ids.length));
    }
  }

  /// Inserts [party]. Its [Party.createdAt] must be set by the caller (the
  /// repository's or service's clock, or the imported value: #76).
  Future<Party> _insertParty(Party party, DatabaseExecutor executor) async {
    final createdAt =
        party.createdAt ??
        (throw ArgumentError.value(party.id, 'party', 'has no createdAt'));
    await executor.insert('parties', {
      'id': party.id,
      'name': party.name,
      'name_search': party.name.toLowerCase(),
      'created_at': _utc(createdAt),
    });
    debugFailpoint?.call('party-inserted');
    return party;
  }

  /// Finds the party named like [candidate] (or inserts [candidate]) and
  /// saves the interaction [build] returns for it, in one transaction, so a
  /// failed write never leaves a new, empty party behind (#74).
  /// With [mustExist], the interaction is changed as by [updateInteraction].
  Future<Interaction> saveWithParty(
    Party candidate,
    Interaction Function(Party party) build, {
    bool mustExist = false,
  }) => _database.transaction((transaction) async {
    final party =
        await _partyByName(candidate.name, transaction) ??
        await _insertParty(candidate, transaction);
    final item = build(party);
    return mustExist ? _update(transaction, item) : _write(transaction, item);
  });

  /// Changes an existing interaction in place. If it was deleted meanwhile,
  /// throws [interactionGoneMessage] instead of recreating it (#103).
  Future<Interaction> updateInteraction(Interaction input) =>
      _database.transaction((transaction) => _update(transaction, input));

  Future<Interaction> _update(Transaction transaction, Interaction item) async {
    final changed = await transaction.update(
      'interactions',
      {
        'party_id': item.partyId,
        'summary': item.summary,
        'summary_search': item.summary.toLowerCase(),
        'timestamp': _utc(item.timestamp),
        'method': item.method.name,
        'contact_name': item.contactName,
        'contact_name_search': item.contactName?.toLowerCase(),
        'contact_address': item.contactAddress,
        'contact_address_search': _foldedAddress(item.contactAddress),
        'commitment': item.commitment,
        'follow_up_due_at': item.followUp == null
            ? null
            : _utc(item.followUp!.dueAt),
        'follow_up_status': item.followUp?.status.name,
        'follow_up_has_time': item.followUp?.hasTime ?? false ? 1 : 0,
        'follow_up_completed_at': _optionalUtc(item.followUpCompletedAt),
      },
      where: 'id = ?',
      whereArgs: [item.id],
    );
    if (changed == 0) throw StateError(interactionGoneMessage);
    await transaction.delete(
      'interaction_references',
      where: 'interaction_id = ?',
      whereArgs: [item.id],
    );
    for (final reference in item.referenceNumbers) {
      await transaction.insert('interaction_references', {
        'interaction_id': item.id,
        'value': reference,
        'value_search': reference.toLowerCase(),
      });
      debugFailpoint?.call('reference-written');
    }
    await _writeAttachments(transaction, item);
    final createdAt = await transaction.query(
      'interactions',
      columns: ['created_at'],
      where: 'id = ?',
      whereArgs: [item.id],
    );
    return item.copyWith(
      createdAt: DateTime.parse(createdAt.single['created_at']! as String),
    );
  }

  /// Marks an open follow-up completed in one statement, without rewriting
  /// the rest of the record from a possibly stale copy. Returns whether a
  /// follow-up was changed.
  Future<bool> completeFollowUp(
    InteractionId id, {
    required DateTime at,
  }) async =>
      await _database.update(
        'interactions',
        {
          'follow_up_status': FollowUpStatus.completed.name,
          'follow_up_completed_at': _utc(at),
        },
        where: 'id = ? AND follow_up_status = ?',
        whereArgs: [id, FollowUpStatus.open.name],
      ) >
      0;

  /// Every party and interaction (with references) read in one transaction,
  /// so a concurrent rename, merge or new record cannot leave an
  /// interaction pointing at a party missing from the result (#74).
  Future<(List<Party>, List<Interaction>)> snapshot() => _database.transaction((
    transaction,
  ) async {
    final parties = await Future.wait(
      (await transaction.query(
        'parties',
        orderBy: 'name COLLATE NOCASE',
      )).map(_party),
    );
    final interactions = await _load(
      await transaction.query('interactions', orderBy: 'timestamp ASC, id ASC'),
      transaction,
    );
    return (parties, interactions);
  });

  Future<Interaction> saveInteraction(Interaction input) =>
      _database.transaction((transaction) => _write(transaction, input));

  /// Imports a whole ledger in one transaction. The emptiness check runs
  /// inside it too, so an interrupted or failed import leaves nothing behind.
  /// Rows are plainly inserted, never replaced, so a repeated ID fails the
  /// import instead of silently collapsing two records into one (#63).
  Future<void> importLedger({
    required List<Party> parties,
    required List<Interaction> interactions,
  }) => _database.transaction((transaction) async {
    final existing = await transaction.rawQuery(
      'SELECT (SELECT COUNT(*) FROM parties) + '
      '(SELECT COUNT(*) FROM interactions) AS n',
    );
    if ((existing.single['n']! as int) > 0) {
      throw StateError(ledgerNotEmptyMessage);
    }
    for (final party in parties) {
      await _insertParty(party, transaction);
    }
    // The UNIQUE NOCASE constraint only folds ASCII; lookups fold Unicode via
    // name_search, so "Ärzte" and "ärzte" must be refused here too (#77).
    final clashes = await transaction.rawQuery(
      'SELECT name_search FROM parties GROUP BY name_search '
      'HAVING COUNT(*) > 1 LIMIT 1',
    );
    if (clashes.isNotEmpty) {
      throw StateError('Two parties have the same name apart from case');
    }
    for (final item in interactions) {
      await _insertInteraction(transaction, item);
    }
  });

  /// Saves many interactions in one transaction: all or nothing.
  Future<void> saveInteractions(List<Interaction> items) =>
      _database.transaction((transaction) async {
        for (final item in items) {
          await _write(transaction, item);
        }
      });

  /// Creates the interaction, or changes it in place if it exists. Never
  /// `INSERT OR REPLACE`: that deletes the old row first, which would cascade
  /// to the attachments.
  Future<Interaction> _write(Transaction transaction, Interaction item) async {
    final existing = await transaction.query(
      'interactions',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [item.id],
    );
    return existing.isEmpty
        ? _insertInteraction(transaction, item)
        : _update(transaction, item);
  }

  /// Inserts an interaction with its references and attachments. An existing
  /// ID (or a repeated reference) throws.
  Future<Interaction> _insertInteraction(
    Transaction transaction,
    Interaction item,
  ) async {
    await transaction.insert('interactions', {
      'id': item.id,
      'party_id': item.partyId,
      'summary': item.summary,
      'summary_search': item.summary.toLowerCase(),
      'timestamp': _utc(item.timestamp),
      'created_at': _utc(item.createdAt),
      'method': item.method.name,
      'contact_name': item.contactName,
      'contact_name_search': item.contactName?.toLowerCase(),
      'contact_address': item.contactAddress,
      'contact_address_search': _foldedAddress(item.contactAddress),
      'commitment': item.commitment,
      'follow_up_due_at': item.followUp == null
          ? null
          : _utc(item.followUp!.dueAt),
      'follow_up_status': item.followUp?.status.name,
      'follow_up_has_time': item.followUp?.hasTime ?? false ? 1 : 0,
      'follow_up_completed_at': _optionalUtc(item.followUpCompletedAt),
    });
    for (final reference in item.referenceNumbers) {
      await transaction.insert('interaction_references', {
        'interaction_id': item.id,
        'value': reference,
        'value_search': reference.toLowerCase(),
      });
      debugFailpoint?.call('reference-written');
    }
    await _writeAttachments(transaction, item);
    return item;
  }

  /// Small enough for Android's 2 MB cursor window.
  static const _chunkBytes = 512 * 1024;

  /// Makes the stored attachments of [item] match its list: removes the ones
  /// it no longer has and adds new ones, whose contents must already be
  /// stored (see [putAttachmentContent]).
  Future<void> _writeAttachments(
    Transaction transaction,
    Interaction item,
  ) async {
    final stored = {
      for (final row in await transaction.query(
        'attachments',
        columns: ['id'],
        where: 'interaction_id = ?',
        whereArgs: [item.id],
      ))
        row['id']! as String,
    };
    final wanted = {for (final a in item.attachments) a.id};
    for (final id in stored.difference(wanted)) {
      await transaction.delete('attachments', where: 'id = ?', whereArgs: [id]);
    }
    for (final attachment in item.attachments) {
      if (stored.contains(attachment.id)) continue;
      final contents = await transaction.query(
        'attachment_chunks',
        columns: ['seq'],
        where: 'attachment_id = ?',
        whereArgs: [attachment.id],
        limit: 1,
      );
      if (contents.isEmpty) throw StateError(attachmentMissingMessage);
      await transaction.insert('attachments', {
        'id': attachment.id,
        'interaction_id': item.id,
        'name': attachment.name,
        'size': attachment.size,
        'added_at': _utc(attachment.addedAt),
      });
      debugFailpoint?.call('attachment-written');
    }
  }

  /// Stores the contents of a new attachment, all or nothing.
  Future<void> putAttachmentContent(AttachmentId id, Uint8List bytes) =>
      _database.transaction((transaction) async {
        var seq = 0;
        var start = 0;
        // At least one piece, so an empty file has contents too.
        do {
          final end = (start + _chunkBytes).clamp(0, bytes.length);
          await transaction.insert('attachment_chunks', {
            'attachment_id': id,
            'seq': seq++,
            'data': Uint8List.sublistView(bytes, start, end),
          });
          start = end;
        } while (start < bytes.length);
      });

  /// The contents of an attachment, read one piece at a time; null if none.
  Future<Uint8List?> attachmentContent(AttachmentId id) =>
      _database.transaction((transaction) async {
        final pieces = BytesBuilder(copy: false);
        for (var seq = 0; ; seq++) {
          final rows = await transaction.query(
            'attachment_chunks',
            columns: ['data'],
            where: 'attachment_id = ? AND seq = ?',
            whereArgs: [id, seq],
          );
          if (rows.isEmpty) return seq == 0 ? null : pieces.takeBytes();
          pieces.add(rows.single['data']! as Uint8List);
        }
      });

  /// Drops contents no interaction lists any more. Returns how many files.
  Future<int> purgeAttachmentContents() =>
      _database.transaction((transaction) async {
        const orphaned = 'attachment_id NOT IN (SELECT id FROM attachments)';
        final files = await transaction.rawQuery(
          'SELECT COUNT(DISTINCT attachment_id) AS n FROM attachment_chunks '
          'WHERE $orphaned',
        );
        await transaction.delete('attachment_chunks', where: orphaned);
        return files.single['n']! as int;
      });

  /// Rewrites the file without its free pages, so dropped contents are really
  /// gone from it (backups).
  Future<void> compact() => _database.execute('VACUUM');

  /// Throws a [StateError] unless every attachment's contents are complete.
  Future<void> checkAttachments() async {
    final broken = await _database.rawQuery('''SELECT a.id FROM attachments a
      LEFT JOIN attachment_chunks c ON c.attachment_id = a.id
      GROUP BY a.id
      HAVING COUNT(c.seq) = 0 OR MAX(c.seq) + 1 != COUNT(c.seq)
        OR SUM(LENGTH(c.data)) != a.size
      LIMIT 1''');
    if (broken.isNotEmpty) {
      throw StateError('An attached file is missing or incomplete');
    }
  }

  Future<Interaction?> getInteraction(InteractionId id) async {
    final rows = await _database.query(
      'interactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : _interaction(rows.single);
  }

  Future<List<Interaction>> interactionsForParty(PartyId partyId) async =>
      _load(
        await _database.query(
          'interactions',
          where: 'party_id = ?',
          whereArgs: [partyId],
          orderBy: 'timestamp DESC',
        ),
      );

  Future<void> deleteInteraction(InteractionId id) =>
      _database.delete('interactions', where: 'id = ?', whereArgs: [id]);

  Future<int> countInteractions({PartyId? partyId}) async {
    final rows = await _database.rawQuery(
      'SELECT COUNT(*) AS n FROM interactions'
      '${partyId == null ? '' : ' WHERE party_id = ?'}',
      [?partyId],
    );
    return rows.single['n']! as int;
  }

  Future<List<Interaction>> allInteractions() async => _load(
    await _database.query('interactions', orderBy: 'timestamp ASC, id ASC'),
  );

  /// Newest-first page joined with the party name, ordered and limited in
  /// SQLite (#39). Pages continue strictly after [after].
  Future<List<InteractionEntry>> recentInteractions({
    int limit = 50,
    RecentCursor? after,
  }) async {
    final rows = await _database.rawQuery(
      '''SELECT i.*, p.name AS party_name, p.created_at AS party_created_at
      FROM interactions i
      JOIN parties p ON p.id = i.party_id
      ${after == null ? '' : 'WHERE i.timestamp < ? OR (i.timestamp = ? AND i.id < ?)'}
      ORDER BY i.timestamp DESC, i.id DESC
      LIMIT ?''',
      [
        if (after != null) ...[
          _utc(after.timestamp),
          _utc(after.timestamp),
          after.id,
        ],
        limit,
      ],
    );
    final items = await _load(rows);
    return [
      for (var index = 0; index < rows.length; index++)
        InteractionEntry(
          party: Party(
            id: items[index].partyId,
            name: rows[index]['party_name']! as String,
            createdAt: DateTime.parse(
              rows[index]['party_created_at']! as String,
            ).toUtc(),
          ),
          interaction: items[index],
        ),
    ];
  }

  Future<List<Interaction>> openFollowUps() async => _load(
    await _database.query(
      'interactions',
      where: 'follow_up_status = ?',
      whereArgs: [FollowUpStatus.open.name],
      orderBy: 'follow_up_due_at ASC',
    ),
  );

  /// Completed follow-ups, the most recently completed first (#101). With
  /// [since], only those completed at or after it; follow-ups completed
  /// before schema 5 have no time and are then left out. Without it, those
  /// come last, latest due date first.
  Future<List<Interaction>> completedFollowUps({
    DateTime? since,
    int limit = 20,
  }) async => _load(
    await _database.query(
      'interactions',
      where:
          'follow_up_status = ?'
          '${since == null ? '' : ' AND follow_up_completed_at >= ?'}',
      whereArgs: [
        FollowUpStatus.completed.name,
        if (since != null) _utc(since),
      ],
      orderBy:
          'follow_up_completed_at IS NULL, follow_up_completed_at DESC, '
          'follow_up_due_at DESC, id',
      limit: limit,
    ),
  );

  /// One conditional UPDATE, so the check and the change are atomic. It
  /// records [at] when completing and clears it when reopening (#101).
  Future<bool> setFollowUpStatus(
    InteractionId id, {
    required FollowUp expected,
    required FollowUpStatus status,
    required DateTime at,
  }) async =>
      await _database.update(
        'interactions',
        {
          'follow_up_status': status.name,
          'follow_up_completed_at': status == FollowUpStatus.completed
              ? _utc(at)
              : null,
        },
        where:
            'id = ? AND follow_up_due_at = ? AND follow_up_has_time = ? '
            'AND follow_up_status = ?',
        whereArgs: [
          id,
          _utc(expected.dueAt),
          expected.hasTime ? 1 : 0,
          expected.status.name,
        ],
      ) ==
      1;

  /// The full-text MATCH expression for [query]: each word as a quoted
  /// prefix term, all of them required. Terms are separated by spaces, which
  /// is an implicit AND in FTS5 and in both FTS4 query syntaxes. A bare `AND`
  /// is an operator only in FTS4's enhanced syntax
  /// (`SQLITE_ENABLE_FTS3_PARENTHESIS`). Android's SQLite lacks it (and FTS5),
  /// so there `AND` was a literal word and multi-word searches found nothing
  /// (#118). Empty when [query] has no words.
  @visibleForTesting
  static String matchExpression(String query, {required bool fts4}) =>
      RegExp(r'[\p{L}\p{N}]+', unicode: true)
          .allMatches(query)
          .map((m) => fts4 ? '"${m.group(0)}*"' : '"${m.group(0)}"*')
          .join(' ');

  /// Every match, best first (see [searchEntries]).
  Future<List<Interaction>> searchInteractions(String query) async => [
    for (final entry in await searchEntries(query, limit: null))
      entry.interaction,
  ];

  /// One page of matches joined with their party name, ordered by rank, then
  /// newest first, then by ID, and continuing strictly after [after] (#69).
  /// A null [limit] returns every match.
  Future<List<SearchEntry>> searchEntries(
    String query, {
    int? limit = 50,
    SearchCursor? after,
  }) async {
    final folded = query.trim().toLowerCase();
    if (folded.isEmpty) return [];
    final like = '%${_escapeLike(folded)}%';
    final address = foldContactAddress(query);
    final usesFts4 = await _usesFts4();
    final tokens = matchExpression(query, fts4: usesFts4);
    final rows = await _database.rawQuery(
      '''SELECT * FROM (
        SELECT i.*, p.name AS party_name, CASE
          WHEN EXISTS (SELECT 1 FROM interaction_references exact_ref
            WHERE exact_ref.interaction_id = i.id AND exact_ref.value_search = ?) THEN 0
          WHEN p.name_search = ? OR i.contact_name_search = ?
            OR i.contact_address_search = ? OR i.summary_search = ? THEN 1
          ELSE 2 END AS search_rank
        FROM interactions i JOIN parties p ON p.id = i.party_id
        WHERE i.id IN (SELECT id FROM interaction_search WHERE summary MATCH ?)
        OR i.summary_search LIKE ? ESCAPE '\\' OR p.name_search LIKE ? ESCAPE '\\'
        OR i.contact_name_search LIKE ? ESCAPE '\\'
        OR i.contact_address_search LIKE ? ESCAPE '\\'
        OR EXISTS (SELECT 1 FROM interaction_references r
          WHERE r.interaction_id = i.id AND r.value_search LIKE ? ESCAPE '\\'))
      ${after == null ? '' : 'WHERE search_rank > ? OR (search_rank = ? AND (timestamp < ? OR (timestamp = ? AND id > ?)))'}
      ORDER BY search_rank, timestamp DESC, id
      LIMIT ?''',
      [
        folded,
        folded,
        folded,
        address,
        folded,
        tokens.isEmpty ? '""' : tokens,
        like,
        like,
        like,
        '%${_escapeLike(address)}%',
        like,
        if (after != null) ...[
          after.rank,
          after.rank,
          _utc(after.timestamp),
          _utc(after.timestamp),
          after.id,
        ],
        limit ?? -1, // SQLite treats a negative limit as no limit.
      ],
    );
    final items = await _load(rows);
    return [
      for (var index = 0; index < rows.length; index++)
        SearchEntry(
          party: Party(
            id: items[index].partyId,
            name: rows[index]['party_name']! as String,
          ),
          interaction: items[index],
          rank: rows[index]['search_rank']! as int,
        ),
    ];
  }

  bool? _fts4;

  /// Whether searches use the FTS4 query dialect (tests).
  @visibleForTesting
  Future<bool> debugUsesFts4() => _usesFts4();

  /// Inspects the persisted virtual table once: reopening must keep its query
  /// dialect even if this device also supports another FTS module.
  Future<bool> _usesFts4() async =>
      _fts4 ??= RegExp(r'USING\s+fts4\b', caseSensitive: false).hasMatch(
        (await _database.rawQuery(
              "SELECT sql FROM sqlite_master WHERE name = 'interaction_search'",
            )).single['sql']!
            as String,
      );

  /// Builds interactions from rows, loading all their references and
  /// attachments in batched queries instead of queries per row.
  Future<List<Interaction>> _load(
    List<Map<String, Object?>> rows, [
    DatabaseExecutor? executor,
  ]) async {
    final ids = [for (final row in rows) row['id']! as String];
    final references = <String, List<String>>{};
    final attachments = <String, List<Attachment>>{};
    const chunk = 500;
    for (var start = 0; start < ids.length; start += chunk) {
      final slice = ids.sublist(start, (start + chunk).clamp(0, ids.length));
      for (final row in await (executor ?? _database).query(
        'interaction_references',
        columns: ['interaction_id', 'value'],
        where:
            'interaction_id IN (${List.filled(slice.length, '?').join(', ')})',
        whereArgs: slice,
        orderBy: 'interaction_id, value',
      )) {
        (references[row['interaction_id']! as String] ??= []).add(
          row['value']! as String,
        );
      }
      for (final row in await (executor ?? _database).query(
        'attachments',
        where:
            'interaction_id IN (${List.filled(slice.length, '?').join(', ')})',
        whereArgs: slice,
        orderBy: 'interaction_id, added_at, name, id',
      )) {
        (attachments[row['interaction_id']! as String] ??= []).add(
          Attachment(
            id: row['id']! as String,
            name: row['name']! as String,
            size: row['size']! as int,
            addedAt: DateTime.parse(row['added_at']! as String).toUtc(),
          ),
        );
      }
    }
    return [
      for (final row in rows)
        _fromRow(
          row,
          references[row['id']! as String] ?? const [],
          attachments[row['id']! as String] ?? const [],
        ),
    ];
  }

  Future<Party> _party(Map<String, Object?> row) async => Party(
    id: row['id']! as String,
    name: row['name']! as String,
    createdAt: DateTime.parse(row['created_at']! as String).toUtc(),
  );
  Future<Interaction> _interaction(Map<String, Object?> row) async =>
      (await _load([row])).single;

  Interaction _fromRow(
    Map<String, Object?> row,
    List<String> references,
    List<Attachment> attachments,
  ) {
    final id = row['id']! as String;
    final dueAt = row['follow_up_due_at'] as String?;
    final status = row['follow_up_status'] as String?;
    return Interaction(
      id: id,
      partyId: row['party_id']! as String,
      summary: row['summary']! as String,
      timestamp: DateTime.parse(row['timestamp']! as String).toUtc(),
      createdAt: DateTime.parse(row['created_at']! as String).toUtc(),
      method: CommunicationMethod.values.byName(row['method']! as String),
      contactName: row['contact_name'] as String?,
      contactAddress: row['contact_address'] as String?,
      referenceNumbers: List.unmodifiable(references),
      commitment: row['commitment'] as String?,
      attachments: List.unmodifiable(attachments),
      followUp: dueAt == null
          ? null
          : FollowUp(
              dueAt: DateTime.parse(dueAt).toUtc(),
              status: FollowUpStatus.values.byName(status!),
              hasTime: (row['follow_up_has_time'] as int? ?? 0) != 0,
              completedAt: switch (row['follow_up_completed_at']) {
                final String at => DateTime.parse(at).toUtc(),
                _ => null,
              },
            ),
    );
  }

  static String? _foldedAddress(String? value) =>
      value == null ? null : foldContactAddress(value);

  static String? _optionalUtc(DateTime? value) =>
      value == null ? null : _utc(value);

  static String _utc(DateTime value) {
    final utc = value.toUtc();
    final iso = utc.toIso8601String();
    // Dart omits the final three fractional digits when microseconds are zero.
    // Fixed-width values preserve chronological order in SQLite TEXT indexes.
    return utc.microsecond == 0
        ? '${iso.substring(0, iso.length - 1)}000Z'
        : iso;
  }

  @visibleForTesting
  Future<int> debugCount(String table) async =>
      (await _database.rawQuery('SELECT COUNT(*) AS n FROM $table'))
              .single['n']!
          as int;

  @visibleForTesting
  Future<bool> debugIndexExists(String name) async => (await _database.query(
    'sqlite_master',
    where: "type = 'index' AND name = ?",
    whereArgs: [name],
  )).isNotEmpty;

  @visibleForTesting
  bool get debugIsOpen => _database.isOpen;

  Future<void> close() => _database.close();
}

/// Thrown to roll back [AppDatabase.checkWritable]'s transaction.
class _RollBack implements Exception {
  const _RollBack();
}
