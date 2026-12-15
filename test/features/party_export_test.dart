// One-party export: shared JSON shape, service clock, background PDF render
// with progress, and readable labels in both PDFs (#86, #85).
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/date_format.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/ledger.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/export/export_file_names.dart';
import 'package:my_little_crm/features/export/export_progress.dart';
import 'package:my_little_crm/features/export/history_export_service.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:pdf/widgets.dart' as pw;

final _now = DateTime.utc(2026, 11, 16, 2, 15);

Interaction _timed(PartyId partyId) => Interaction(
  id: 'timed',
  partyId: partyId,
  summary: 'Agreed a call back at a set time',
  timestamp: DateTime.utc(2026, 11, 10, 3, 45),
  createdAt: DateTime.utc(2026, 11, 10, 3, 46),
  method: CommunicationMethod.sms,
  contactName: 'Priya',
  referenceNumbers: ['BS-1', 'BS-2'],
  commitment: 'Call back with the quote',
  followUp: FollowUp(dueAt: DateTime.utc(2026, 11, 20, 4, 30), hasTime: true),
);

Interaction _dayOnly(PartyId partyId) => Interaction(
  id: 'day-only',
  partyId: partyId,
  summary: 'Letter about the renewal',
  timestamp: DateTime.utc(2026, 11, 11, 23),
  createdAt: DateTime.utc(2026, 11, 11, 23),
  method: CommunicationMethod.letter,
  followUp: FollowUp(
    dueAt: DateTime(2026, 11, 25).toUtc(),
    status: FollowUpStatus.completed,
  ),
);

Interaction _plain(PartyId partyId) => Interaction(
  id: 'plain',
  partyId: partyId,
  summary: 'Quick email',
  timestamp: DateTime.utc(2026, 11, 12),
  createdAt: DateTime.utc(2026, 11, 12),
  method: CommunicationMethod.email,
);

Future<(CrmService, Party)> _service() async {
  final service = CrmService.inMemory(clock: FixedClock(_now));
  final party = await service.parties.findOrCreate('BrightSure Insurance');
  for (final item in [_timed(party.id), _dayOnly(party.id), _plain(party.id)]) {
    await service.interactions.save(item);
  }
  return (service, party);
}

/// Records what the app asks the save dialog to write.
class _FakeFilePicker extends FilePickerPlatform {
  final saved = Completer<({String fileName, Uint8List bytes})>();

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    saved.complete((fileName: fileName, bytes: bytes));
    return Uri.file('/tmp/$fileName');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('per-party JSON (#86)', () {
    test('writes each interaction exactly like Export everything', () async {
      final (service, party) = await _service();
      final json = jsonDecode(
        (await HistoryExportService(service).exportJson(party.id)).content,
      ) as Map<String, Object?>;

      expect(json['format'], 'my-little-crm-party-history');
      expect(json['format'], isNot(LedgerSnapshot.format));
      expect(json['formatVersion'], 1);
      // Kept from the first version of this file for existing readers.
      expect(json['schemaVersion'], 1);
      expect(json['encrypted'], false);
      expect(json['party'], {'id': party.id, 'name': 'BrightSure Insurance'});
      final history = await service.partyHistory(party.id)
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      expect(json['interactions'], [
        for (final i in history) LedgerSnapshot.interactionToJson(i),
      ]);
    });

    test('follow-up times and every field round-trip', () async {
      final (service, party) = await _service();
      final json = jsonDecode(
        (await HistoryExportService(service).exportJson(party.id)).content,
      ) as Map<String, Object?>;
      final read = {
        for (final raw in json['interactions']! as List<Object?>)
          if (LedgerSnapshot.interactionFromJson(raw! as Map<String, Object?>)
              case final i)
            i.id: i,
      };

      for (final original in [
        _timed(party.id),
        _dayOnly(party.id),
        _plain(party.id),
      ]) {
        final copy = read[original.id]!;
        expect(copy.partyId, original.partyId);
        expect(copy.summary, original.summary);
        expect(copy.timestamp, original.timestamp);
        expect(copy.createdAt, original.createdAt);
        expect(copy.method, original.method);
        expect(copy.contactName, original.contactName);
        expect(copy.referenceNumbers, original.referenceNumbers);
        expect(copy.commitment, original.commitment);
        expect(copy.followUp?.dueAt, original.followUp?.dueAt.toUtc());
        expect(copy.followUp?.hasTime, original.followUp?.hasTime);
        expect(copy.followUp?.status, original.followUp?.status);
      }
      expect(read['timed']!.followUp!.hasTime, isTrue);
      expect(read['day-only']!.followUp!.hasTime, isFalse);
      // Stored enum names, never display labels.
      final raw = (json['interactions']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(raw.map((i) => i['method']), ['sms', 'letter', 'email']);
      expect((raw[1]['followUp']! as Map)['status'], 'completed');
    });
  });

  group('clock (#86)', () {
    test('uses the service clock when none is given', () async {
      final (service, party) = await _service();
      final exporter = HistoryExportService(service);
      expect(exporter.clock, same(service.clock));
      final json = jsonDecode((await exporter.exportJson(party.id)).content);
      expect(json['generatedAt'], '2026-11-16T02:15:00.000Z');
    });

    test('an explicit clock wins', () async {
      final (service, party) = await _service();
      final exporter = HistoryExportService(
        service,
        clock: FixedClock(DateTime(2027, 1, 2, 12).toUtc()),
      );
      final document = await exporter.exportJson(party.id);
      expect(jsonDecode(document.content)['generatedAt'], startsWith('2027-'));
      expect(document.name, 'brightsure-insurance-history-2027-01-02.json');
    });

    testWidgets('the party screen exports with the service clock', (
      tester,
    ) async {
      final (service, party) = await _service();
      final picker = _FakeFilePicker();
      final previous = FilePickerPlatform.instance;
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = previous);

      await tester.pumpWidget(
        MaterialApp(
          home: PartyHistoryScreen(service: service, party: party),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Export history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export JSON'));
      await tester.pumpAndSettle();

      final saved = await picker.saved.future;
      expect(
        saved.fileName,
        partyHistoryFileName('BrightSure Insurance', _now, 'json'),
      );
      expect(
        jsonDecode(utf8.decode(saved.bytes))['generatedAt'],
        '2026-11-16T02:15:00.000Z',
      );
      expect(find.text('History exported'), findsOneWidget);
    });
  });

  group('PDF rendering off the UI thread (#86)', () {
    test('both exports go through the background renderer', () async {
      final (service, party) = await _service();
      final jobs = <PdfRenderJob>[];
      final exporter = HistoryExportService(
        service,
        renderer: (job) async {
          jobs.add(job);
          return Uint8List.fromList([1, 2, 3]);
        },
      );

      final partyPdf = await exporter.exportPdf(party.id);
      await exporter.exportLedgerPdf();

      expect(partyPdf.bytes, [1, 2, 3]);
      expect(jobs.map((j) => j.contents), [false, true]);
      expect(jobs.first.sections.single.name, 'BrightSure Insurance');
      expect(jobs.first.generatedAt, exporter.pdfDateTime(_now));
      expect(jobs.last.generatedAt, exporter.pdfDateTime(_now));
    });

    test('the default renderer is the background one', () async {
      final (service, party) = await _service();
      final exporter = HistoryExportService(service);
      expect(exporter.renderer, HistoryExportService.renderInBackground);
      final pdf = await exporter.exportPdf(party.id);
      expect(ascii.decode(pdf.bytes.take(5).toList()), '%PDF-');
    });

    testWidgets('a progress dialog shows until the work finishes', (
      tester,
    ) async {
      final work = Completer<String>();
      late Future<String> result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => result = withExportProgress(
                context,
                'Creating PDF…',
                () => work.future,
              ),
              child: const Text('Go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(find.text('Creating PDF…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // It cannot be dismissed by tapping outside.
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      expect(find.text('Creating PDF…'), findsOneWidget);

      work.complete('done');
      await tester.pumpAndSettle();
      expect(await result, 'done');
      expect(find.text('Creating PDF…'), findsNothing);
      expect(find.text('Go'), findsOneWidget);
    });

    testWidgets('the progress dialog also closes on failure', (tester) async {
      final work = Completer<void>();
      late Future<void> result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => result = withExportProgress(
                context,
                'Creating PDF…',
                () => work.future,
              ),
              child: const Text('Go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pump();
      work.completeError(StateError('boom'));
      await expectLater(result, throwsStateError);
      await tester.pumpAndSettle();
      expect(find.text('Creating PDF…'), findsNothing);
    });

    testWidgets('the party screen shows progress while the PDF renders', (
      tester,
    ) async {
      final (service, party) = await _service();
      final picker = _FakeFilePicker();
      final previous = FilePickerPlatform.instance;
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = previous);

      await tester.pumpWidget(
        MaterialApp(
          home: PartyHistoryScreen(service: service, party: party),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Export history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export PDF'));
      await tester.pump();
      expect(find.text('Creating PDF…'), findsOneWidget);

      // The real background render needs real time between frames.
      for (var i = 0; i < 300 && !picker.saved.isCompleted; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      final saved = await picker.saved.future;
      await tester.pumpAndSettle();
      expect(
        saved.fileName,
        partyHistoryFileName('BrightSure Insurance', _now, 'pdf'),
      );
      expect(ascii.decode(saved.bytes.take(5).toList()), '%PDF-');
      expect(find.text('Creating PDF…'), findsNothing);
      expect(find.text('History exported'), findsOneWidget);
    });
  });

  group('readable PDF text (#85)', () {
    test('headings and follow-ups use labels and local dates', () async {
      final (service, party) = await _service();
      final exporter = HistoryExportService(
        service,
        dateFormat: AppDateFormat(
          locale: 'en_AU',
          use24HourFormat: true,
          now: _now,
        ),
      );
      final section = exporter.partySection(
        party,
        await service.partyHistory(party.id)
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
      );
      final [timed, dayOnly, plain] = section.entries;

      expect(
        timed.heading,
        '${exporter.pdfDateTime(DateTime.utc(2026, 11, 10, 3, 45))} - SMS',
      );
      expect(dayOnly.heading, endsWith(' - Letter'));
      expect(plain.heading, endsWith(' - Email'));
      expect(
        timed.followUp!.value,
        '${exporter.pdfDateTime(DateTime.utc(2026, 11, 20, 4, 30))} (Open)',
      );
      expect(
        dayOnly.followUp!.value,
        '${exporter.pdfDate(DateTime(2026, 11, 25))} (Completed)',
      );
      final text = section.text.join('\n');
      expect(text, isNot(contains(' - sms')));
      expect(text, isNot(contains('(open)')));
      expect(text, isNot(contains('(completed)')));
      // Record and Created stay machine-precise.
      expect(timed.created.value, '2026-11-10T03:46:00.000Z');
      expect(timed.record.value, 'timed');
    });

    test('without a date format the PDF still shows readable dates', () async {
      final (service, party) = await _service();
      final exporter = HistoryExportService(service);
      final section = exporter.partySection(
        party,
        await service.partyHistory(party.id),
      );
      for (final entry in section.entries) {
        expect(
          entry.heading,
          isNot(contains(RegExp(r'\d{4}-\d\d-\d\dT'))),
          reason: entry.heading,
        );
        expect(entry.heading, contains('2026'));
      }
      expect(exporter.pdfDateTime(_now), contains('2026'));
      expect(exporter.pdfDateTime(_now), isNot(contains('.000Z')));
    });

    test('the ledger PDF uses the same labels', () async {
      final (service, _) = await _service();
      final exporter = HistoryExportService(service);
      final snapshot = await service.snapshot();
      final text = exporter
          .ledgerSections(snapshot.parties, snapshot.interactions)
          .expand((s) => s.text)
          .join('\n');
      expect(text, contains(' - SMS'));
      expect(text, contains(' - Letter'));
      expect(text, contains('(Completed)'));
      expect(text, contains('(Open)'));
    });

    test('ledger party names use the heading style (#86 comment)', () {
      const section = PdfPartySection('BrightSure', []);
      final anchored = HistoryExportService.sectionWidgets(
        section,
        'now',
        anchor: 'party-0',
      ).first;
      final plain = HistoryExportService.sectionWidgets(section, 'now').first;

      expect(anchored, isA<pw.Anchor>());
      final header = (anchored as pw.Anchor).child! as pw.Header;
      expect(header.level, 0);
      expect(header.text, 'BrightSure');
      // A header with a child instead of text skips the heading style.
      expect(header.child, isNull);
      expect((plain as pw.Header).text, 'BrightSure');
      expect(plain.child, isNull);
    });
  });
}
