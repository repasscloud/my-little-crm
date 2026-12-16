// Fixture databases at each schema the app has shipped, rebuilt from git
// history of lib/data/local/app_database.dart:
//
// - v1 (d3b370e): base tables, FTS5 search triggers, two indexes; timestamps
//   written by `toUtc().toIso8601String()` (variable width).
// - v2 (f3d7f1f, 74ab978): v1 plus Dart-lowercased `*_search` columns and
//   their indexes.
// - v3 (d38ea74): the v2 schema with every timestamp rewritten to the fixed
//   width `…ss.SSSSSSZ` form.
// - v4 (216300f) adds follow_up_has_time and two indexes; the fixture gives
//   'earlier' a due time.
// - v5 (#101) adds follow_up_completed_at.
// - v6 adds the attachments and attachment_chunks tables.
// - v7 (current) adds contact_address and contact_address_search.
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const v1Schema = [
  'CREATE TABLE parties (id TEXT PRIMARY KEY, name TEXT NOT NULL COLLATE NOCASE UNIQUE, created_at TEXT NOT NULL)',
  '''CREATE TABLE interactions (
      id TEXT PRIMARY KEY, party_id TEXT NOT NULL REFERENCES parties(id) ON DELETE CASCADE,
      summary TEXT NOT NULL, timestamp TEXT NOT NULL, created_at TEXT NOT NULL,
      method TEXT NOT NULL, contact_name TEXT, commitment TEXT,
      follow_up_due_at TEXT, follow_up_status TEXT)''',
  'CREATE VIRTUAL TABLE interaction_search USING fts5(id UNINDEXED, summary)',
  'CREATE TRIGGER interaction_search_insert AFTER INSERT ON interactions BEGIN INSERT INTO interaction_search(id, summary) VALUES(new.id, new.summary); END',
  'CREATE TRIGGER interaction_search_delete AFTER DELETE ON interactions BEGIN DELETE FROM interaction_search WHERE id = old.id; END',
  'CREATE TRIGGER interaction_search_update AFTER UPDATE ON interactions BEGIN DELETE FROM interaction_search WHERE id = old.id; INSERT INTO interaction_search(id, summary) VALUES(new.id, new.summary); END',
  'CREATE TABLE interaction_references (interaction_id TEXT NOT NULL REFERENCES interactions(id) ON DELETE CASCADE, value TEXT NOT NULL, PRIMARY KEY (interaction_id, value))',
  'CREATE INDEX interactions_party_timestamp ON interactions(party_id, timestamp DESC)',
  'CREATE INDEX interaction_references_value ON interaction_references(value)',
];

/// What schema 2 added on top of schema 1 (search columns and indexes).
const v2Additions = [
  'ALTER TABLE parties ADD COLUMN name_search TEXT',
  'ALTER TABLE interactions ADD COLUMN summary_search TEXT',
  'ALTER TABLE interactions ADD COLUMN contact_name_search TEXT',
  'ALTER TABLE interaction_references ADD COLUMN value_search TEXT',
  'CREATE INDEX parties_name_search ON parties(name_search)',
  'CREATE INDEX interactions_contact_search ON interactions(contact_name_search)',
  'CREATE INDEX references_value_search ON interaction_references(value_search)',
];

/// What schema 4 added on top of schema 3 (follow-up time and two indexes).
const v4Additions = [
  'ALTER TABLE interactions ADD COLUMN follow_up_has_time INTEGER NOT NULL DEFAULT 0',
  'CREATE INDEX interactions_timestamp_id ON interactions(timestamp DESC, id DESC)',
  'CREATE INDEX interactions_follow_up ON interactions(follow_up_status, follow_up_due_at)',
];

/// Writes a fictional ledger at schema [version] (1 to 4) to [path].
Future<void> writeLegacyDatabase(
  String path, {
  required int version,
  String? earlierTimestamp,
}) async {
  assert(version >= 1 && version <= 4);
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(singleInstance: false),
  );
  await db.execute('PRAGMA foreign_keys = ON');
  for (final statement in [
    ...v1Schema,
    if (version >= 2) ...v2Additions,
    if (version >= 4) ...v4Additions,
  ]) {
    await db.execute(statement);
  }
  // v1 and v2 stored variable-width text; v3 normalized it to fixed width.
  String time(String variable, String fixed) => version >= 3 ? fixed : variable;
  Map<String, Object?> search(Map<String, Object?> row, List<String> columns) =>
      {
        ...row,
        if (version >= 2)
          for (final c in columns)
            '${c}_search': (row[c] as String?)?.toLowerCase(),
      };

  for (final party in [
    {
      'id': 'acme',
      'name': 'Acme Insurance',
      'created_at': time(
        '2025-12-31T23:00:00.000Z',
        '2025-12-31T23:00:00.000000Z',
      ),
    },
    {
      'id': 'energie',
      'name': 'Énergie Locale',
      'created_at': time(
        '2025-12-31T23:30:00.000Z',
        '2025-12-31T23:30:00.000000Z',
      ),
    },
  ]) {
    await db.insert('parties', search(party, ['name']));
  }
  for (final item in [
    {
      'id': 'earlier',
      'party_id': 'acme',
      'summary': 'Premium disputed on renewal',
      'timestamp':
          earlierTimestamp ??
          time('2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000000Z'),
      'created_at': time(
        '2026-01-01T00:00:00.000Z',
        '2026-01-01T00:00:00.000000Z',
      ),
      'method': 'phone',
      'contact_name': 'ÓSCAR Díaz',
      'commitment': 'Send revised quote',
      'follow_up_due_at': time(
        '2026-01-08T09:00:00.000Z',
        '2026-01-08T09:00:00.000000Z',
      ),
      'follow_up_status': 'open',
    },
    {
      'id': 'later',
      'party_id': 'acme',
      'summary': 'Quote accepted',
      'timestamp': '2026-01-01T00:00:00.000001Z',
      'created_at': '2026-01-01T00:00:00.000001Z',
      'method': 'email',
      'follow_up_due_at': time(
        '2026-01-02T00:00:00.000Z',
        '2026-01-02T00:00:00.000000Z',
      ),
      'follow_up_status': 'completed',
    },
    {
      'id': 'energie-call',
      'party_id': 'energie',
      'summary': 'Meter reading query',
      'timestamp': time(
        '2026-02-01T12:00:00.000Z',
        '2026-02-01T12:00:00.000000Z',
      ),
      'created_at': time(
        '2026-02-01T12:00:00.000Z',
        '2026-02-01T12:00:00.000000Z',
      ),
      'method': 'sms',
    },
  ]) {
    await db.insert('interactions', search(item, ['summary', 'contact_name']));
  }
  for (final reference in ['CASE-42', 'RÉF-ÉTÉ']) {
    await db.insert(
      'interaction_references',
      search({'interaction_id': 'earlier', 'value': reference}, ['value']),
    );
  }
  if (version >= 4) {
    await db.rawUpdate(
      "UPDATE interactions SET follow_up_has_time = 1 WHERE id = 'earlier'",
    );
  }
  await db.setVersion(version);
  await db.close();
}
