import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/ledger_backup_io.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/backup_format.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'legacy_databases.dart';

final _clock = FixedClock(DateTime.utc(2026, 12, 15, 12));

Uint8List _bytes(int length, [int seed = 1]) =>
    Uint8List.fromList([for (var i = 0; i < length; i++) (i * 7 + seed) % 256]);

CrmService _service(AppDatabase db) => CrmService(
  parties: LocalPartyRepository(db, clock: _clock),
  interactions: LocalInteractionRepository(db, clock: _clock),
  clock: _clock,
  backup: localLedgerBackup(db, clock: _clock),
);

Future<String> _path() async {
  final dir = await Directory.systemTemp.createTemp('crm-attach-');
  addTearDown(() => dir.delete(recursive: true));
  return '${dir.path}/crm.sqlite';
}

Future<(AppDatabase, CrmService)> _fileLedger() async {
  final db = await AppDatabase.open(path: await _path(), useFfi: true);
  addTearDown(db.close);
  return (db, _service(db));
}

Future<Interaction> _create(
  CrmService service, {
  String party = 'Acme',
  List<NewAttachment> files = const [],
}) => service.createInteraction(
  CreateInteractionCommand(
    partyName: party,
    summary: 'Sent the invoice',
    newAttachments: files,
  ),
);

void main() {
  final stores = <String, Future<CrmService> Function()>{
    'memory': () async => CrmService.inMemory(clock: _clock),
    'SQLite': () async {
      final db = await AppDatabase.inMemory();
      addTearDown(db.close);
      return _service(db);
    },
  };
  for (final MapEntry(key: name, value: open) in stores.entries) {
    group('$name:', () {
      test('files round-trip, including empty and multi-piece ones', () async {
        final service = await open();
        final files = [
          NewAttachment(name: 'empty.txt', bytes: Uint8List(0)),
          NewAttachment(name: 'exact.bin', bytes: _bytes(512 * 1024)),
          NewAttachment(name: 'big photo.jpg', bytes: _bytes(1300000, 3)),
        ];
        final saved = await _create(service, files: files);
        final read = (await service.getInteraction(saved.id))!;
        expect(read.attachments.map((a) => a.name), files.map((f) => f.name));
        for (final (i, a) in read.attachments.indexed) {
          expect(a.size, files[i].bytes.length);
          expect(await service.attachmentContent(a.id), files[i].bytes);
        }
      });

      test('an edit keeps, removes and adds files', () async {
        final service = await open();
        final saved = await _create(
          service,
          files: [
            NewAttachment(name: 'a.txt', bytes: _bytes(3)),
            NewAttachment(name: 'b.txt', bytes: _bytes(4)),
          ],
        );
        // Not mentioning attachments keeps them, also when moving party.
        await service.updateInteraction(
          UpdateInteractionCommand(
            interaction: saved,
            summary: 'Edited',
            targetPartyName: 'Other',
          ),
        );
        var read = (await service.getInteraction(saved.id))!;
        expect(read.attachments, hasLength(2));

        await service.updateInteraction(
          UpdateInteractionCommand(
            interaction: read,
            summary: 'Edited',
            keepAttachments: {read.attachments.last.id},
            newAttachments: [NewAttachment(name: 'c.txt', bytes: _bytes(5))],
          ),
        );
        read = (await service.getInteraction(saved.id))!;
        expect(read.attachments.map((a) => a.name).toSet(), {'b.txt', 'c.txt'});
        expect(await service.interactions.purgeAttachmentContents(), 1);
        for (final a in read.attachments) {
          expect(await service.attachmentContent(a.id), hasLength(a.size));
        }
      });

      test('undoing a delete brings the files back', () async {
        final service = await open();
        final saved = await _create(
          service,
          files: [NewAttachment(name: 'a.txt', bytes: _bytes(9))],
        );
        final deleted = await service.deleteInteraction(saved.id);
        await service.restoreInteraction(deleted!);
        final archive = await service.deleteParty(saved.partyId);
        await service.undoDeleteParty(archive!);
        final read = (await service.getInteraction(saved.id))!;
        expect(
          await service.attachmentContent(read.attachments.single.id),
          _bytes(9),
        );

        await service.completeFollowUp(saved.id).catchError((_) {});
        await service.deleteInteraction(saved.id);
        expect(await service.interactions.purgeAttachmentContents(), 1);
        // Gone for good: the record is refused rather than restored broken.
        await expectLater(
          service.restoreInteraction(deleted),
          throwsA(isA<StateError>()),
        );
        expect(await service.getInteraction(saved.id), isNull);
      });

      test(
        'a file over the limit is refused before anything is saved',
        () async {
          final service = await open();
          await expectLater(
            _create(
              service,
              files: [
                NewAttachment(
                  name: 'huge.mov',
                  bytes: Uint8List(Attachment.maxBytes + 1),
                ),
              ],
            ),
            throwsA(isA<AttachmentTooLarge>()),
          );
          expect(await service.interactions.count(), 0);
        },
      );
    });
  }

  test('saving an existing record again keeps its files', () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    final service = _service(db);
    final saved = await _create(
      service,
      files: [NewAttachment(name: 'a.txt', bytes: _bytes(9))],
    );
    await service.interactions.save(saved);
    expect((await service.getInteraction(saved.id))!.attachments, hasLength(1));
  });

  test(
    'a backup carries files to another ledger, without deleted ones',
    () async {
      final (_, source) = await _fileLedger();
      final saved = await _create(
        source,
        files: [NewAttachment(name: 'kept.pdf', bytes: _bytes(700000))],
      );
      final secret = Uint8List.fromList('TOP-SECRET-DELETED-FILE'.codeUnits);
      final gone = await _create(
        source,
        files: [NewAttachment(name: 'gone.txt', bytes: secret)],
      );
      await source.deleteInteraction(gone.id);
      final backup = await source.createBackup();

      final decoded = decodeBackup(
        backup,
        currentSchema: AppDatabase.schemaVersion,
      );
      expect(
        String.fromCharCodes(decoded.database),
        isNot(contains('TOP-SECRET-DELETED-FILE')),
      );
      // The live ledger can still undo the delete.
      expect(
        await source.attachmentContent(gone.attachments.single.id),
        secret,
      );

      final (_, target) = await _fileLedger();
      await target.restoreBackup(backup);
      final read = (await target.getInteraction(saved.id))!;
      expect(read.attachments.single.name, 'kept.pdf');
      expect(
        await target.attachmentContent(read.attachments.single.id),
        _bytes(700000),
      );
    },
  );

  test(
    'a backup with an incomplete file is refused and changes nothing',
    () async {
      final (_, source) = await _fileLedger();
      await _create(
        source,
        files: [NewAttachment(name: 'a.bin', bytes: _bytes(600000))],
      );
      final decoded = decodeBackup(
        await source.createBackup(),
        currentSchema: AppDatabase.schemaVersion,
      );
      final path = await _path();
      File(path).writeAsBytesSync(decoded.database);
      final raw = await databaseFactoryFfi.openDatabase(path);
      await raw.execute('DELETE FROM attachment_chunks WHERE seq = 1');
      await raw.close();
      final bytes = File(path).readAsBytesSync();
      final broken = encodeBackup(
        bytes,
        BackupManifest(
          schemaVersion: decoded.manifest.schemaVersion,
          appVersion: decoded.manifest.appVersion,
          createdAt: decoded.manifest.createdAt,
          parties: decoded.manifest.parties,
          interactions: decoded.manifest.interactions,
          sha256: sha256Hex(bytes),
        ),
      );

      final (_, target) = await _fileLedger();
      final mine = await _create(target, party: 'Mine');
      await expectLater(
        target.restoreBackup(broken),
        throwsA(isA<BackupFormatException>()),
      );
      expect(await target.getInteraction(mine.id), isNotNull);
    },
  );

  test('a failed schema-6 step leaves the old file usable', () async {
    final path = await _path();
    await writeLegacyDatabase(path, version: 4);
    AppDatabase.debugMigrationFailpoint = (point) {
      if (point == 'v6-attachments-added') throw StateError('injected');
    };
    addTearDown(() => AppDatabase.debugMigrationFailpoint = null);
    await expectLater(
      AppDatabase.open(path: path, useFfi: true),
      throwsA(isA<StateError>()),
    );
    AppDatabase.debugMigrationFailpoint = null;
    final db = await AppDatabase.open(path: path, useFfi: true);
    addTearDown(db.close);
    final service = _service(db);
    final (_, items) = await db.snapshot();
    expect(items, isNotEmpty);
    expect(items.every((i) => i.attachments.isEmpty), isTrue);
    await _create(
      service,
      files: [NewAttachment(name: 'a.txt', bytes: _bytes(2))],
    );
    await db.checkAttachments();
    await db.checkSchema();
  });

  test('a JSON export names files, and its import goes without them', () async {
    final service = CrmService.inMemory(clock: _clock);
    await _create(
      service,
      files: [NewAttachment(name: 'a.txt', bytes: _bytes(2))],
    );
    final json = (await service.snapshot()).toJson();
    expect(json, contains('"a.txt"'));
    final other = CrmService.inMemory(clock: _clock);
    await other.importLedger(LedgerSnapshot.fromJson(json));
    expect((await other.interactions.all()).single.attachments, isEmpty);
  });
}
