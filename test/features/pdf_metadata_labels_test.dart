// Bold metadata labels with regular values in both PDF exports (#59).
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/export/history_export_service.dart';
import 'package:pdf/pdf.dart' show TtfParser;
import 'package:pdf/widgets.dart' as pw;

const _longUuid = '9a8615cb-f7a6-44d1-89c4-7cedfb8868e1';

Interaction _full(
  PartyId partyId, {
  String id = _longUuid,
  DateTime? timestamp,
}) => Interaction(
  id: id,
  partyId: partyId,
  summary: 'Asked about the retention offer',
  timestamp: timestamp ?? DateTime.utc(2026, 10, 15, 1, 30),
  createdAt: DateTime.utc(2026, 10, 15, 1, 30),
  contactName: 'Leo (online chat)',
  referenceNumbers: ['INV-0098812', 'CASE-${'7' * 60}'],
  commitment:
      'Retention team to call with the written offer.\n'
      'Second line: ${List.filled(40, 'confirm the plan details').join(' ')}',
  followUp: FollowUp(dueAt: DateTime.utc(2026, 11, 16, 4, 30), hasTime: true),
);

Interaction _bare(PartyId partyId) => Interaction(
  id: 'bare-record',
  partyId: partyId,
  summary: 'Short note: no extra fields',
  timestamp: DateTime.utc(2026, 10, 16),
  createdAt: DateTime.utc(2026, 10, 16, 9),
);

/// A metadata line as drawn: its label and value spans and their weights.
typedef _Line = ({String label, String value, bool labelBold, bool valueBold});

/// Every bold-label metadata line in [widgets], in drawing order.
List<_Line> _metadataLines(Iterable<pw.Widget> widgets) => [
  for (final widget in widgets) ..._linesOf(widget),
];

Iterable<_Line> _linesOf(pw.Widget widget) sync* {
  if (widget is pw.SingleChildWidget && widget.child != null) {
    yield* _linesOf(widget.child!);
  } else if (widget is pw.RichText && widget is! pw.Text) {
    final children = (widget.text as pw.TextSpan).children!;
    final [label as pw.TextSpan, value as pw.TextSpan] = children;
    yield (
      label: label.text!,
      value: value.text!,
      labelBold: label.style?.fontWeight == pw.FontWeight.bold,
      valueBold: value.style?.fontWeight == pw.FontWeight.bold,
    );
  }
}

/// Base font names of every font embedded in [pdf].
Set<String> _embeddedFonts(Uint8List pdf) => {
  for (final m in RegExp(
    r'/BaseFont\s*/([A-Za-z0-9+\-]+)',
  ).allMatches(latin1.decode(pdf)))
    m.group(1)!.replaceFirst(RegExp(r'^[A-Z]{6}\+'), ''),
};

Future<ByteData> _regular() =>
    rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
Future<ByteData> _bold() => rootBundle.load('assets/fonts/NotoSans-Bold.ttf');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CrmService service;
  late Party party;
  late HistoryExportService exporter;

  setUp(() async {
    service = CrmService.inMemory(
      clock: FixedClock(DateTime.utc(2026, 11, 16)),
    );
    party = await service.parties.findOrCreate('Brightline Mobile');
    await service.interactions.save(_full(party.id));
    await service.interactions.save(_bare(party.id));
    exporter = HistoryExportService(service);
  });

  test('bold labels with regular values, only for fields present', () async {
    final section = exporter.partySection(
      party,
      await service.partyHistory(party.id)
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
    );

    final lines = _metadataLines(
      HistoryExportService.sectionWidgets(section, 'now'),
    );

    expect(lines.every((l) => l.labelBold && !l.valueBold), isTrue);
    expect(lines.map((l) => l.label), [
      // The full record, in its usual order.
      'Contact: ',
      'References: ',
      'Commitment: ',
      'Follow-up: ',
      'Record: ',
      'Created: ',
      // The bare record has only its record id and creation time.
      'Record: ',
      'Created: ',
    ]);
    expect(lines[0].value, 'Leo (online chat)');
    expect(lines[1].value, 'INV-0098812, CASE-${'7' * 60}');
    expect(lines[2].value, startsWith('Retention team to call'));
    expect(lines[2].value, contains('\nSecond line: '));
    // A readable local date and label; Record and Created stay ISO (#85).
    expect(
      lines[3].value,
      '${exporter.pdfDateTime(DateTime.utc(2026, 11, 16, 4, 30))} (Open)',
    );
    expect(lines[4].value, _longUuid);
    expect(lines[5].value, '2026-10-15T01:30:00.000Z');
    expect(lines[6].value, 'bare-record');
    expect(lines[7].value, '2026-10-16T09:00:00.000Z');
    // A colon in user text is never taken as a label.
    expect(lines.map((l) => l.label), isNot(contains('Short note: ')));
    expect(lines.map((l) => l.label), isNot(contains('Second line: ')));
  });

  test('keeps the text lines used by the glyph check and tests', () async {
    final section = exporter.partySection(
      party,
      await service.partyHistory(party.id)
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
    );

    final [full, bare] = section.entries;
    expect(full.lines, [
      full.heading,
      'Asked about the retention offer',
      'Contact: Leo (online chat)',
      'References: INV-0098812, CASE-${'7' * 60}',
      'Commitment: ${_full(party.id).commitment}',
      'Follow-up: ${exporter.pdfDateTime(DateTime.utc(2026, 11, 16, 4, 30))} (Open)',
      'Record: $_longUuid',
      'Created: 2026-10-15T01:30:00.000Z',
    ]);
    expect(bare.lines, [
      bare.heading,
      'Short note: no extra fields',
      'Record: bare-record',
      'Created: 2026-10-16T09:00:00.000Z',
    ]);
  });

  test('party and ledger PDFs draw metadata the same way', () async {
    final other = await service.parties.findOrCreate('Another Co');
    await service.interactions.save(
      Interaction(
        id: 'other',
        partyId: other.id,
        summary: 'Other party note',
        timestamp: DateTime.utc(2026, 10, 16),
        createdAt: DateTime.utc(2026, 10, 16, 9),
      ),
    );
    final snapshot = await service.snapshot();
    final ledger = exporter.ledgerSections(
      snapshot.parties,
      snapshot.interactions,
    );
    final single = exporter.partySection(
      party,
      await service.partyHistory(party.id)
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
    );

    final inLedger = ledger.singleWhere((s) => s.name == party.name);
    expect(
      _metadataLines(
        HistoryExportService.sectionWidgets(inLedger, 'now', anchor: 'p-1'),
      ),
      _metadataLines(HistoryExportService.sectionWidgets(single, 'now')),
    );
    expect(
      _metadataLines(HistoryExportService.sectionWidgets(ledger.first, 'now'))
          .map((l) => (l.label, l.value)),
      [('Record: ', 'other'), ('Created: ', '2026-10-16T09:00:00.000Z')],
    );
  });

  test('embeds a real bold face alongside the regular one', () async {
    final section = exporter.partySection(
      party,
      await service.partyHistory(party.id),
    );
    for (final contents in [false, true]) {
      final pdf = await HistoryExportService.renderPdf(
        font: await _regular(),
        boldFont: await _bold(),
        sections: [section],
        generatedAt: '2026-11-16T00:00:00.000Z',
        contents: contents,
      );

      expect(_embeddedFonts(pdf), {'NotoSans-Regular', 'NotoSans-Bold'});
    }
  });

  test('both exports embed the bold face', () async {
    final partyPdf = await exporter.exportPdf(party.id);
    final ledgerPdf = await exporter.exportLedgerPdf();

    expect(_embeddedFonts(partyPdf.bytes), {
      'NotoSans-Regular',
      'NotoSans-Bold',
    });
    expect(_embeddedFonts(ledgerPdf.bytes), {
      'NotoSans-Regular',
      'NotoSans-Bold',
    });
  });

  test('the bold face maps exactly the characters of the regular', () async {
    // The PDF glyph check is derived from the regular font's cmap, so the
    // bold face must draw every character the check lets through.
    final regular = TtfParser(await _regular()).charToGlyphIndexMap.keys;
    final bold = TtfParser(await _bold()).charToGlyphIndexMap.keys;

    expect(bold.toSet(), regular.toSet());
  });

  test('long wrapped values still render on the expected pages', () async {
    final busy = await service.parties.findOrCreate('Busy Co');
    for (var i = 0; i < 30; i++) {
      await service.interactions.save(
        _full(
          busy.id,
          id: '$_longUuid-$i',
          timestamp: DateTime.utc(2026, 1, 1 + i),
        ),
      );
    }
    final section = exporter.partySection(
      busy,
      await service.partyHistory(busy.id),
    );

    final pdf = await HistoryExportService.renderPdf(
      font: await _regular(),
      boldFont: await _bold(),
      sections: [section],
      generatedAt: '2026-11-16T00:00:00.000Z',
      contents: false,
    );

    expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
    final pages = RegExp(r'/Type\s*/Page(?![s\w])')
        .allMatches(latin1.decode(pdf))
        .length;
    expect(pages, greaterThan(1));
    expect(pages, lessThan(30));
  });
}
