import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/l10n.dart';

import '../../core/date_format.dart';
import '../../domain/crm_service.dart';
import '../../domain/ledger.dart';
import 'export_file_names.dart';
import 'export_progress.dart';
import 'history_export_service.dart';
import '../../core/log.dart';

/// "Export everything" and its matching import (#37): a stopgap for moving to
/// a new device until encrypted backup arrives.
class LedgerTransfer {
  const LedgerTransfer(this.service);
  final CrmService service;

  Future<ExportedLedger> build() async {
    final snapshot = await service.snapshot();
    return ExportedLedger(
      'my-little-crm-export-${exportFileDate(snapshot.generatedAt)}.json',
      Uint8List.fromList(utf8.encode(snapshot.toJson())),
      parties: snapshot.parties.length,
      interactions: snapshot.interactions.length,
    );
  }

  Future<void> exportEverything(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_open_outlined),
        title: Text(l10n.exportTitle),
        content: Text('${l10n.exportNotice}\n\n${l10n.exportNoAttachments}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.exportAction),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await build();
      final saved = await FilePicker.saveFile(
        dialogTitle: l10n.saveExport,
        fileName: file.name,
        bytes: file.bytes,
        mimeType: 'application/json',
      );
      if (saved != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              l10n.exported(
                l10n.partyCount(file.parties),
                l10n.interactionCount(file.interactions),
              ),
            ),
          ),
        );
      }
    } catch (error, stackTrace) {
      logError('ledger_transfer: exportEverything failed', error, stackTrace);
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed)));
    }
  }

  /// "Export everything" as a readable PDF report (#52). It is not encrypted
  /// and cannot be imported; only the JSON export can.
  Future<void> exportEverythingPdf(BuildContext context) async {
    final l10n = context.l10n;
    final exporter = HistoryExportService(
      service,
      clock: service.clock,
      dateFormat: AppDateFormat.of(context),
      l10n: l10n,
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.picture_as_pdf_outlined),
        title: Text(l10n.exportPdfTitle),
        content: Text(l10n.pdfNotice),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.exportPdfAction),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    ExportDocument? file;
    try {
      // A large ledger takes a while; the layout runs off the UI thread.
      file = await withExportProgress(
        context,
        l10n.creatingPdfReport,
        exporter.exportLedgerPdf,
      );
    } on StateError catch (error) {
      say(error.message);
    } on PdfPageLimitException catch (error) {
      say(l10n.pdfTooLong(error.partyName, error.maxPages));
    } catch (error, stackTrace) {
      logError(
        'ledger_transfer: creating the ledger PDF failed',
        error,
        stackTrace,
      );
      say(l10n.createPdfFailed);
    }
    if (file == null) return;
    try {
      final saved = await FilePicker.saveFile(
        dialogTitle: l10n.savePdfReport,
        fileName: file.name,
        bytes: file.bytes,
        mimeType: 'application/pdf',
      );
      if (saved != null) {
        say(l10n.savedPdfReport);
      }
    } catch (error, stackTrace) {
      logError(
        'ledger_transfer: saving the ledger PDF failed',
        error,
        stackTrace,
      );
      say(l10n.savePdfFailed);
    }
  }

  Future<void> importExport(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      if ((await service.parties.list()).isNotEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.ledgerNotEmpty)));
        return;
      }
      final picked = await FilePicker.pickFile(
        dialogTitle: l10n.chooseExport,
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!context.mounted) return;
      await importBytes(context, bytes);
    } catch (error, stackTrace) {
      logError('ledger_transfer: importExport failed', error, stackTrace);
      messenger.showSnackBar(SnackBar(content: Text(l10n.importFailed)));
    }
  }

  /// Validates [bytes] as an export, asks for confirmation and imports it.
  /// A file that fails validation is refused with its specific reason before
  /// the confirmation, and nothing is written (#63).
  Future<void> importBytes(BuildContext context, List<int> bytes) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    try {
      final String source;
      try {
        source = utf8.decode(bytes);
      } on FormatException {
        throw const FormatException('This file is not valid JSON.');
      }
      final ledger = LedgerSnapshot.fromJson(source);
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.importTitle),
          content: Text(
            l10n.importBody(
              l10n.partyCount(ledger.parties.length),
              l10n.interactionCount(ledger.interactions.length),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.importAction),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await service.importLedger(ledger);
      // Count what was stored rather than what the file claimed.
      final parties = (await service.parties.list()).length;
      final interactions = await service.interactions.count();
      say(
        l10n.imported(
          l10n.partyCount(parties),
          l10n.interactionCount(interactions),
        ),
      );
    } on FormatException catch (error) {
      say(localizedMessage(l10n, error.message));
    } on StateError catch (error) {
      say(
        error.message == CrmService.ledgerNotEmptyMessage
            ? l10n.ledgerNotEmpty
            : l10n.importFailed,
      );
    } catch (error, stackTrace) {
      logError('ledger_transfer: importBytes failed', error, stackTrace);
      say(l10n.importFailed);
    }
  }
}

class ExportedLedger {
  const ExportedLedger(
    this.name,
    this.bytes, {
    required this.parties,
    required this.interactions,
  });
  final String name;
  final Uint8List bytes;
  final int parties;
  final int interactions;
}
