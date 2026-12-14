// End-to-end journeys on real temp-file databases (#7): create, edit,
// search, complete a follow-up, export and import through the real widget
// tree; reopen persistence; and Unicode/emoji round trips.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/export/ledger_transfer.dart';

final _clock = FixedClock(DateTime.utc(2026, 11, 11, 10));

CrmService _serviceFor(AppDatabase db) => CrmService(
  parties: LocalPartyRepository(db),
  interactions: LocalInteractionRepository(db),
  clock: _clock,
);

/// A fresh database file in its own temp directory, removed after the test.
Future<String> _tempPath(String name) async {
  final directory = await Directory.systemTemp.createTemp('crm-$name-');
  addTearDown(() => directory.delete(recursive: true));
  return '${directory.path}/$name.sqlite';
}

Future<void> _pumpUntil(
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

bool _shows(String text) => find.text(text).evaluate().isNotEmpty;

/// Exports [service] as "Export everything" bytes (the file picker only
/// receives these bytes) and imports them into a fresh database at [path].
Future<CrmService> _exportAndImport(CrmService service, String path) async {
  final exported = await LedgerTransfer(service).build();
  final db = await AppDatabase.open(path: path);
  addTearDown(db.close);
  final copy = _serviceFor(db);
  await copy.importLedger(LedgerSnapshot.fromJson(utf8.decode(exported.bytes)));
  return copy;
}

/// A varied ledger: every method, references, contacts, commitments, and
/// open, timed, completed and absent follow-ups.
Future<void> _seed(CrmService service, {String suffix = ''}) async {
  final created = <Interaction>[];
  for (final (index, method) in CommunicationMethod.values.indexed) {
    created.add(
      await service.createInteraction(
        CreateInteractionCommand(
          partyName: index.isEven ? 'Acme$suffix' : 'Globex$suffix',
          summary: 'Record $index$suffix by ${method.name}',
          method: method,
          timestamp: DateTime.utc(2026, 1 + index, 3, 9, index),
          contactName: index.isEven ? 'Contact $index$suffix' : null,
          referenceNumbers: [for (var r = 0; r < index % 3; r++) 'R-$index-$r'],
          commitment: index % 2 == 0 ? 'Promise $index$suffix' : null,
          followUpDueAt: switch (index % 3) {
            0 => null,
            1 => DateTime.utc(2026, 12, index),
            _ => DateTime.utc(2026, 12, index, 15, 30),
          },
          followUpHasTime: index % 3 == 2,
        ),
      ),
    );
  }
  final withFollowUp = created.firstWhere((i) => i.followUp != null);
  await service.completeFollowUp(withFollowUp.id);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('create, edit, search, complete, export and import a record '
      'through the app', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await AppDatabase.open(path: await _tempPath('journey'));
    addTearDown(db.close);
    final service = _serviceFor(db);
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.pumpAndSettle();

    // Create a party and an interaction with a follow-up due today.
    await tester.tap(find.text('Add interaction'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('party-name')),
      'Northwind Traders',
    );
    await tester.enterText(
      find.byKey(const Key('summary')),
      'Discussed renewal NW-5521',
    );
    await tester.ensureVisible(find.text('Add follow-up date'));
    await tester.tap(find.text('Add follow-up date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save interaction'));
    await tester.tap(find.text('Save interaction'));
    await _pumpUntil(
      tester,
      () => _shows('Discussed renewal NW-5521') && !_shows('Save interaction'),
      'the editor to close after creating the interaction',
    );
    final party = (await service.parties.list()).single;
    expect(party.name, 'Northwind Traders');
    expect((await service.outstandingFollowUps()).single.partyId, party.id);

    // Search finds it; open it from the results and edit it.
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'nw-55');
    await _pumpUntil(
      tester,
      () => _shows('Discussed renewal NW-5521'),
      'search to find the new record',
    );
    // The row opens once its party has loaded.
    for (
      var attempt = 0;
      attempt < 50 && !_shows('Save interaction');
      attempt++
    ) {
      await tester.tap(find.text('Discussed renewal NW-5521'));
      await tester.pumpAndSettle();
    }
    await tester.enterText(
      find.byKey(const Key('summary')),
      'Agreed renewal NW-5521 at the new rate',
    );
    await tester.ensureVisible(find.text('Save interaction'));
    await tester.tap(find.text('Save interaction'));
    await _pumpUntil(
      tester,
      () =>
          _shows('Agreed renewal NW-5521 at the new rate') &&
          !_shows('Save interaction'),
      'the edited record in the search results',
    );
    expect(find.text('Discussed renewal NW-5521'), findsNothing);
    await tester.enterText(find.byType(TextField), 'new rate');
    await _pumpUntil(
      tester,
      () => _shows('Agreed renewal NW-5521 at the new rate'),
      'search to find the edited words',
    );

    // The follow-up shows in Follow-ups and completes.
    await tester.tap(find.text('Follow-ups'));
    await tester.pumpAndSettle();
    expect(find.text('Agreed renewal NW-5521 at the new rate'), findsOneWidget);
    await tester.tap(find.byTooltip('Complete follow-up'));
    await tester.pumpAndSettle();
    expect(find.text('Agreed renewal NW-5521 at the new rate'), findsNothing);
    expect(await service.outstandingFollowUps(), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());

    // Export everything, import into a fresh database: the same ledger.
    final copy = await _exportAndImport(
      service,
      await _tempPath('journey-copy'),
    );
    expect(
      (await copy.snapshot()).toJson(),
      (await service.snapshot()).toJson(),
    );
    final imported = (await copy.searchInteractions('NW-5521')).single;
    expect(imported.summary, 'Agreed renewal NW-5521 at the new rate');
    expect(imported.followUp!.status, FollowUpStatus.completed);
  });

  testWidgets('closing and reopening a database file keeps every field', (
    tester,
  ) async {
    final path = await _tempPath('reopen');
    var db = await AppDatabase.open(path: path);
    await _seed(_serviceFor(db));
    final before = await _serviceFor(db).snapshot();
    await db.close();

    db = await AppDatabase.open(path: path);
    addTearDown(db.close);
    final service = _serviceFor(db);
    final after = await service.snapshot();
    expect(after.toJson(), before.toJson());
    expect(after.interactions, hasLength(CommunicationMethod.values.length));
    expect(after.interactions.map((i) => i.followUp?.status).toSet(), {
      null,
      FollowUpStatus.open,
      FollowUpStatus.completed,
    });
    // Indexes and search still work on the reopened file.
    expect(await service.searchInteractions('Record 0'), isNotEmpty);
    expect(await service.recentInteractions(limit: 3), hasLength(3));
  });

  testWidgets('Unicode and emoji survive storage, reopening, search, the UI '
      'and export/import', (tester) async {
    const party = 'Café Zürich 🍰 株式会社';
    const summary = 'Grüße — rendez-vous ✅ 予約 👩🏽‍💻 naïve façade';
    const contact = 'Zoë Ångström 🙂';
    const commitment = 'Send the brochure 📄 «demain»';
    const reference = 'RÉF-№42-🎫';
    final path = await _tempPath('unicode');
    var db = await AppDatabase.open(path: path);
    final created = await _serviceFor(db).createInteraction(
      CreateInteractionCommand(
        partyName: party,
        summary: summary,
        contactName: contact,
        commitment: commitment,
        referenceNumbers: const [reference],
        followUpDueAt: DateTime.utc(2026, 11, 20),
      ),
    );
    await db.close();

    db = await AppDatabase.open(path: path);
    addTearDown(db.close);
    final service = _serviceFor(db);
    final stored = (await service.getInteraction(created.id))!;
    expect(stored.summary, summary);
    expect(stored.contactName, contact);
    expect(stored.commitment, commitment);
    expect(stored.referenceNumbers, [reference]);
    expect((await service.parties.get(stored.partyId))!.name, party);
    for (final query in ['grüße', 'CAFÉ', 'zürich', 'naïve', '予約']) {
      expect(
        (await service.searchInteractions(query)).map((i) => i.id),
        contains(created.id),
        reason: query,
      );
    }
    // Case-insensitive party matching keeps one party for accents.
    final again = await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'CAFÉ ZÜRICH 🍰 株式会社',
        summary: 'Second visit',
      ),
    );
    expect(again.partyId, stored.partyId);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.pumpAndSettle();
    expect(find.text(summary), findsOneWidget);
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text(party), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    final copy = await _exportAndImport(
      service,
      await _tempPath('unicode-copy'),
    );
    expect(
      (await copy.snapshot()).toJson(),
      (await service.snapshot()).toJson(),
    );
    expect((await copy.getInteraction(created.id))!.summary, summary);
  });
}
