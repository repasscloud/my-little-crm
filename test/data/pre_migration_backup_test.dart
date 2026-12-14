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

void main() {
  sqfliteFfiInit();

  for (final version in [1, 2, 3]) {
    test('upgrading a v$version file keeps its data and a copy', () async {
      final path = await _tempPath();
      await writeLegacyDatabase(path, version: version);
      final original = File(path).readAsBytesSync();

      final db = await AppDatabase.open(path: path, useFfi: true);
      addTearDown(db.close);

      // The copy sits beside the file, is named for the old version and is
      // byte-for-byte the file before the upgrade.
      final backups = _siblings(path);
      expect(backups, hasLength(1));
      expect(_backupName.firstMatch(backups.single)?.group(1), '$version');
      expect(
        File('${File(path).parent.path}/${backups.single}').readAsBytesSync(),
        original,
      );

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
    File('$folder/crm.sqlite.pre-v1-20240101T000000000Z.bak-wal')
        .writeAsStringSync('old wal');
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
      reason: 'the oldest copy and its -wal file are removed',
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
        copyFile: (from, to) async {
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

    await expectLater(
      AppDatabase.open(path: path, useFfi: true),
      throwsA(isA<FormatException>()),
    );
    expect(File(path).readAsBytesSync(), original);
    final backups = _siblings(path);
    expect(backups, hasLength(1));
    expect(
      File('${File(path).parent.path}/${backups.single}').readAsBytesSync(),
      original,
    );
  });

  test('copies -wal and -shm files when the database uses WAL', () async {
    final path = await _tempPath();
    await writeLegacyDatabase(path, version: 1);
    // Keep a WAL-mode connection open so the -wal and -shm files exist.
    final holder = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(holder.close);
    await holder.rawQuery('PRAGMA journal_mode = WAL');
    await holder.insert('parties', {
      'id': 'wal',
      'name': 'Only in the WAL',
      'created_at': '2026-01-01T00:00:00.000Z',
    });
    expect(File('$path-wal').existsSync(), isTrue);

    final backup = await backupBeforeUpgrade(
      databaseFactoryFfi,
      path,
      targetVersion: AppDatabase.schemaVersion,
      now: DateTime.utc(2026, 12, 15, 1, 2, 3, 4),
    );
    expect(backup, '$path.pre-v1-20261215T010203004Z.bak');
    for (final suffix in ['', '-wal', '-shm']) {
      expect(File('$backup$suffix').existsSync(), isTrue, reason: suffix);
    }
    await holder.close();

    // The copy with its WAL holds the row that was only in the WAL.
    final copy = await databaseFactoryFfi.openDatabase(
      backup!,
      options: OpenDatabaseOptions(singleInstance: false, readOnly: true),
    );
    addTearDown(copy.close);
    expect(
      await copy.query('parties', where: 'id = ?', whereArgs: ['wal']),
      hasLength(1),
    );
  });
}
