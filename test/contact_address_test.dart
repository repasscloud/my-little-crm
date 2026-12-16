import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/l10n.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'data/legacy_databases.dart';

void main() {
  final phone = find.byKey(const ValueKey('phone-number'));
  final email = find.byKey(const ValueKey('email-address'));

  Future<void> choose(WidgetTester tester, String from, String to) async {
    await tester.tap(find.text(from).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the field follows the method and is saved', (tester) async {
    final service = CrmService.inMemory();
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add interaction').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('party-name')), 'Acme');
    await tester.enterText(find.byKey(const Key('summary')), 'Quote');

    expect(phone, findsOneWidget);
    expect(email, findsNothing);
    await tester.enterText(phone, '021 555 123');
    await choose(tester, 'Phone', 'Email');
    expect(phone, findsNothing);
    expect(tester.widget<TextFormField>(email).controller!.text, isEmpty);
    await tester.enterText(email, 'sam@example.com');
    await choose(tester, 'Email', 'Letter');
    expect(phone, findsNothing);
    expect(email, findsNothing);
    // Going back keeps what was typed for each.
    await choose(tester, 'Letter', 'SMS');
    expect(tester.widget<TextFormField>(phone).controller!.text, '021 555 123');
    await tester.tap(find.text('Save interaction'));
    await tester.pumpAndSettle();

    final party = (await service.parties.list()).single;
    final saved = (await service.interactions.forParty(party.id)).single;
    expect(saved.method, CommunicationMethod.sms);
    expect(saved.contactAddress, '021 555 123');
  });

  test('is trimmed, optional, and dropped for other methods', () async {
    final service = CrmService.inMemory();
    Future<String?> saved(CommunicationMethod method, String value) async =>
        (await service.createInteraction(
          CreateInteractionCommand(
            partyName: 'Acme',
            summary: 'Quote',
            method: method,
            contactAddress: value,
          ),
        )).contactAddress;
    expect(await saved(CommunicationMethod.email, ' a@b.nz '), 'a@b.nz');
    expect(await saved(CommunicationMethod.phone, '  '), isNull);
    expect(await saved(CommunicationMethod.letter, '021'), isNull);
  });

  test('folding keeps only the digits of a phone number', () {
    expect(foldContactAddress('+64 (21) 555-123'), '+6421555123');
    expect(foldContactAddress('Sam@Example.com'), 'sam@example.com');
    expect(foldContactAddress('a1-2@b.nz'), 'a1-2@b.nz');
    // Never empty, which would match every record.
    expect(foldContactAddress('-'), '-');
  });

  Future<void> searches(CrmService service) async {
    for (final (method, value) in [
      (CommunicationMethod.phone, '(021) 555-123'),
      (CommunicationMethod.email, 'Sam@Example.com'),
      (CommunicationMethod.chat, null),
    ]) {
      await service.createInteraction(
        CreateInteractionCommand(
          partyName: 'Acme',
          summary: method.name,
          method: method,
          contactAddress: value,
        ),
      );
    }
    for (final (query, found) in [
      ('021555', ['phone']),
      ('021 555 123', ['phone']),
      ('sam@example', ['email']),
      ('-', <String>[]),
      ('999', <String>[]),
    ]) {
      expect(
        (await service.interactions.search(query))
            .map((e) => e.interaction.summary),
        found,
        reason: query,
      );
    }
    final exact = await service.interactions.search('021555123');
    expect(exact.single.rank, 1);
  }

  test('search finds it (memory)', () => searches(CrmService.inMemory()));
  test('search finds it (SQLite)', () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    await searches(
      CrmService(
        parties: LocalPartyRepository(db),
        interactions: LocalInteractionRepository(db),
        clock: const SystemClock(),
      ),
    );
  });

  test('survives JSON export, and older exports still import', () {
    final item = Interaction(
      id: 'i',
      partyId: 'p',
      summary: 's',
      timestamp: DateTime.utc(2026),
      createdAt: DateTime.utc(2026),
      contactAddress: '021 555 123',
    );
    final json = jsonDecode(
      jsonEncode(LedgerSnapshot.interactionToJson(item)),
    ) as Map<String, Object?>;
    expect(
      LedgerSnapshot.interactionFromJson(json).contactAddress,
      '021 555 123',
    );
    json.remove('contactAddress');
    expect(LedgerSnapshot.interactionFromJson(json).contactAddress, isNull);
  });

  group('upgrading from schema 6', () {
    late String path;
    setUp(() async {
      final dir = await Directory.systemTemp.createTemp('crm-v6-');
      addTearDown(() => dir.delete(recursive: true));
      path = '${dir.path}/crm.sqlite';
      await writeLegacyDatabase(path, version: 4);
      await (await AppDatabase.open(path: path, useFfi: true)).close();
      final raw = await databaseFactoryFfi.openDatabase(path);
      for (final column in ['contact_address', 'contact_address_search']) {
        await raw.execute('ALTER TABLE interactions DROP COLUMN $column');
      }
      await raw.setVersion(6);
      await raw.close();
    });
    tearDown(() => AppDatabase.debugMigrationFailpoint = null);

    test('keeps every record and can then store an address', () async {
      final db = await AppDatabase.open(path: path, useFfi: true);
      addTearDown(db.close);
      await db.checkSchema();
      await db.checkWritable();
      expect(await db.debugCount('interactions'), 3);
      final old = (await db.getInteraction('earlier'))!;
      expect(old.contactName, 'ÓSCAR Díaz');
      expect(old.contactAddress, isNull);
    });

    test('a failure part-way leaves the old file as it was', () async {
      AppDatabase.debugMigrationFailpoint = (point) {
        if (point == 'v7-contact_address-added') throw StateError('injected');
      };
      await expectLater(
        AppDatabase.open(path: path, useFfi: true),
        throwsStateError,
      );
      final raw = await databaseFactoryFfi.openDatabase(path);
      addTearDown(raw.close);
      expect(await raw.getVersion(), 6);
      expect(
        (await raw.rawQuery('PRAGMA table_info(interactions)'))
            .map((c) => c['name']),
        isNot(contains('contact_address')),
      );
    });
  });

  test('every language names both fields', () {
    for (final code in appLanguages.keys) {
      final l10n = l10nFor(code);
      expect(l10n.phoneField, isNotEmpty);
      expect(l10n.emailField, isNot(l10n.phoneField));
    }
  });
}
