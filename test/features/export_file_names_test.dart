// Export file names: party slugs and local dates (#86).
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/features/export/export_file_names.dart';
import 'package:my_little_crm/features/export/history_export_service.dart';
import 'package:my_little_crm/features/export/ledger_transfer.dart';

/// Characters no file name may hold on at least one supported platform.
final _unsafe = RegExp(r'[<>:"/\\|?*\x00-\x1f\x7f\s.]');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('fileSlug', () {
    test('lower-cases and joins words with single dashes', () {
      expect(fileSlug('BrightSure Insurance'), 'brightsure-insurance');
      expect(fileSlug('  Acme   Bank  '), 'acme-bank');
      expect(fileSlug('Smith & Sons, Ltd.'), 'smith-sons-ltd');
    });

    test('strips characters reserved on Windows, macOS and Linux', () {
      expect(fileSlug(r'a<b>c:d"e/f\g|h?i*j'), 'a-b-c-d-e-f-g-h-i-j');
      expect(fileSlug('tab\there\nnew\x00line\x7f'), 'tab-here-new-line');
      expect(fileSlug('../../etc/passwd'), 'etc-passwd');
      expect(fileSlug('trailing dot.'), 'trailing-dot');
      expect(fileSlug('.hidden'), 'hidden');
    });

    test('keeps letters and digits in any script', () {
      expect(fileSlug('Renée — Énergie'), 'renée-énergie');
      expect(fileSlug('東京保険'), '東京保険');
      expect(fileSlug('Καλημέρα 24/7'), 'καλημέρα-24-7');
      // A decomposed accent (e + combining acute) stays with its letter.
      expect(fileSlug('Café'), 'café');
    });

    test('drops emoji and falls back when nothing is left', () {
      expect(fileSlug('Pizza 🍕 Place'), 'pizza-place');
      expect(fileSlug('🙂🙂'), fallbackFileSlug);
      expect(fileSlug(''), fallbackFileSlug);
      expect(fileSlug(' -- '), fallbackFileSlug);
      expect(fileSlug('???'), fallbackFileSlug);
    });

    test('caps the length without leaving a trailing dash', () {
      final long = fileSlug(List.filled(40, 'word').join(' '));
      expect(long.runes.length, lessThanOrEqualTo(maxFileSlugLength));
      expect(long, startsWith('word-word-'));
      expect(long, isNot(endsWith('-')));
      // 48 code points of a four-byte script still fit a 255-byte name.
      final wide = partyHistoryFileName(
        String.fromCharCodes(List.filled(300, 0x20000)),
        DateTime(2026, 11, 15, 12),
        'json',
      );
      expect(wide.runes.length, maxFileSlugLength + 24);
      expect(wide.codeUnits.length, lessThan(255));
    });

    test('never returns an unsafe or empty slug', () {
      for (final name in [
        'CON',
        'nul',
        'a . b',
        '  ',
        '​',
        'x' * 500,
        'Ünïcödé Ltd',
        'A/B Testing: "Q4"?',
      ]) {
        final slug = fileSlug(name);
        expect(slug, isNotEmpty, reason: name);
        expect(slug, isNot(contains(_unsafe)), reason: name);
        expect(slug, isNot(startsWith('-')), reason: name);
        expect(slug, isNot(endsWith('-')), reason: name);
      }
    });
  });

  group('exportFileDate uses the local calendar day', () {
    test('just before and just after local midnight', () {
      expect(exportFileDate(DateTime(2026, 11, 15, 23, 59, 59)), '2026-11-15');
      expect(exportFileDate(DateTime(2026, 11, 16, 0, 0, 1)), '2026-11-16');
      // The same moments as UTC values still give the local day.
      expect(
        exportFileDate(DateTime(2026, 11, 15, 23, 59, 59).toUtc()),
        '2026-11-15',
      );
      expect(
        exportFileDate(DateTime(2026, 11, 16, 0, 0, 1).toUtc()),
        '2026-11-16',
      );
      expect(exportFileDate(DateTime(987, 1, 2)), '0987-01-02');
    });

    test('party exports name the party and the local day', () async {
      for (final (local, day) in [
        (DateTime(2026, 11, 16, 0, 30), '2026-11-16'),
        (DateTime(2026, 11, 15, 23, 30), '2026-11-15'),
      ]) {
        final service = CrmService.inMemory(clock: FixedClock(local.toUtc()));
        final party = await service.parties.findOrCreate('BrightSure / Ltd.');
        final exporter = HistoryExportService(service);
        expect(
          (await exporter.exportJson(party.id)).name,
          'brightsure-ltd-history-$day.json',
        );
        expect(
          (await exporter.exportPdf(party.id)).name,
          'brightsure-ltd-history-$day.pdf',
        );
      }
    });

    test('full exports are dated by the local day', () async {
      for (final (local, day) in [
        (DateTime(2026, 11, 16, 0, 30), '2026-11-16'),
        (DateTime(2026, 11, 15, 23, 30), '2026-11-15'),
      ]) {
        final service = CrmService.inMemory(clock: FixedClock(local.toUtc()));
        await service.parties.findOrCreate('Acme');
        expect(
          (await LedgerTransfer(service).build()).name,
          'my-little-crm-export-$day.json',
        );
        expect(
          (await HistoryExportService(service).exportLedgerPdf()).name,
          'my-little-crm-report-$day.pdf',
        );
      }
    });
  });
}
