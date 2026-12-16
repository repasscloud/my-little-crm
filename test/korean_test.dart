import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/date_format.dart';
import 'package:my_little_crm/core/l10n.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/attachments/attachments_field.dart';
import 'package:my_little_crm/features/export/history_export_service.dart';
import 'package:pdf/pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final korean = lookupAppLocalizations(const Locale('ko'));
  final now = DateTime(2026, 12, 15, 12);

  Future<CrmService> service() async {
    final service = CrmService.inMemory(clock: FixedClock(now));
    await service.createInteraction(
      CreateInteractionCommand(
        partyName: '한국전력공사',
        contactName: '김민지',
        summary:
            '전기 요금 청구서에 대해 문의했습니다. 담당자가 다음 주까지 다시 '
            '연락하기로 했습니다. Dvořák, Привет, ₩50,000',
        timestamp: DateTime(2026, 12, 14, 10),
        referenceNumbers: const ['123'],
        commitment: '환불 예정',
        followUpDueAt: DateTime(2026, 12, 18),
      ),
    );
    return service;
  }

  test('dates read as Korean', () {
    final format = AppDateFormat(
      locale: 'ko',
      use24HourFormat: false,
      now: now,
      l10n: korean,
    );
    expect(format.dateTime(DateTime(2026, 12, 15, 10)), '오늘 오전 10:00');
    expect(format.date(DateTime(2026, 12, 18)), contains('12월 18일'));
  });

  test('a PDF keeps Korean dates', () async {
    final export = HistoryExportService(
      await service(),
      l10n: korean,
      dateFormat: AppDateFormat(
        locale: 'ko',
        use24HourFormat: false,
        now: now,
        l10n: korean,
      ),
    );
    expect(export.pdfDate(DateTime(2026, 12, 18)), contains('12월 18일'));
    expect(export.pdfDateTime(now), contains('오후 12:00'));
  });

  test('file sizes use the decimal mark of the language', () {
    const size = 4404019; // 4.2 MB
    expect(attachmentSize(korean, size), '4.2 MB');
    expect(attachmentSize(englishL10n, size), '4.2 MB');
    expect(
      attachmentSize(lookupAppLocalizations(const Locale('de')), size),
      '4,2 MB',
    );
  });

  test('search finds part of a Korean word', () async {
    final crm = await service();
    for (final query in ['청구서', '전력', '요금 담당자', '김민']) {
      expect(await crm.searchInteractions(query), hasLength(1), reason: query);
    }
    expect(await crm.searchInteractions('가스'), isEmpty);
  });

  // English too: Korean records must print whatever the app's language.
  for (final l10n in [korean, englishL10n]) {
    test('${l10n.localeName}: Korean records export as PDF', () async {
      final crm = await service();
      late PdfRenderJob job;
      final export = HistoryExportService(
        crm,
        l10n: l10n,
        renderer: (value) {
          job = value;
          return HistoryExportService.renderInBackground(value);
        },
      );
      final pdf = await export.exportLedgerPdf();
      expect(job.fallbackFont, isNotNull);
      expect(pdf.bytes.length, lessThan(500000)); // only the letters used
      final party = (await crm.snapshot()).parties.single;
      expect((await export.exportPdf(party.id)).bytes, isNotEmpty);
    });
  }

  test('a report without Korean keeps the usual fonts', () async {
    final crm = CrmService.inMemory(clock: FixedClock(now));
    await crm.createInteraction(
      CreateInteractionCommand(
        partyName: 'Acme',
        summary: 'Hello',
        timestamp: now,
      ),
    );
    await HistoryExportService(
      crm,
      renderer: (job) async {
        expect(job.fallbackFont, isNull);
        return HistoryExportService.renderInBackground(job);
      },
    ).exportLedgerPdf();
  });

  test('both Korean fonts draw every syllable and every translated text', () {
    final document = PdfDocument();
    final arb = File('lib/l10n/app_ko.arb')
        .readAsStringSync()
        .runes
        .where((c) => c > 0x7f)
        .toSet();
    final latin = PdfTtfFont(
      document,
      File('assets/fonts/NotoSans-Regular.ttf')
          .readAsBytesSync()
          .buffer
          .asByteData(),
    );
    for (final weight in ['Regular', 'Bold']) {
      final font = PdfTtfFont(
        document,
        File('assets/fonts/NotoSansKR-$weight.ttf')
            .readAsBytesSync()
            .buffer
            .asByteData(),
      );
      for (var c = 0xac00; c <= 0xd7a3; c++) {
        if (!font.isRuneSupported(c)) fail('$weight lacks U+$c');
      }
      for (final c in arb) {
        expect(
          font.isRuneSupported(c) || latin.isRuneSupported(c),
          isTrue,
          reason: String.fromCharCode(c),
        );
      }
    }
  });

  test('separate letters in a file name join into syllables', () {
    expect(HistoryExportService.composeHangul('한글.pdf'), '한글.pdf');
    expect(HistoryExportService.composeHangul('가ㄴ abc'), '가ㄴ abc');
  });
}
