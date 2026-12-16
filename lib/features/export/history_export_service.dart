import 'dart:convert';

import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat, PdfTooBigPageException;
import 'package:pdf/widgets.dart' as pw;

import '../../core/clock.dart';
import '../../core/date_format.dart';
import '../../core/l10n.dart';
import '../../domain/crm_service.dart';
import '../../domain/ledger.dart';
import '../../domain/models.dart';
import 'export_file_names.dart';

class ExportDocument {
  const ExportDocument(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
  String get content => utf8.decode(bytes);
}

/// Lays out a PDF from prepared text; [HistoryExportService.renderInBackground]
/// unless a test swaps it.
typedef PdfRenderer = Future<Uint8List> Function(PdfRenderJob job);

/// Everything a background isolate needs to lay out a PDF.
typedef PdfRenderJob = ({
  ByteData font,
  ByteData boldFont,
  ByteData? fallbackFont,
  List<PdfPartySection> sections,
  String generatedAt,
  bool contents,
  AppLocalizations l10n,
});

class HistoryExportService {
  HistoryExportService(
    this.service, {
    this._clock,
    this.dateFormat,
    this.renderer = renderInBackground,
    AppLocalizations? l10n,
  }) : l10n = l10n ?? englishL10n;

  /// The language of the PDF's headings and labels.
  final AppLocalizations l10n;

  /// The JSON `format` of a one-party export (#86). It is deliberately not
  /// [LedgerSnapshot.format]: a one-party file cannot be imported.
  static const partyHistoryFormat = 'my-little-crm-party-history';
  static const partyHistoryFormatVersion = 1;

  final Clock? _clock;

  /// The clock for "Generated" and file names: the one given, otherwise the
  /// service's, so exports agree with the rest of the app (#86).
  Clock get clock => _clock ?? service.clock;

  /// Formats dates in PDF reports; without one, en_US is used.
  final AppDateFormat? dateFormat;

  /// Lays out the PDF; off the UI thread by default.
  final PdfRenderer renderer;

  /// A date and time for the PDF, in the user's locale when the bundled font
  /// can draw it, otherwise in en_US (e.g. Japanese 年/月/日 have no glyphs).
  @visibleForTesting
  String pdfDateTime(DateTime value) =>
      _pdfSafe((format) => format.fullDateTime(value));

  /// A day-only date for the PDF, with the same font fallback.
  @visibleForTesting
  String pdfDate(DateTime value) =>
      _pdfSafe((format) => format.fullDate(value));

  String _pdfSafe(String Function(AppDateFormat format) render) {
    final format =
        dateFormat ??
        AppDateFormat(
          locale: 'en_US',
          use24HourFormat: false,
          now: clock.now(),
        );
    final localized = render(format);
    if (_isPdfTextSupported(localized)) return localized;
    return render(
      AppDateFormat(
        locale: 'en_US',
        use24HourFormat: format.use24HourFormat,
        now: format.now,
      ),
    );
  }

  static const unsupportedPdfTextMessage =
      'PDF export cannot safely display every character in this history. '
      'Choose JSON instead.';
  // Ranges from the cmap of assets/fonts/NotoSans-Regular.ttf. Keep this in
  // sync with that bundled asset; PDF text layout accepts tabs and newlines as
  // structural whitespace even though they do not have font glyphs.
  static const _pdfSupportedCodePointRanges = <(int, int)>[
    (0x20, 0x7e),
    (0xa0, 0x377),
    (0x37a, 0x37f),
    (0x384, 0x38a),
    (0x38c, 0x38c),
    (0x38e, 0x3a1),
    (0x3a3, 0x3e1),
    (0x3f0, 0x52f),
    (0x1ab0, 0x1ac0),
    (0x1c80, 0x1c88),
    (0x1d00, 0x1df9),
    (0x1dfb, 0x1f15),
    (0x1f18, 0x1f1d),
    (0x1f20, 0x1f45),
    (0x1f48, 0x1f4d),
    (0x1f50, 0x1f57),
    (0x1f59, 0x1f59),
    (0x1f5b, 0x1f5b),
    (0x1f5d, 0x1f5d),
    (0x1f5f, 0x1f7d),
    (0x1f80, 0x1fb4),
    (0x1fb6, 0x1fc4),
    (0x1fc6, 0x1fd3),
    (0x1fd6, 0x1fdb),
    (0x1fdd, 0x1fef),
    (0x1ff2, 0x1ff4),
    (0x1ff6, 0x1ffe),
    (0x2000, 0x2064),
    (0x2066, 0x2071),
    (0x2074, 0x208e),
    (0x2090, 0x209c),
    (0x20a0, 0x20bf),
    (0x20f0, 0x20f0),
    (0x2100, 0x215f),
    (0x2184, 0x2184),
    (0x2189, 0x2189),
    (0x25cc, 0x25cc),
    (0x2c60, 0x2c7f),
    (0x2de0, 0x2e52),
    (0xa640, 0xa69f),
    (0xa700, 0xa7bf),
    (0xa7c2, 0xa7ca),
    (0xa7f5, 0xa7ff),
    (0xa92e, 0xa92e),
    (0xab30, 0xab6b),
    (0xfb00, 0xfb06),
    (0xfe00, 0xfe00),
    (0xfe20, 0xfe2f),
    (0xfeff, 0xfeff),
    (0xfffc, 0xfffd),
  ];
  // What assets/fonts/NotoSansKR-*.ttf adds: Korean, and the punctuation and
  // full-width forms used with it.
  static const _koreanCodePointRanges = <(int, int)>[
    (0x3000, 0x303f),
    (0x3131, 0x318e),
    (0xac00, 0xd7a3),
    (0xff01, 0xff5e),
    (0xffe6, 0xffe6),
  ];
  final CrmService service;

  /// One party's history as JSON (#86). Each interaction is written exactly
  /// as "Export everything" writes it ([LedgerSnapshot.interactionToJson]),
  /// so follow-up `hasTime` survives. `schemaVersion` is kept from the first
  /// version of this file for readers that check it. See
  /// docs/EXPORT-FORMATS.md.
  Future<ExportDocument> exportJson(PartyId partyId) async {
    final party = await _party(partyId);
    final items = await _history(partyId);
    final now = clock.now();
    final content = const JsonEncoder.withIndent('  ').convert({
      'format': partyHistoryFormat,
      'formatVersion': partyHistoryFormatVersion,
      'schemaVersion': 1,
      'encrypted': false,
      'generatedAt': now.toUtc().toIso8601String(),
      'party': {'id': party.id, 'name': party.name},
      'interactions': [
        for (final i in items) LedgerSnapshot.interactionToJson(i),
      ],
    });
    return ExportDocument(
      partyHistoryFileName(party.name, now, 'json'),
      Uint8List.fromList(utf8.encode(content)),
    );
  }

  /// One party's history as a PDF, laid out off the UI thread like the
  /// ledger report (#86).
  Future<ExportDocument> exportPdf(PartyId partyId) async {
    final party = await _party(partyId);
    final section = partySection(party, await _history(partyId));
    _ensurePdfTextIsSupported([section]);
    final now = clock.now();
    final generatedAt = pdfDateTime(now);
    final (regular, bold, fallback) = await _loadFonts([section], generatedAt);
    final bytes = await renderer((
      font: regular,
      boldFont: bold,
      fallbackFont: fallback,
      sections: [section],
      generatedAt: generatedAt,
      contents: false,
      l10n: l10n,
    ));
    return ExportDocument(partyHistoryFileName(party.name, now, 'pdf'), bytes);
  }

  /// Every party (ordered by name) with its full history, each starting on a
  /// new page, behind a short contents section (#52). A readable report only:
  /// it is not encrypted and cannot be imported.
  ///
  /// The text is prepared here (dates need the locale), and the PDF is laid
  /// out on a background isolate so a large ledger does not freeze the UI.
  Future<ExportDocument> exportLedgerPdf() async {
    final snapshot = await service.snapshot();
    final sections = ledgerSections(snapshot.parties, snapshot.interactions);
    _ensurePdfTextIsSupported(sections, nameParties: true);
    final generatedAt = pdfDateTime(snapshot.generatedAt);
    final (regular, bold, fallback) = await _loadFonts(sections, generatedAt);
    final bytes = await renderer((
      font: regular,
      boldFont: bold,
      fallbackFont: fallback,
      sections: sections,
      generatedAt: generatedAt,
      contents: true,
      l10n: l10n,
    ));
    return ExportDocument(
      'my-little-crm-report-${exportFileDate(snapshot.generatedAt)}.pdf',
      bytes,
    );
  }

  /// Lays out [job] off the UI thread on native (a background isolate);
  /// inline on the web, which has no isolates (#30). Static so only the job
  /// is sent.
  static Future<Uint8List> renderInBackground(PdfRenderJob job) =>
      compute(_renderJob, job, debugLabel: 'history-pdf');

  static Future<Uint8List> _renderJob(PdfRenderJob job) => renderPdf(
    font: job.font,
    boldFont: job.boldFont,
    fallbackFont: job.fallbackFont,
    sections: job.sections,
    generatedAt: job.generatedAt,
    contents: job.contents,
    l10n: job.l10n,
  );

  /// One section per party, ordered by name; each history oldest first.
  @visibleForTesting
  List<PdfPartySection> ledgerSections(
    List<Party> parties,
    List<Interaction> interactions,
  ) {
    final byParty = <PartyId, List<Interaction>>{};
    for (final item in interactions) {
      (byParty[item.partyId] ??= []).add(item);
    }
    final ordered = parties.toList()
      ..sort((a, b) {
        final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return byName != 0 ? byName : a.name.compareTo(b.name);
      });
    return [
      for (final party in ordered)
        partySection(
          party,
          (byParty[party.id] ?? [])
            ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
        ),
    ];
  }

  /// Most pages one party's history may fill before the export stops with a
  /// [PdfPageLimitException] instead of writing a truncated file.
  static const maxPagesPerParty = 10000;

  /// The regular face for text and the bold face for metadata labels (#59).
  /// Both are Noto Sans 2.008 with the same character map, so the glyph check
  /// below holds for either.
  ///
  /// A report with any Korean in it uses Noto Sans KR instead, with Noto Sans
  /// behind it for the letters that lacks (ř, Greek, Cyrillic). Not the other
  /// way round: pdf places fallback letters one by one, which would break
  /// Korean words across lines anywhere.
  Future<(ByteData, ByteData, ByteData?)> _loadFonts(
    List<PdfPartySection> sections,
    String generatedAt,
  ) async {
    final korean =
        l10n.localeName == 'ko' ||
        _hasKorean(generatedAt) ||
        sections.any((s) => s.text.any(_hasKorean));
    final regular = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    return korean
        ? (
            await rootBundle.load('assets/fonts/NotoSansKR-Regular.ttf'),
            await rootBundle.load('assets/fonts/NotoSansKR-Bold.ttf'),
            regular,
          )
        : (
            regular,
            await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
            null,
          );
  }

  /// The text of one party's history, exactly as the PDF prints it.
  @visibleForTesting
  PdfPartySection partySection(
    Party party,
    List<Interaction> items,
  ) => PdfPartySection(party.name, [
    for (final i in items)
      PdfEntry(
        heading: '${pdfDateTime(i.timestamp)} - ${i.method.labelIn(l10n)}',
        summary: i.summary,
        contact: i.contactName == null
            ? null
            : PdfField(l10n.pdfContact, i.contactName!),
        address: i.contactAddress == null
            ? null
            : PdfField(
                i.method.usesEmailAddress ? l10n.pdfEmail : l10n.pdfPhone,
                i.contactAddress!,
              ),
        references: i.referenceNumbers.isEmpty
            ? null
            : PdfField(l10n.pdfReferences, i.referenceNumbers.join(', ')),
        commitment: i.commitment == null
            ? null
            : PdfField(l10n.pdfCommitment, i.commitment!),
        followUp: i.followUp == null
            ? null
            : PdfField(
                l10n.followUp,
                '${i.followUp!.hasTime ? pdfDateTime(i.followUp!.dueAt) : pdfDate(i.followUp!.dueAt)} (${i.followUp!.status.labelIn(l10n)})',
              ),
        attachments: i.attachments.isEmpty
            ? null
            : PdfField(
                l10n.attachments,
                i.attachments.map((a) => _drawableName(a.name)).join(', '),
              ),
        // Record and Created stay machine-precise (ID, ISO 8601 UTC) so a
        // printed entry can be matched to the JSON export exactly.
        record: PdfField(l10n.pdfRecord, i.id),
        created: PdfField(
          l10n.pdfCreated,
          i.createdAt.toUtc().toIso8601String(),
        ),
      ),
  ]);

  /// Lays out [sections] as a PDF. Pure Dart, so it can run on an isolate.
  ///
  /// With [contents], a contents section comes first and links to each
  /// party. Every party is its own [pw.MultiPage], so it starts on a new page
  /// and [maxPagesPerParty] limits one party's history, not the ledger.
  @visibleForTesting
  static Future<Uint8List> renderPdf({
    required ByteData font,
    required ByteData boldFont,
    ByteData? fallbackFont,
    required List<PdfPartySection> sections,
    required String generatedAt,
    required bool contents,
    int maxPages = maxPagesPerParty,
    AppLocalizations? l10n,
  }) async {
    final document = pw.Document(
      theme: pw.ThemeData.withFont(
        base: pw.Font.ttf(font),
        bold: pw.Font.ttf(boldFont),
        fontFallback: [if (fallbackFont != null) pw.Font.ttf(fallbackFont)],
      ),
    );
    if (contents) {
      document.addPage(
        pw.MultiPage(
          maxPages: maxPages,
          build: (_) => contentsWidgets(sections, generatedAt, l10n),
        ),
      );
    }
    // pdf's own MultiPage.maxPages is only checked in debug builds (inside an
    // assert) and only for one widget, so count each party's pages here.
    int pageCount() => document.document.pdfPageList.pages.length;
    for (final (index, section) in sections.indexed) {
      final before = pageCount();
      try {
        document.addPage(
          pw.MultiPage(
            maxPages: maxPages,
            build: (_) => sectionWidgets(
              section,
              generatedAt,
              anchor: contents ? 'party-$index' : null,
              l10n: l10n,
            ),
          ),
        );
      } on PdfTooBigPageException {
        throw PdfPageLimitException(section.name, maxPages);
      }
      if (pageCount() - before > maxPages) {
        throw PdfPageLimitException(section.name, maxPages);
      }
    }
    return document.save();
  }

  static List<pw.Widget> contentsWidgets(
    List<PdfPartySection> sections,
    String generatedAt, [
    AppLocalizations? l10n,
  ]) {
    final words = l10n ?? englishL10n;
    final total = sections.fold(0, (sum, s) => sum + s.entries.length);
    return [
      pw.Header(level: 0, text: words.pdfReportTitle),
      pw.Paragraph(text: words.pdfGenerated(generatedAt)),
      pw.Paragraph(text: words.pdfNotice),
      pw.Paragraph(
        text:
            '${words.partyCount(sections.length)}, '
            '${words.interactionCount(total)}',
      ),
      pw.Header(level: 1, text: words.pdfContents),
      for (final (index, section) in sections.indexed)
        pw.Link(
          destination: 'party-$index',
          child: pw.Text(
            '${section.name} (${section.entries.length})',
            overflow: pw.TextOverflow.span,
          ),
        ),
    ];
  }

  /// The per-party layout shared by the party and ledger exports.
  static List<pw.Widget> sectionWidgets(
    PdfPartySection section,
    String generatedAt, {
    String? anchor,
    AppLocalizations? l10n,
  }) => [
    // The anchor wraps the whole header: a header with a child instead of
    // text skips the heading style and printed the name at body size.
    anchor == null
        ? pw.Header(level: 0, text: section.name)
        : pw.Anchor(
            name: anchor,
            child: pw.Header(level: 0, text: section.name),
          ),
    pw.Paragraph(text: (l10n ?? englishL10n).pdfGenerated(generatedAt)),
    if (section.entries.isEmpty)
      pw.Paragraph(text: (l10n ?? englishL10n).pdfNoInteractions),
    for (final e in section.entries) ...[
      pw.Header(level: 1, text: e.heading),
      pw.Text(e.summary, overflow: pw.TextOverflow.span),
      for (final field in [
        e.contact,
        e.address,
        e.references,
        e.commitment,
        e.attachments,
      ])
        if (field != null) _metadataLine(field),
      if (e.followUp != null)
        pw.Padding(
          padding: _paragraphGap,
          child: _metadataLine(e.followUp!, paragraph: true),
        ),
      // Record and Created were one two-line paragraph; keep its spacing.
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: _paragraphLineSpacing),
        child: _metadataLine(e.record, paragraph: true),
      ),
      pw.Padding(
        padding: _paragraphGap,
        child: _metadataLine(e.created, paragraph: true),
      ),
    ],
  ];

  // pw.Paragraph's bottom margin and line spacing, for metadata lines that
  // used to be paragraphs.
  static const _paragraphGap = pw.EdgeInsets.only(
    bottom: 5.0 * PdfPageFormat.mm,
  );
  static const _paragraphLineSpacing = 5.0;

  /// One metadata line: the label and its colon in bold, the value regular.
  /// The value may wrap or hold newlines; long lines flow onto the next page.
  static pw.Widget _metadataLine(PdfField field, {bool paragraph = false}) =>
      pw.RichText(
        overflow: pw.TextOverflow.span,
        text: pw.TextSpan(
          style: paragraph
              ? const pw.TextStyle(lineSpacing: _paragraphLineSpacing)
              : null,
          children: [
            pw.TextSpan(
              text: '${field.label}: ',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.TextSpan(text: field.value),
          ],
        ),
      );

  Future<Party> _party(PartyId id) async =>
      await service.parties.get(id) ??
      (throw StateError('Party no longer exists'));
  Future<List<Interaction>> _history(PartyId id) async =>
      (await service.partyHistory(id)).toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

  /// Refuses the export when the bundled font cannot draw some text. With
  /// [nameParties] (the whole ledger), the message names the affected parties
  /// so the user can find the record (#52).
  void _ensurePdfTextIsSupported(
    List<PdfPartySection> sections, {
    bool nameParties = false,
  }) {
    final affected = [
      for (final s in sections)
        if (!s.text.every(_isPdfTextSupported)) s.name,
    ];
    if (affected.isEmpty) return;
    if (!nameParties) throw StateError(unsupportedPdfTextMessage);
    const shown = 3;
    final names = affected.take(shown).map((n) => '"$n"').join(', ');
    final listed = affected.length > shown
        ? l10n.pdfAndMore(names, affected.length - shown)
        : names;
    throw StateError('${l10n.pdfUnsupportedText} ${l10n.pdfAffected(listed)}');
  }

  /// A file name with what the PDF cannot draw (an emoji, say) as "?": the
  /// name of a file is no reason to refuse the whole report.
  static String _drawableName(String name) => String.fromCharCodes([
    for (final c in composeHangul(name).runes)
      _isPdfCodePointSupported(c) ? c : 0x3f,
  ]);

  static bool _isPdfTextSupported(String value) =>
      value.runes.every(_isPdfCodePointSupported);

  static bool _isPdfCodePointSupported(int codePoint) =>
      codePoint == 0x09 ||
      codePoint == 0x0a ||
      _inRanges(_pdfSupportedCodePointRanges, codePoint) ||
      _inRanges(_koreanCodePointRanges, codePoint);

  static bool _hasKorean(String value) =>
      value.runes.any((c) => _inRanges(_koreanCodePointRanges, c));

  static bool _inRanges(List<(int, int)> ranges, int codePoint) =>
      ranges.any((range) => codePoint >= range.$1 && codePoint <= range.$2);

  /// Joins Korean written as separate letters (ㅎ + ㅏ + ㄴ) into syllables
  /// (한), by Unicode's rule. macOS can hand over file names that way, and the
  /// PDF font has only whole syllables.
  @visibleForTesting
  static String composeHangul(String value) {
    final out = <int>[];
    for (final c in value.runes) {
      final last = out.isEmpty ? 0 : out.last;
      if (c >= 0x1161 && c <= 0x1175 && last >= 0x1100 && last <= 0x1112) {
        out.last = 0xac00 + ((last - 0x1100) * 21 + c - 0x1161) * 28;
      } else if (c >= 0x11a8 &&
          c <= 0x11c2 &&
          last >= 0xac00 &&
          last <= 0xd7a3 &&
          (last - 0xac00) % 28 == 0) {
        out.last = last + c - 0x11a7;
      } else {
        out.add(c);
      }
    }
    return String.fromCharCodes(out);
  }

  Future<bool> save(ExportDocument document) async =>
      await FilePicker.saveFile(
        dialogTitle: l10n.saveHistory,
        fileName: document.name,
        bytes: document.bytes,
        mimeType: document.name.endsWith('.pdf')
            ? 'application/pdf'
            : 'application/json',
      ) !=
      null;
}

/// One party's history as the PDF prints it.
class PdfPartySection {
  const PdfPartySection(this.name, this.entries);
  final String name;
  final List<PdfEntry> entries;

  /// Every string drawn for this party, for the glyph check.
  Iterable<String> get text sync* {
    yield name;
    for (final e in entries) {
      yield* e.lines;
    }
  }
}

/// A metadata line of a PDF entry: a known label (bold) and its value
/// (regular). Labels come from the code, never from splitting user text.
class PdfField {
  const PdfField(this.label, this.value);
  final String label, value;

  /// The line as printed, e.g. `Record: 9a86...`.
  String get text => '$label: $value';
}

/// One interaction as the PDF prints it; optional fields are null when absent.
class PdfEntry {
  const PdfEntry({
    required this.heading,
    required this.summary,
    required this.record,
    required this.created,
    this.contact,
    this.address,
    this.references,
    this.commitment,
    this.followUp,
    this.attachments,
  });
  final String heading, summary;
  final PdfField record, created;
  final PdfField? contact,
      address,
      references,
      commitment,
      followUp,
      attachments;

  /// Every metadata field present, in printed order.
  List<PdfField> get fields => [
    ?contact,
    ?address,
    ?references,
    ?commitment,
    ?attachments,
    ?followUp,
    record,
    created,
  ];

  /// Every line of text printed for this entry, in order.
  List<String> get lines => [heading, summary, for (final f in fields) f.text];
}

/// One party's history needs more than [maxPages] pages, so the export
/// stopped rather than write a truncated file.
class PdfPageLimitException implements Exception {
  const PdfPageLimitException(this.partyName, this.maxPages);
  final String partyName;
  final int maxPages;

  String get message =>
      'The history of "$partyName" needs more than $maxPages PDF pages, so '
      'no file was saved. Choose JSON instead.';

  @override
  String toString() => message;
}
