import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/app_version.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/ledger_backup_io.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/backup_format.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'legacy_databases.dart';

final _clock = FixedClock(DateTime.utc(2026, 12, 1, 9, 30));

Future<Directory> _tempDir() async {
  final directory = await Directory.systemTemp.createTemp('crm-restore-');
  addTearDown(() => directory.delete(recursive: true));
  return directory;
}

/// A file ledger as the app holds it: one [AppDatabase] behind a service.
Future<({AppDatabase db, CrmService service, LocalLedgerBackup backup})>
_ledger(String path) async {
  final db = await AppDatabase.open(path: path, useFfi: true);
  addTearDown(db.close);
  final backup = LocalLedgerBackup(db, clock: _clock);
  final service = CrmService(
    parties: LocalPartyRepository(db, clock: _clock),
    interactions: LocalInteractionRepository(db, clock: _clock),
    clock: _clock,
    backup: backup,
  );
  return (db: db, service: service, backup: backup);
}

Future<void> _add(CrmService service, String party, String summary) =>
    service.createInteraction(
      CreateInteractionCommand(
        partyName: party,
        summary: summary,
        referenceNumbers: const ['REF-1'],
        followUpDueAt: DateTime.utc(2026, 12, 8),
      ),
    );

Future<String> _json(CrmService service) async =>
    (await service.snapshot()).toJson();

/// A `.crmbackup` built by hand, for files the app would never write.
Uint8List _zip(Map<String, List<int>> entries) {
  final archive = Archive();
  entries.forEach((name, bytes) => archive.add(ArchiveFile.bytes(name, bytes)));
  return ZipEncoder().encodeBytes(archive);
}

({Map<String, Object?> manifest, Uint8List database}) _unzip(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  return (
    manifest: jsonDecode(
      utf8.decode(archive.findFile('manifest.json')!.readBytes()!),
    ) as Map<String, Object?>,
    database: archive.findFile('crm.sqlite')!.readBytes()!,
  );
}

Uint8List _rewrite(
  List<int> backup,
  void Function(Map<String, Object?> manifest) change,
) {
  final parts = _unzip(backup);
  change(parts.manifest);
  return _zip({
    'manifest.json': utf8.encode(jsonEncode(parts.manifest)),
    'crm.sqlite': parts.database,
  });
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory dir;
  late Uint8List backup;
  late String sourceJson;
  late ({AppDatabase db, CrmService service, LocalLedgerBackup backup}) target;
  late String targetJson;

  setUp(() async {
    dir = await _tempDir();
    final source = await _ledger('${dir.path}/source/crm.sqlite');
    await _add(source.service, 'Acme Insurance', 'Premium disputed');
    await _add(source.service, 'Énergie Locale', 'Meter read booked');
    await _add(source.service, 'Acme Insurance', 'Quote accepted');
    backup = await source.service.createBackup();
    sourceJson = await _json(source.service);

    target = await _ledger('${dir.path}/target/crm.sqlite');
    await _add(target.service, 'Harbour Council', 'Rates notice queried');
    targetJson = await _json(target.service);
  });

  /// The target ledger is still exactly what it was, and still writable.
  Future<void> expectTargetUnchanged() async {
    expect(await _json(target.service), targetJson);
    expect(
      Directory('${dir.path}/target').listSync().map((e) => e.path),
      isNot(contains(endsWith('.bak'))),
    );
    await _add(target.service, 'Harbour Council', 'Still writable');
  }

  test('the backup is a ZIP with a manifest and a checksummed snapshot', () {
    final parts = _unzip(backup);
    expect(parts.manifest, {
      'format': 'my-little-crm-backup',
      'formatVersion': 1,
      'encrypted': false,
      'schemaVersion': AppDatabase.schemaVersion,
      'appVersion': appVersion,
      'createdAt': '2026-12-01T09:30:00.000Z',
      'counts': {'parties': 2, 'interactions': 3},
      'database': {'file': 'crm.sqlite', 'sha256': sha256Hex(parts.database)},
    });
    expect(ascii.decode(parts.database.sublist(0, 15)), 'SQLite format 3');
  });

  test('round trip: restoring into another ledger gives an equal snapshot, '
      'and the replaced ledger is kept as one file', () async {
    final before = target.service.revision.value;
    await target.service.restoreBackup(backup);

    expect(await _json(target.service), sourceJson);
    expect(target.service.revision.value, greaterThan(before));
    // The live connection works after the swap.
    await _add(target.service, 'Acme Insurance', 'Written after restore');
    expect(await target.service.interactions.count(), 4);

    final kept = Directory('${dir.path}/target')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.bak'))
        .toList();
    expect(kept, hasLength(1));
    expect(
      kept.single.uri.pathSegments.last,
      matches(RegExp(r'^crm\.sqlite\.pre-restore-\d{8}T\d{9}Z\.bak$')),
    );
    final previous = await _ledger(kept.single.path);
    expect(await _json(previous.service), targetJson);
    expect(
      File('${dir.path}/target/crm.sqlite.restore-candidate').existsSync(),
      isFalse,
    );
  });

  test(
    'only the newest $keptRestoreBackups pre-restore copies are kept',
    () async {
      for (var i = 0; i < keptRestoreBackups + 2; i++) {
        await target.service.restoreBackup(backup);
      }
      final kept = Directory('${dir.path}/target')
          .listSync()
          .where((e) => e.path.contains('.pre-restore-'));
      expect(kept, hasLength(keptRestoreBackups));
    },
  );

  final refused = <String, Uint8List Function(Uint8List)>{
    'corrupted bytes': (b) {
      final copy = Uint8List.fromList(b);
      for (var i = copy.length ~/ 3; i < copy.length ~/ 3 + 64; i++) {
        copy[i] ^= 0xff;
      }
      return copy;
    },
    'a truncated file': (b) => b.sublist(0, b.length ~/ 2),
    'an empty file': (b) => Uint8List(0),
    'a JSON export instead of a backup': (b) =>
        utf8.encode('{"format":"my-little-crm-ledger","version":1}'),
    'a wrong checksum': (b) => _rewrite(b, (m) {
      (m['database']! as Map<String, Object?>)['sha256'] = sha256Hex([1]);
    }),
    'a missing manifest': (b) => _zip({'crm.sqlite': _unzip(b).database}),
    'a missing database': (b) =>
        _zip({'manifest.json': utf8.encode(jsonEncode(_unzip(b).manifest))}),
    'an extra entry': (b) {
      final parts = _unzip(b);
      return _zip({
        'manifest.json': utf8.encode(jsonEncode(parts.manifest)),
        'crm.sqlite': parts.database,
        'notes.txt': utf8.encode('hello'),
      });
    },
    'a manifest that is not JSON': (b) => _zip({
      'manifest.json': utf8.encode('not json'),
      'crm.sqlite': _unzip(b).database,
    }),
    'another format': (b) => _rewrite(b, (m) => m['format'] = 'other-app'),
    'a newer format version': (b) => _rewrite(b, (m) => m['formatVersion'] = 2),
    'a newer schema': (b) =>
        _rewrite(b, (m) => m['schemaVersion'] = AppDatabase.schemaVersion + 1),
    'a schema that does not match the file': (b) =>
        _rewrite(b, (m) => m['schemaVersion'] = 2),
    'counts that do not match the file': (b) => _rewrite(b, (m) {
      (m['counts']! as Map<String, Object?>)['interactions'] = 99;
    }),
    'missing manifest fields': (b) => _rewrite(b, (m) => m.remove('counts')),
  };
  for (final MapEntry(key: name, value: damage) in refused.entries) {
    test('refuses $name and leaves the live ledger untouched', () async {
      await expectLater(
        target.service.restoreBackup(damage(backup)),
        throwsA(isA<BackupFormatException>()),
      );
      await expectTargetUnchanged();
    });
  }

  test('the newer format and schema are refused with a clear reason', () {
    for (final change in <void Function(Map<String, Object?>)>[
      (m) => m['formatVersion'] = 2,
      (m) => m['schemaVersion'] = AppDatabase.schemaVersion + 1,
    ]) {
      expect(
        () => target.service.inspectBackup(_rewrite(backup, change)),
        throwsA(
          isA<BackupFormatException>().having(
            (e) => e.message,
            'message',
            'This backup was made by a newer version of My Little CRM.',
          ),
        ),
      );
    }
  });

  Future<Uint8List> wrapDatabase(String path, {int? schema}) async {
    final bytes = await File(path).readAsBytes();
    final db = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    Future<int> count(String table) async =>
        (await db.rawQuery('SELECT COUNT(*) AS n FROM $table')).single['n']!
            as int;
    final parties = await count('parties');
    final interactions = await count('interactions');
    final version = await db.getVersion();
    await db.close();
    return encodeBackup(
      bytes,
      BackupManifest(
        schemaVersion: schema ?? version,
        appVersion: '1.0.0+1',
        createdAt: DateTime.utc(2026, 1, 2),
        parties: parties,
        interactions: interactions,
        sha256: sha256Hex(bytes),
      ),
    );
  }

  for (final version in [1, 2, 3, 4]) {
    test('an older schema-$version backup is upgraded in a temporary place, '
        'then restored', () async {
      final legacy = '${dir.path}/legacy-v$version.sqlite';
      await writeLegacyDatabase(legacy, version: version);
      final file = await wrapDatabase(legacy);
      final legacyBytes = await File(legacy).readAsBytes();

      await target.service.restoreBackup(file);

      final restored = await target.service.snapshot();
      expect(restored.parties.map((p) => p.name), [
        'Acme Insurance',
        'Énergie Locale',
      ]);
      expect(restored.interactions, isNotEmpty);
      final live = await databaseFactoryFfi.openDatabase(
        '${dir.path}/target/crm.sqlite',
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      expect(await live.getVersion(), AppDatabase.schemaVersion);
      await live.close();
      // The upgrade wrote no pre-upgrade copy, and the input is untouched.
      expect(
        Directory('${dir.path}/target').listSync().map((e) => e.path),
        isNot(contains(contains('.pre-v'))),
      );
      expect(await File(legacy).readAsBytes(), legacyBytes);
      // Search works on the upgraded data.
      expect(await target.service.interactions.search('premium'), isNotEmpty);
    });
  }

  test('a SQLite file that is not a ledger is refused', () async {
    final other = '${dir.path}/other.sqlite';
    final db = await databaseFactoryFfi.openDatabase(other);
    await db.execute('CREATE TABLE notes (text TEXT)');
    await db.setVersion(AppDatabase.schemaVersion);
    await db.close();
    final bytes = await File(other).readAsBytes();
    final file = encodeBackup(
      bytes,
      BackupManifest(
        schemaVersion: AppDatabase.schemaVersion,
        appVersion: appVersion,
        createdAt: DateTime.utc(2026, 1, 2),
        parties: 0,
        interactions: 0,
        sha256: sha256Hex(bytes),
      ),
    );
    await expectLater(
      target.service.restoreBackup(file),
      throwsA(isA<BackupFormatException>()),
    );
    await expectTargetUnchanged();
  });

  test('a ledger that fails validation is refused before anything is '
      'replaced', () async {
    final bad = '${dir.path}/bad/crm.sqlite';
    final ledger = await _ledger(bad);
    await _add(ledger.service, 'Acme Insurance', 'Premium disputed');
    await ledger.db.close();
    final raw = await databaseFactoryFfi.openDatabase(
      bad,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    // An empty summary, which the app never writes.
    await raw.rawUpdate("UPDATE interactions SET summary = ''");
    await raw.close();
    await expectLater(
      target.service.restoreBackup(await wrapDatabase(bad)),
      throwsA(anyOf(isA<FormatException>(), isA<BackupFormatException>())),
    );
    await expectTargetUnchanged();
  });

  // Structurally valid SQLite files that pass integrity, foreign-key and
  // ledger checks but could not be written to (Codex review of #115).
  final broken = <String, List<String>>{
    'a missing search table': ['DROP TABLE interaction_search'],
    'a missing trigger': ['DROP TRIGGER interaction_search_update'],
    'a missing column': [
      'ALTER TABLE interactions DROP COLUMN follow_up_has_time',
    ],
    'a missing index': ['DROP INDEX interactions_follow_up'],
    'a trigger that writes to a missing table': [
      'DROP TRIGGER interaction_search_insert',
      'CREATE TRIGGER interaction_search_insert AFTER INSERT ON interactions '
          'BEGIN INSERT INTO gone(id) VALUES(new.id); END',
    ],
  };
  for (final MapEntry(key: name, value: sql) in broken.entries) {
    test(
      'refuses a ledger with $name and leaves the live ledger untouched',
      () async {
        final path = '${dir.path}/broken/crm.sqlite';
        final ledger = await _ledger(path);
        await _add(ledger.service, 'Acme Insurance', 'Premium disputed');
        await ledger.db.close();
        final raw = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(singleInstance: false),
        );
        for (final statement in sql) {
          await raw.execute(statement);
        }
        await raw.close();
        final file = await wrapDatabase(path);
        final before = await File(path).readAsBytes();

        await expectLater(
          target.service.restoreBackup(file),
          throwsA(
            isA<BackupFormatException>().having(
              (e) => e.message,
              'message',
              'This backup file is incomplete or damaged.',
            ),
          ),
        );
        await expectTargetUnchanged();
        expect(await File(path).readAsBytes(), before);
      },
    );
  }

  test('the write check leaves no trace in a restored ledger', () async {
    await target.service.restoreBackup(backup);
    expect(await _json(target.service), sourceJson);
    expect(await target.service.searchInteractions('zqxchanged'), isEmpty);
  });

  group('on SQLite without VACUUM INTO (before 3.27, #116)', () {
    /// A ledger in WAL mode, as Android uses, whose newest writes are still
    /// only in `crm.sqlite-wal`.
    Future<({AppDatabase db, CrmService service, LocalLedgerBackup backup})>
    walLedger(String path) async {
      await Directory(File(path).parent.path).create(recursive: true);
      final raw = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await raw.rawQuery('PRAGMA journal_mode = WAL');
      await raw.close();
      final ledger = await _ledger(path);
      ledger.db.debugNoVacuumInto = true;
      return ledger;
    }

    Future<List<Map<String, Object?>>> rowsIn(
      List<int> file,
      String sql,
    ) async {
      final path =
          '${dir.path}/inspect-${DateTime.now().microsecondsSinceEpoch}';
      await File(path).writeAsBytes(_unzip(file).database);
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

    test(
      'a backup includes what is still only in the WAL and restores',
      () async {
        final path = '${dir.path}/wal/crm.sqlite';
        final ledger = await walLedger(path);
        await _add(ledger.service, 'Acme Insurance', 'Premium disputed');
        await _add(ledger.service, 'Énergie Locale', 'Meter read booked');
        expect(File('$path-wal').lengthSync(), greaterThan(0));
        final walBefore = await File('$path-wal').readAsBytes();

        final file = await ledger.service.createBackup();

        // The live file and its log were only read.
        expect(await File('$path-wal').readAsBytes(), walBefore);
        expect(await rowsIn(file, 'PRAGMA journal_mode'), [
          {'journal_mode': 'delete'},
        ], reason: 'one self-contained file');
        await target.service.restoreBackup(file);
        expect(await _json(target.service), await _json(ledger.service));
        expect(
          Directory('${dir.path}/wal').listSync().map((e) => e.path),
          isNot(contains(contains('.bak'))),
        );
      },
    );

    test('the pre-restore copy is one complete file', () async {
      final path = '${dir.path}/wal/crm.sqlite';
      final ledger = await walLedger(path);
      await _add(ledger.service, 'Harbour Council', 'Rates notice queried');
      final before = await _json(ledger.service);
      expect(File('$path-wal').lengthSync(), greaterThan(0));

      await ledger.service.restoreBackup(backup);

      expect(await _json(ledger.service), sourceJson);
      final kept = Directory('${dir.path}/wal')
          .listSync()
          .map((e) => e.path)
          .where((p) => p.contains('.pre-restore-'))
          .toList();
      expect(kept, hasLength(1), reason: 'no -wal or -shm beside it');
      final copy = '${dir.path}/kept-alone.sqlite';
      File(kept.single).copySync(copy);
      final previous = await _ledger(copy);
      expect(await _json(previous.service), before);
    });

    test(
      'a write racing the copy is either wholly in it or wholly out',
      () async {
        final ledger = await walLedger('${dir.path}/wal/crm.sqlite');
        await _add(ledger.service, 'Acme Insurance', 'Before');
        for (var round = 0; round < 5; round++) {
          final backingUp = ledger.service.createBackup();
          await Future.wait([
            for (var i = 0; i < 3; i++)
              _add(ledger.service, 'Acme Insurance', 'Race $round.$i'),
          ]);
          final file = await backingUp;
          final interactions =
              (await rowsIn(
                    file,
                    'SELECT COUNT(*) AS n FROM interactions',
                  )).single['n']!
                  as int;
          final references =
              (await rowsIn(
                    file,
                    'SELECT COUNT(*) AS n FROM interaction_references',
                  )).single['n']!
                  as int;
          final indexed =
              (await rowsIn(
                    file,
                    'SELECT COUNT(*) AS n FROM interaction_search',
                  )).single['n']!
                  as int;
          final total = await ledger.service.interactions.count();
          expect(interactions, inInclusiveRange(1 + round * 3, total));
          // Every interaction came with its reference and its search row.
          expect(references, interactions);
          expect(indexed, interactions);
          expect(_unzip(file).manifest['counts'], {
            'parties': 1,
            'interactions': interactions,
          });
        }
      },
    );
  });

  group('a search index this SQLite cannot load', () {
    /// Makes the search table at [path] declare a module this SQLite lacks,
    /// as an FTS5 table looks on a device whose SQLite has only FTS4.
    Future<void> useMissingModule(String path) async {
      final raw = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await raw.execute('PRAGMA writable_schema = ON');
      await raw.rawUpdate(
        "UPDATE sqlite_master SET sql = 'CREATE VIRTUAL TABLE interaction_search USING nosuchmodule(id, summary)' WHERE name = 'interaction_search'",
      );
      await raw.execute('PRAGMA writable_schema = OFF');
      await raw.close();
    }

    test('is rebuilt in the candidate, and the restore succeeds with search '
        'working', () async {
      final path = '${dir.path}/fts/crm.sqlite';
      final ledger = await _ledger(path);
      await _add(ledger.service, 'Acme Insurance', 'Premium disputed');
      await _add(ledger.service, 'Énergie Locale', 'Meter read booked');
      final expected = await _json(ledger.service);
      await ledger.db.close();
      await useMissingModule(path);
      final file = await wrapDatabase(path);
      final source = await File(path).readAsBytes();

      await target.service.restoreBackup(file);

      expect(await _json(target.service), expected);
      expect(await target.service.searchInteractions('premium'), hasLength(1));
      expect(await target.service.searchInteractions('meter'), hasLength(1));
      await _add(target.service, 'Acme Insurance', 'Renewal confirmed');
      expect(await target.service.searchInteractions('renewal'), hasLength(1));
      expect(
        await File(path).readAsBytes(),
        source,
        reason: 'source untouched',
      );
    });

    test('is rebuilt before an older schema is upgraded', () async {
      final legacy = '${dir.path}/legacy-fts.sqlite';
      await writeLegacyDatabase(legacy, version: 2);
      await useMissingModule(legacy);
      await target.service.restoreBackup(await wrapDatabase(legacy));
      expect(await target.service.searchInteractions('premium'), isNotEmpty);
    });

    test('a loadable index is left as it is', () async {
      final path = '${dir.path}/ok.sqlite';
      final ledger = await _ledger(path);
      await _add(ledger.service, 'Acme Insurance', 'Premium disputed');
      await ledger.db.close();
      final before = await File(path).readAsBytes();
      expect(
        await AppDatabase.rebuildUnloadableSearch(path, useFfi: true),
        isFalse,
      );
      expect(await File(path).readAsBytes(), before);
    });
  });

  test('a failure mid-swap rolls back to the original ledger', () async {
    target.backup.debugFailpoint = (point) {
      if (point == 'swapped') throw StateError('injected');
    };
    final before = target.service.revision.value;
    await expectLater(
      target.service.restoreBackup(backup),
      throwsA(isA<StateError>()),
    );
    expect(target.service.revision.value, before);
    target.backup.debugFailpoint = null;
    // The original data is back, through the same live connection.
    expect(await _json(target.service), targetJson);
    await _add(target.service, 'Harbour Council', 'Written after rollback');
    // The copy of the original is still kept.
    expect(
      Directory('${dir.path}/target')
          .listSync()
          .where((e) => e.path.contains('.pre-restore-')),
      hasLength(1),
    );
  });

  test('restoring while the app holds the database refreshes every '
      'repository on the same connection', () async {
    // The repositories were built before the restore and are not rebuilt.
    final parties = target.service.parties;
    expect((await parties.list()).map((p) => p.name), ['Harbour Council']);
    await target.service.restoreBackup(backup);
    expect((await parties.list()).map((p) => p.name), [
      'Acme Insurance',
      'Énergie Locale',
    ]);
    expect(target.db.filePath, '${dir.path}/target/crm.sqlite');
  });

  test('an in-memory ledger has no backup', () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    expect(localLedgerBackup(db), isNull);
    final service = CrmService.inMemory();
    expect(service.backup, isNull);
    expect(service.createBackup, throwsUnsupportedError);
  });

  test('appVersion matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      RegExp(r'^version: (\S+)$', multiLine: true).firstMatch(pubspec)![1],
      appVersion,
    );
  });
}
