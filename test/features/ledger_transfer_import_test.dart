import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/features/export/ledger_transfer.dart';

/// A button that hands [bytes] to the import flow, as the file picker would.
Future<CrmService> _pump(WidgetTester tester, List<int> bytes) async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime.utc(2026, 11, 15, 12)),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                LedgerTransfer(service).importBytes(context, bytes),
            child: const Text('Import'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Import'));
  await tester.pumpAndSettle();
  return service;
}

void main() {
  final fixture = File('test/fixtures/ledger_v1.json').readAsStringSync();

  testWidgets('confirms and reports the counts actually imported', (
    tester,
  ) async {
    final service = await _pump(tester, utf8.encode(fixture));
    expect(
      find.text('Add 3 parties and 3 interactions to this empty ledger?'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();
    expect(find.text('Imported 3 parties and 3 interactions'), findsOneWidget);
    expect(await service.interactions.count(), 3);
    expect(service.revision.value, 1);
  });

  testWidgets('shows the specific reason and writes nothing', (tester) async {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    final items = (json['interactions']! as List).cast<Map<String, Object?>>();
    items[2]['id'] = items[0]['id'];
    final service = await _pump(tester, utf8.encode(jsonEncode(json)));
    expect(find.text('Import this export?'), findsNothing);
    expect(
      find.textContaining('two interactions share the ID "${items[0]['id']}"'),
      findsOneWidget,
    );
    expect(await service.parties.list(), isEmpty);
    expect(await service.interactions.count(), 0);
    expect(service.revision.value, 0);
  });

  testWidgets('names clashing parties', (tester) async {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    final parties = (json['parties']! as List).cast<Map<String, Object?>>();
    parties[0]['name'] = 'Ärzte';
    parties[1]['name'] = 'ärzte';
    final service = await _pump(tester, utf8.encode(jsonEncode(json)));
    expect(find.textContaining('"Ärzte" and "ärzte"'), findsOneWidget);
    expect(await service.parties.list(), isEmpty);
  });

  testWidgets('refuses a file that is not UTF-8 text', (tester) async {
    await _pump(tester, [0xff, 0xfe, 0x00]);
    expect(find.text('This file is not valid JSON.'), findsOneWidget);
  });
}
