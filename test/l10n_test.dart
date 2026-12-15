import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/l10n.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/settings.dart';
import 'package:my_little_crm/features/export/history_export_service.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';
import 'package:my_little_crm/features/reminders/reminder_reconciler.dart';
import 'package:my_little_crm/features/settings/settings.dart';

Map<String, Object?> _arb(String code) =>
    jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
        as Map<String, Object?>;

Future<CrmService> _service() async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime(2026, 12, 15, 12)),
  );
  await service.createInteraction(
    CreateInteractionCommand(
      partyName: 'Red Energy',
      contactName: 'Sam',
      summary: 'Asked about the gas bill',
      timestamp: DateTime(2026, 12, 14, 10),
      referenceNumbers: const ['123'],
      commitment: 'Will call back',
      followUpDueAt: DateTime(2026, 12, 14),
      // An emoji in a file name must not stop a PDF.
      newAttachments: [NewAttachment(name: 'bill 🔥.pdf', bytes: Uint8List(9))],
    ),
  );
  return service;
}

void main() {
  test('every language has every text, with the same placeholders', () {
    final files = {
      for (final f in Directory('lib/l10n').listSync())
        if (RegExp(r'app_(\w+)\.arb$').firstMatch(f.path) case final m?) m[1]!,
    };
    expect(files, appLanguages.keys.toSet());
    final english = _arb('en');
    final keys = english.keys.where((k) => !k.startsWith('@')).toSet();
    for (final code in files) {
      final other = _arb(code);
      expect(other.keys.where((k) => !k.startsWith('@')).toSet(), keys);
      for (final key in keys) {
        final meta = english['@$key'] as Map<String, Object?>?;
        final names =
            (meta?['placeholders'] as Map<String, Object?>?)?.keys ?? const [];
        for (final name in names) {
          expect(other[key], contains('{$name'), reason: '$code $key');
        }
      }
    }
  });

  for (final code in appLanguages.keys) {
    for (final (size, scale) in const [
      (Size(360, 740), 1.0),
      (Size(390, 844), 2.0),
      (Size(1280, 800), 1.0),
    ]) {
      testWidgets('$code at $size, text x$scale: screens fit', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final service = await _service();
        final l10n = lookupAppLocalizations(Locale(code));
        await tester.pumpWidget(
          SettingsScope(
            settings: SettingsController(MemorySettingsStore())
              ..value = AppSettings(language: code),
            child: MyLittleCrmApp(service: service),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.addInteraction), findsWidgets);
        for (final icon in [
          Icons.checklist_outlined,
          Icons.people_outline,
          Icons.search,
        ]) {
          final tab = find.byIcon(icon);
          if (tab.evaluate().isEmpty) continue;
          await tester.tap(tab.first, warnIfMissed: false);
          await tester.pumpAndSettle();
        }
        final item = (await service.searchInteractions('gas')).single;
        editInteraction(
          tester.element(find.byType(Scaffold).first),
          service,
          existing: item,
          partyName: 'Red Energy',
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.editInteraction), findsOneWidget);
        expect(find.text(l10n.attachFile), findsOneWidget);
        expect(find.text(l10n.saveInteraction).hitTestable(), findsOneWidget);
        // Any overflow has already failed the test.
      });
    }
  }

  testWidgets('choosing a language switches the app at once and is saved', (
    tester,
  ) async {
    final store = MemorySettingsStore();
    final settings = SettingsController(store);
    await tester.pumpWidget(
      SettingsScope(
        settings: settings,
        child: MyLittleCrmApp(service: await _service()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add interaction'), findsWidgets);
    showDialog<void>(
      context: tester.element(find.byType(Scaffold).first),
      builder: (_) => SettingsDialog(settings: settings),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch').last);
    await tester.pumpAndSettle();
    final german = lookupAppLocalizations(const Locale('de'));
    expect(find.text(german.settings), findsWidgets);
    expect((await store.load()).language, 'de');
    await tester.tap(find.text(german.done));
    await tester.pumpAndSettle();
    expect(find.text(german.addInteraction), findsWidgets);
    expect(find.text('Add interaction'), findsNothing);
  });

  testWidgets('follows the device language; an unsupported one is English', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final (locale, code) in const [
      (Locale('fr', 'CA'), 'fr'),
      (Locale('ja'), 'en'),
    ]) {
      tester.platformDispatcher.localeTestValue = locale;
      tester.platformDispatcher.localesTestValue = [locale];
      await tester.pumpWidget(
        MyLittleCrmApp(key: UniqueKey(), service: await _service()),
      );
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(Locale(code));
      expect(find.text(l10n.addInteraction), findsWidgets);
      expect(l10nFor(null).localeName, code);
    }
  });

  for (final code in appLanguages.keys) {
    test('$code: the PDF and the hidden-details reminder', () async {
      final service = await _service();
      final l10n = lookupAppLocalizations(Locale(code));
      final pdf = await HistoryExportService(
        service,
        l10n: l10n,
      ).exportLedgerPdf();
      expect(pdf.bytes, isNotEmpty); // throws if a letter is missing
      final reminders = buildReminders(
        openFollowUps: await service.outstandingFollowUps(),
        partyNames: const {},
        now: DateTime(2026, 12, 13),
        timeZone: 'UTC',
        showDetails: false,
        l10n: l10n,
      ).values;
      expect(reminders, isNotEmpty);
      expect(reminders.map((r) => r.title), everyElement(l10n.reminderTitle));
    });
  }
}
