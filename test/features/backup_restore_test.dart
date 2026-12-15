import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/backup_format.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger_backup.dart';
import 'package:my_little_crm/domain/repositories.dart';
import 'package:my_little_crm/features/export/backup_restore.dart';

final _clock = FixedClock(DateTime.utc(2026, 12, 1, 9, 30));

/// Stands in for the native backup, which the SQLite tests cover.
class _FakeBackup implements LedgerBackup {
  _FakeBackup({this.failRestore});
  final Object? failRestore;
  final restored = <List<int>>[];

  @override
  Future<Uint8List> create() async => Uint8List(0);

  @override
  BackupManifest inspect(List<int> bytes) {
    if (bytes.isEmpty) {
      throw const BackupFormatException('This backup file is damaged.');
    }
    return BackupManifest(
      schemaVersion: 4,
      appVersion: '1.1.2+18',
      createdAt: DateTime.utc(2026, 11, 20, 14, 5),
      parties: 7,
      interactions: 42,
      sha256: 'x',
    );
  }

  @override
  Future<void> restore(List<int> bytes) async {
    if (failRestore case final error?) throw error;
    restored.add(bytes);
  }
}

CrmService _service(LedgerBackup? backup) {
  final interactions = MemoryInteractionRepository();
  return CrmService(
    parties: MemoryPartyRepository(interactions, _clock),
    interactions: interactions,
    clock: _clock,
    backup: backup,
  );
}

Future<void> _restore(
  WidgetTester tester,
  CrmService service,
  List<int> bytes,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                BackupRestore(service).restoreBytes(context, bytes),
            child: const Text('Go'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Go'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('restore shows the backup date and counts, then restores and '
      'refreshes', (tester) async {
    final backup = _FakeBackup();
    final service = _service(backup);
    await _restore(tester, service, [1, 2, 3]);

    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(
      find.textContaining('7 parties and 42 interactions'),
      findsOneWidget,
    );
    expect(find.textContaining('2026'), findsOneWidget);
    await tester.tap(find.text('Replace and restore'));
    await tester.pumpAndSettle();

    expect(backup.restored, [
      [1, 2, 3],
    ]);
    expect(service.revision.value, 1);
    expect(find.text('Restored 7 parties and 42 interactions'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('cancelling the confirmation restores nothing', (tester) async {
    final backup = _FakeBackup();
    await _restore(tester, _service(backup), [1]);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(backup.restored, isEmpty);
  });

  testWidgets('a refused file shows its reason without asking', (tester) async {
    final backup = _FakeBackup();
    await _restore(tester, _service(backup), const []);
    expect(find.text('Restore this backup?'), findsNothing);
    expect(find.text('This backup file is damaged.'), findsOneWidget);
    expect(backup.restored, isEmpty);
  });

  testWidgets('a failed restore says the ledger was not changed', (
    tester,
  ) async {
    final service = _service(_FakeBackup(failRestore: StateError('disk')));
    await _restore(tester, service, [1]);
    await tester.tap(find.text('Replace and restore'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not restore. Your ledger was not changed.'),
      findsOneWidget,
    );
    expect(service.revision.value, 0);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  for (final item in ['Back up…', 'Restore from backup…']) {
    testWidgets('"$item" in the demo says it is not available', (tester) async {
      await tester.pumpWidget(
        MyLittleCrmApp(service: CrmService.inMemory(clock: _clock), demo: true),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
      expect(find.text(backupUnavailableMessage), findsOneWidget);
    });
  }
}
