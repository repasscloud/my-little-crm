import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/database_opener_io.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'legacy_databases.dart';

Future<String> _tempPath() async {
  final directory = await Directory.systemTemp.createTemp('crm-backup-');
  addTearDown(() => directory.delete(recursive: true));
  return '${directory.path}/crm.sqlite';
}

/// Every file next to [path] other than the database itself.
List<String> _siblings(String path) => [
  for (final entry in File(path).parent.listSync()) entry.uri.pathSegments.last,
].where((name) => name != 'crm.sqlite').toList()..sort();

final _backupName = RegExp(r'^crm\.sqlite\.pre-v(\d)-\d{8}T\d{9}Z\.bak$');

/// Everything a database file holds: its version, schema and every row.
/// Backups are written with VACUUM INTO, so they match by content, not bytes.
Future<Map<String, Object?>> _contents(String path) async {
  final db = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
  );
  try {
    return {
      'version': await db.getVersion(),
      'schema': [
        for (final row in await db.rawQuery(
          "SELECT type, name, sql FROM sqlite_master WHERE name NOT LIKE 'interaction_search_%' ORDER BY name",
        ))
          row.toString(),
      ],
      for (final table in [
        'parties',
        'interactions',
        'interaction_references',
        'interaction_search',
      ])
        table: [
          for (final row in await db.rawQuery(
            'SELECT * FROM $table ORDER BY 1, 2',
          ))
            row.toString(),
        ],
    };
  } finally {
    await db.close();
  }
}

String _only(String path) =>
    '${File(path).parent.path}/${_siblings(path).single}';

void main() {
  sqfliteFfiInit();

  for (final version in [1, 2, 3]) {
    test('upgrading a v$version file keeps its data and a copy', () async {
      final path = await _tempPath();
      await writeLegacyDatabase(path, version: version);
      final original = await _contents(path);

      final db = await AppDatabase.open(path: path, useFfi: true);
      addTearDown(db.close);

      // One self-contained backup file sits beside the database, named for
      // the old version, holding exactly what the file held before.
      final backups = _siblings(path);
      expect(backups, hasLength(1));
      expect(_backupName.firstMatch(backups.single)?.group(1), '$version');
      expect(await _contents(_only(path)), original);

      // IDs, fields, references and follow-ups survive.
      expect(
        {for (final p in await LocalPartyRepository(db).list()) p.id: p.name},
        {'acme': 'Acme Insurance', 'energie': 'Énergie Locale'},
      );
      final earlier = (await db.getInteraction('earlier'))!;
      expect(earlier.partyId, 'acme');
      expect(earlier.contactName, 'ÓSCAR Díaz');
      expect(earlier.commitment, 'Send revised quote');
      expect(earlier.referenceNumbers, unorderedEquals(['CASE-42', 'RÉF-ÉTÉ']));
      expect(earlier.followUp!.dueAt, DateTime.utc(2026, 1, 8, 9));
      expect(earlier.followUp!.status, FollowUpStatus.open);
      expect(earlier.followUp!.hasTime, isFalse);
      expect(
        (await db.getInteraction('later'))!.followUp!.status,
        FollowUpStatus.completed,
      );
      expect((await db.openFollowUps()).map((i) => i.id), ['earlier']);
      expect((await db.interactionsForParty('acme')).map((i) => i.id), [
        'later',
        'earlier',
      ]);

      // Search: FTS summary words, folded contact, references, party names.
      for (final query in [
        'prem disp',
        'óscar',
        'case-42',
        'réf-été',
        'acme insurance',
      ]) {
        expect(
          (await db.searchInteractions(query)).map((i) => i.id),
          contains('earlier'),
          reason: query,
        );
      }
      expect(
        (await db.searchInteractions('ÉNERGIE')).single.id,
        'energie-call',
      );
    });
  }

  test('a current file is not copied, nor is a new one', () async {
    final path = await _tempPath();
    final db = await AppDatabase.open(path: path, useFfi: true);
    await db.close();
    final again = await AppDatabase.open(path: path, useFfi: true);
    await again.close();
    expect(_siblings(path), isEmpty);
  });

  test('keeps only the newest three copies', () async {
    final path = await _tempPath();
    final folder = File(path).parent.path;
    for (final stamp in ['20240101T000000000', '20240102T000000000']) {
      for (final name in ['crm.sqlite.pre-v1-${stamp}Z.bak']) {
        File('$folder/$name').writeAsStringSync('old');
      }
    }
    File('$folder/crm.sqlite.pre-v2-20250101T000000000Z.bak')
        .writeAsStringSync('newer');
    File('$folder/unrelated.bak').writeAsStringSync('keep me');
    await writeLegacyDatabase(path, version: 3);

    final db = await AppDatabase.open(path: path, useFfi: true);
    await db.close();

    final names = _siblings(path);
    expect(names, contains('unrelated.bak'));
    expect(names, contains('crm.sqlite.pre-v2-20250101T000000000Z.bak'));
    expect(names, contains('crm.sqlite.pre-v1-20240102T000000000Z.bak'));
    expect(
      names.where((n) => n.startsWith('crm.sqlite.pre-v1-20240101')),
      isEmpty,
      reason: 'the oldest copy is removed',
    );
    expect(names.where(_backupName.hasMatch), hasLength(3));
  });

  test('a failed copy stops the upgrade and changes nothing', () async {
    final path = await _tempPath();
    await writeLegacyDatabase(path, version: 1);
    final original = File(path).readAsBytesSync();

    await expectLater(
      AppDatabase.open(
        path: path,
        useFfi: true,
        writeBackup: (from, to) async {
          File(to).writeAsStringSync('partial');
          throw const FileSystemException('disk full');
        },
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(File(path).readAsBytesSync(), original);
    expect(_siblings(path), isEmpty, reason: 'the partial copy is removed');

    // A later attempt (Retry) upgrades the same, untouched file.
    final db = await AppDatabase.open(path: path, useFfi: true);
    addTearDown(db.close);
    expect((await db.getInteraction('earlier'))!.summary, contains('Premium'));
  });

  test('a failed migration leaves the original and the copy', () async {
    final path = await _tempPath();
    await writeLegacyDatabase(
      path,
      version: 1,
      earlierTimestamp: 'not-a-timestamp',
    );
    final original = File(path).readAsBytesSync();
    final contents = await _contents(path);

    await expectLater(
      AppDatabase.open(path: path, useFfi: true),
      throwsA(isA<FormatException>()),
    );
    expect(File(path).readAsBytesSync(), original);
    expect(await _contents(_only(path)), contents);
  });

  /// A v1 file in WAL mode with a committed row that is only in the -wal
  /// file, kept that way by an open connection (closed by the caller).
  Future<Database> walOnlyRow(String path) async {
    await writeLegacyDatabase(path, version: 1);
    final holder = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    await holder.rawQuery('PRAGMA journal_mode = WAL');
    await holder.rawQuery('PRAGMA wal_autocheckpoint = 0');
    await holder.insert('parties', {
      'id': 'wal',
      'name': 'Only in the WAL',
      'created_at': '2026-01-01T00:00:00.000Z',
    });
    expect(File('$path-wal').lengthSync(), greaterThan(0));
    return holder;
  }

  Future<List<Object?>> walRow(String file) async {
    final db = await databaseFactoryFfi.openDatabase(
      file,
      options: OpenDatabaseOptions(singleInstance: false, readOnly: true),
    );
    try {
      return await db.query('parties', where: 'id = ?', whereArgs: ['wal']);
    } finally {
      await db.close();
    }
  }

  for (final vacuumInto in [true, false]) {
    test('a WAL database gives a single-file backup '
        '(${vacuumInto ? 'VACUUM INTO' : 'checkpoint and copy'})', () async {
      final path = await _tempPath();
      final holder = await walOnlyRow(path);
      addTearDown(holder.close);

      final backup = await backupBeforeUpgrade(
        databaseFactoryFfi,
        path,
        targetVersion: AppDatabase.schemaVersion,
        now: DateTime.utc(2026, 12, 15, 1, 2, 3, 4),
        vacuumInto: vacuumInto,
      );
      // Neither path writes to the live file: the live WAL is left as it
      // was. The fallback folds a copy of it into the backup instead.
      expect(File('$path-wal').lengthSync() > 0, isTrue);
      await holder.close();
      expect(backup, '$path.pre-v1-20261215T010203004Z.bak');
      for (final suffix in ['-wal', '-shm', '-journal']) {
        expect(File('$backup$suffix').existsSync(), isFalse, reason: suffix);
      }
      expect(_siblings(path).where((n) => n.contains('.bak')), [
        'crm.sqlite.pre-v1-20261215T010203004Z.bak',
      ]);
      // Copy the backup alone elsewhere: it still has the WAL-only row.
      final alone = '${File(path).parent.path}/alone.sqlite';
      File(backup!).copySync(alone);
      expect(await walRow(alone), hasLength(1));
    });
  }

  test('the documented restore steps bring the old records back', () async {
    final path = await _tempPath();
    final folder = File(path).parent.path;
    final holder = await walOnlyRow(path);
    // The app opens and upgrades the file, making the backup (the WAL-only
    // row is included), then a record is changed after the upgrade.
    final db = await AppDatabase.open(path: path, useFfi: true);
    await holder.close();
    await db.saveInteraction(
      (await db.getInteraction('earlier'))!.copyWith(summary: 'Changed later'),
    );
    final backup = _siblings(path).singleWhere(_backupName.hasMatch);

    // docs/PLATFORM-SETTINGS.md, step by step:
    // 1. Quit the app.
    await db.close();
    // 2. Move crm.sqlite and any crm.sqlite-wal / crm.sqlite-shm aside.
    final aside = Directory('$folder/aside')..createSync();
    for (final suffix in ['', '-wal', '-shm']) {
      final file = File('$path$suffix');
      if (file.existsSync()) file.renameSync('${aside.path}/crm.sqlite$suffix');
    }
    // 3. Copy the .bak file to crm.sqlite.
    File('$folder/$backup').copySync(path);

    // Reopening upgrades the restored file again; the old records are back.
    final restored = await AppDatabase.open(path: path, useFfi: true);
    addTearDown(restored.close);
    expect(
      (await restored.getInteraction('earlier'))!.summary,
      'Premium disputed on renewal',
    );
    expect(
      (await LocalPartyRepository(restored).list()).map((p) => p.id),
      containsAll(['acme', 'energie', 'wal']),
    );
    expect((await restored.searchInteractions('case-42')).single.id, 'earlier');
  });
}
