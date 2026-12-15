import 'dart:io';

import 'package:sqflite/sqflite.dart' as sqlite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show OpenDatabaseOptions, databaseFactoryFfi, sqfliteFfiInit;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/ledger_backup.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';

Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() condition,
  String description,
) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (condition()) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
  throw TestFailure('Timed out waiting for $description.');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reopened FTS4 index matches reordered partial words', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('crm-fts4-');
    addTearDown(() => directory.delete(recursive: true));
    final path = '${directory.path}/fts4.sqlite';
    final initial = await AppDatabase.open(path: path);
    await initial.close();
    final native = await sqlite.databaseFactory.openDatabase(path);
    await native.execute('DROP TABLE interaction_search');
    await native.execute(
      'CREATE VIRTUAL TABLE interaction_search USING fts4(id, summary)',
    );
    await native.close();
    final db = await AppDatabase.open(path: path);
    addTearDown(db.close);
    final service = CrmService(
      parties: LocalPartyRepository(db),
      interactions: LocalInteractionRepository(db),
      clock: FixedClock(DateTime.utc(2026, 11, 11)),
    );
    final record = await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'Insurance',
        summary: 'Premium payment remains disputed',
      ),
    );
    expect(
      (await service.searchInteractions('disput prem')).single.id,
      record.id,
    );
    final accented = await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'Énergie',
        summary: 'Billing call',
      ),
    );
    expect(
      (await service.searchInteractions('éNERGIE')).single.id,
      accented.id,
    );

    // Keyset pages through FTS4 matches that tie on rank and time (#69).
    final tie = DateTime.utc(2026, 11, 12);
    await db.saveInteractions([
      for (final id in ['tie-3', 'tie-1', 'tie-4', 'tie-0', 'tie-2'])
        Interaction(
          id: id,
          partyId: record.partyId,
          summary: 'Quarterly review $id',
          timestamp: tie,
          createdAt: tie,
        ),
    ]);
    final paged = <String>[];
    SearchCursor? after;
    do {
      final page = await service.searchPage(
        'quart rev',
        limit: 2,
        after: after,
      );
      paged.addAll(page.map((e) => e.interaction.id));
      after = page.length < 2 ? null : SearchCursor.after(page.last);
    } while (after != null);
    expect(paged, ['tie-0', 'tie-1', 'tie-2', 'tie-3', 'tie-4']);
  }, skip: Platform.isWindows || Platform.isLinux);

  testWidgets(
    'offline records survive reopening and completed follow-ups remain in history',
    (tester) async {
      final directory = await Directory.systemTemp.createTemp(
        'crm-acceptance-',
      );
      final path = '${directory.path}/journey.sqlite';
      var database = await AppDatabase.open(path: path);
      CrmService serviceFor(AppDatabase db) => CrmService(
        parties: LocalPartyRepository(db),
        interactions: LocalInteractionRepository(db),
        clock: FixedClock(DateTime.utc(2026, 11, 11, 10)),
      );
      var service = serviceFor(database);
      final first = await service.createInteraction(
        CreateInteractionCommand(
          partyName: 'BrightSure Insurance',
          summary: 'Premium disputed: BS-841902.',
          followUpDueAt: DateTime.utc(2026, 11, 14),
        ),
      );
      await service.createInteraction(
        const CreateInteractionCommand(
          partyName: 'BrightSure Insurance',
          summary: 'Revised quote promised',
        ),
      );
      expect(await service.searchInteractions('8419'), hasLength(1));
      await tester.pumpWidget(MyLittleCrmApp(service: service));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add interaction'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('party-name')),
        'BrightSure Insurance',
      );
      await tester.enterText(
        find.byKey(const Key('summary')),
        'Received the revised quote',
      );
      await tester.ensureVisible(find.text('Save interaction'));
      await tester.tap(find.text('Save interaction'));
      await pumpUntil(
        tester,
        () =>
            find.text('Received the revised quote').evaluate().isNotEmpty &&
            find.text('New interaction').evaluate().isEmpty,
        'the editor to close after saving the interaction',
      );
      await tester.tap(find.text('Follow-ups'));
      await tester.pumpAndSettle();
      expect(find.text('Premium disputed: BS-841902.'), findsOneWidget);
      await tester.tap(find.byTooltip('Complete follow-up'));
      // The list keeps showing its previous rows while it reloads, with no
      // animation for pumpAndSettle to wait on, so wait for the reload itself
      // (it took longer than one frame on the Android emulator, #118).
      await pumpUntil(
        tester,
        () => find.text('Premium disputed: BS-841902.').evaluate().isEmpty,
        'the completed follow-up to leave the list',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await database.close();
      database = await AppDatabase.open(path: path);
      service = serviceFor(database);
      expect(await service.outstandingFollowUps(), isEmpty);
      final history = await service.partyHistory(first.partyId);
      expect(history, hasLength(3));
      expect(
        history.singleWhere((item) => item.id == first.id).followUp!.status,
        FollowUpStatus.completed,
      );
      await tester.pumpWidget(MyLittleCrmApp(service: service));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Parties'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BrightSure Insurance'));
      await tester.pumpAndSettle();
      expect(find.text('Premium disputed: BS-841902.'), findsOneWidget);
      expect(find.text('Revised quote promised'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await database.close();
      await directory.delete(recursive: true);
    },
  );

  testWidgets('native SQLite writes a self-contained pre-upgrade backup', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('crm-backup-');
    addTearDown(() => directory.delete(recursive: true));
    final path = '${directory.path}/crm.sqlite';
    // An older-schema file written by the platform's SQLite (#80): the
    // plugin on Android, iOS and macOS, FFI on Windows and Linux, as the app
    // itself opens it (database_opener_io.dart).
    final ffi = Platform.isWindows || Platform.isLinux;
    if (ffi) sqfliteFfiInit();
    final factory = ffi ? databaseFactoryFfi : sqlite.databaseFactory;
    final old = await factory.openDatabase(path);
    await old.execute(
      'CREATE TABLE parties (id TEXT PRIMARY KEY, name TEXT NOT NULL COLLATE NOCASE UNIQUE, created_at TEXT NOT NULL)',
    );
    await old.execute('''CREATE TABLE interactions (
      id TEXT PRIMARY KEY, party_id TEXT NOT NULL REFERENCES parties(id) ON DELETE CASCADE,
      summary TEXT NOT NULL, timestamp TEXT NOT NULL, created_at TEXT NOT NULL,
      method TEXT NOT NULL, contact_name TEXT, commitment TEXT,
      follow_up_due_at TEXT, follow_up_status TEXT)''');
    // FTS5 where the platform has it, else FTS4 (Android), like the app.
    try {
      await old.execute(
        'CREATE VIRTUAL TABLE interaction_search USING fts5(id UNINDEXED, summary)',
      );
    } on sqlite.DatabaseException {
      await old.execute(
        'CREATE VIRTUAL TABLE interaction_search USING fts4(id, summary)',
      );
    }
    await old.execute(
      'CREATE TABLE interaction_references (interaction_id TEXT NOT NULL REFERENCES interactions(id) ON DELETE CASCADE, value TEXT NOT NULL, PRIMARY KEY (interaction_id, value))',
    );
    await old.insert('parties', {
      'id': 'acme',
      'name': 'Acme',
      'created_at': '2026-01-01T00:00:00.000Z',
    });
    await old.setVersion(1);
    await old.close();

    final db = await AppDatabase.open(path: path);
    await db.close();
    final backups = directory
        .listSync()
        .map((e) => e.uri.pathSegments.last)
        .where((n) => n.contains('.bak'))
        .toList();
    expect(backups, hasLength(1));
    expect(backups.single, matches(RegExp(r'^crm\.sqlite\.pre-v1-.*Z\.bak$')));
    final copy = await factory.openDatabase(
      '${directory.path}/${backups.single}',
      options: sqlite.OpenDatabaseOptions(readOnly: true),
    );
    expect(await copy.getVersion(), 1);
    expect((await copy.query('parties')).single['name'], 'Acme');
    await copy.close();
  });

  testWidgets('native SQLite records when a follow-up was completed', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('crm-v5-');
    addTearDown(() => directory.delete(recursive: true));
    final path = '${directory.path}/crm.sqlite';
    final at = DateTime.utc(2026, 12, 15, 9, 30);
    var db = await AppDatabase.open(path: path);
    var service = CrmService(
      parties: LocalPartyRepository(db, clock: FixedClock(at)),
      interactions: LocalInteractionRepository(db, clock: FixedClock(at)),
      clock: FixedClock(at),
    );
    final item = await service.createInteraction(
      CreateInteractionCommand(
        partyName: 'Acme',
        summary: 'Call back',
        followUpDueAt: DateTime.utc(2026, 12, 20),
      ),
    );
    await service.completeFollowUp(item.id);
    await db.close();

    db = await AppDatabase.open(path: path);
    addTearDown(db.close);
    expect((await db.getInteraction(item.id))!.followUpCompletedAt, at);
    expect((await db.completedFollowUps(since: at)).map((i) => i.id), [
      item.id,
    ]);
  });

  testWidgets('native SQLite backs up and restores into another ledger', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('crm-restore-');
    addTearDown(() => directory.delete(recursive: true));
    final clock = FixedClock(DateTime.utc(2026, 12, 1, 9));
    Future<(AppDatabase, CrmService)> open(String name) async {
      final db = await AppDatabase.open(path: '${directory.path}/$name');
      return (
        db,
        CrmService(
          parties: LocalPartyRepository(db, clock: clock),
          interactions: LocalInteractionRepository(db, clock: clock),
          clock: clock,
          backup: localLedgerBackup(db, clock: clock),
        ),
      );
    }

    final (sourceDb, source) = await open('source/crm.sqlite');
    // The fallback for SQLite before 3.27, as Android 7–10 would take it.
    sourceDb.debugNoVacuumInto = true;
    await source.createInteraction(
      const CreateInteractionCommand(
        partyName: 'Acme Insurance',
        summary: 'Premium disputed',
        referenceNumbers: ['POL-1'],
      ),
    );
    final file = await source.createBackup();
    final expected = (await source.snapshot()).toJson();
    await sourceDb.close();

    // A search table this SQLite can't load is rebuilt on restore.
    final odd = '${directory.path}/odd.sqlite';
    final (oddDb, oddService) = await open('odd.sqlite');
    await oddService.createInteraction(
      const CreateInteractionCommand(partyName: 'Odd', summary: 'Rebuilt'),
    );
    await oddDb.close();
    // Native SQLite refuses writable_schema edits, so the unloadable module
    // is made with FFI SQLite, which allows them; the rebuild then runs on
    // native SQLite.
    sqfliteFfiInit();
    final raw = await databaseFactoryFfi.openDatabase(
      odd,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    await raw.execute('PRAGMA writable_schema = ON');
    await raw.rawUpdate(
      "UPDATE sqlite_master SET sql = 'CREATE VIRTUAL TABLE interaction_search USING nosuchmodule(id, summary)' WHERE name = 'interaction_search'",
    );
    await raw.execute('PRAGMA writable_schema = OFF');
    await raw.close();
    expect(
      await AppDatabase.rebuildUnloadableSearch(odd, useFfi: false),
      isTrue,
    );
    final (rebuiltDb, rebuilt) = await open('odd.sqlite');
    expect(await rebuilt.searchInteractions('rebuilt'), hasLength(1));
    await rebuiltDb.close();

    final (targetDb, target) = await open('target/crm.sqlite');
    await target.createInteraction(
      const CreateInteractionCommand(partyName: 'Other', summary: 'Replaced'),
    );
    targetDb.debugNoVacuumInto = true;
    await target.restoreBackup(file);
    expect((await target.snapshot()).toJson(), expected);
    expect(await target.searchInteractions('prem disp'), hasLength(1));
    expect(
      Directory('${directory.path}/target')
          .listSync()
          .where((e) => e.path.contains('.pre-restore-')),
      hasLength(1),
    );
    await targetDb.close();
  });

  testWidgets('v1.1.0 record management keeps native search consistent', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('crm-v110-');
    addTearDown(() => directory.delete(recursive: true));
    final db = await AppDatabase.open(path: '${directory.path}/v110.sqlite');
    addTearDown(db.close);
    final service = CrmService(
      parties: LocalPartyRepository(db),
      interactions: LocalInteractionRepository(db),
      clock: FixedClock(DateTime.utc(2026, 11, 15)),
    );
    final typo = await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'BrightSure',
        summary: 'Premium disputed',
        referenceNumbers: ['BS-1'],
      ),
    );
    final real = await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'Brightsure Ins.',
        summary: 'Quote received',
      ),
    );
    final moved = await service.updateInteraction(
      UpdateInteractionCommand(
        interaction: real,
        summary: real.summary,
        targetPartyName: 'Elsewhere',
      ),
    );
    expect(moved.id, real.id);
    final stored = await service.getInteraction(real.id);
    expect(
      (await service.parties.get(stored!.partyId))?.name,
      'Elsewhere',
      reason: 'the move was saved',
    );
    final found = await service.searchInteractions('Elsewhere');
    expect(
      found.map((i) => i.id),
      [real.id],
      reason:
          'searching the new party name; "quote" finds '
          '${(await service.searchInteractions('quote')).length}',
    );

    await service.mergeParties(source: typo.partyId, target: moved.partyId);
    expect(
      (await service.searchInteractions('prem disp')).single.partyId,
      moved.partyId,
    );
    await service.renameParty(moved.partyId, 'Énergie');
    expect(await service.searchInteractions('éNERGIE'), hasLength(2));

    final snapshot = await service.snapshot();
    final deleted = await service.deleteInteraction(typo.id);
    expect(await service.searchInteractions('prem disp'), isEmpty);
    expect(await service.searchInteractions('BS-1'), isEmpty);
    await service.restoreInteraction(deleted!);
    expect(await service.searchInteractions('prem disp'), hasLength(1));

    await service.deleteParty(moved.partyId);
    expect(await service.searchInteractions('prem disp'), isEmpty);
    expect(await service.searchInteractions('Quote'), isEmpty);
    expect(
      await service.parties.list(),
      hasLength(1),
    ); // empty "Brightsure Ins."
    await service.deleteParty((await service.parties.list()).single.id);

    await service.importLedger(LedgerSnapshot.fromJson(snapshot.toJson()));
    expect(await service.searchInteractions('prem disp'), hasLength(1));
    expect(await service.interactions.count(), 2);
  });
}
