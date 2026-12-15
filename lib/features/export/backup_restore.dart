import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/l10n.dart';

import '../../core/date_format.dart';
import '../../core/log.dart';
import '../../domain/backup_format.dart';
import '../../domain/crm_service.dart';

/// "Back up…" and "Restore from backup…" (#44): the whole ledger as one
/// unencrypted `.crmbackup` file. Native only; the demo says so.
class BackupRestore {
  const BackupRestore(this.service);
  final CrmService service;

  Future<void> backUp(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    if (service.backup == null) return say(l10n.backupUnavailable);
    final ok = await _confirm(
      context,
      icon: Icons.lock_open_outlined,
      title: l10n.backupTitle,
      body: l10n.backupNotice,
      action: l10n.backupAction,
    );
    if (ok != true || !context.mounted) return;
    try {
      final bytes = await _withProgress(
        context,
        l10n.creatingBackup,
        service.createBackup,
      );
      final day = service.clock.now().toUtc().toIso8601String().substring(
        0,
        10,
      );
      final saved = await FilePicker.saveFile(
        dialogTitle: l10n.saveBackup,
        fileName: 'my-little-crm-$day.${BackupManifest.fileExtension}',
        bytes: bytes,
        mimeType: 'application/zip',
      );
      if (saved != null) say(l10n.backupSaved);
    } catch (error, stackTrace) {
      logError('backup_restore: backUp failed', error, stackTrace);
      say(l10n.backupFailed);
    }
  }

  Future<void> restore(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (service.backup == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupUnavailable)));
      return;
    }
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: l10n.chooseBackup,
        type: FileType.custom,
        allowedExtensions: const [BackupManifest.fileExtension],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!context.mounted) return;
      await restoreBytes(context, bytes);
    } catch (error, stackTrace) {
      logError('backup_restore: restore failed', error, stackTrace);
      messenger.showSnackBar(SnackBar(content: Text(l10n.restoreFailed)));
    }
  }

  /// Checks [bytes], shows what the backup holds, and after confirmation
  /// replaces the ledger with it. A refused file changes nothing.
  Future<void> restoreBytes(BuildContext context, List<int> bytes) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    final BackupManifest manifest;
    try {
      manifest = service.inspectBackup(bytes);
    } on BackupFormatException catch (error) {
      return say(localizedMessage(l10n, error.message));
    }
    if (!context.mounted) return;
    final dates = AppDateFormat.of(context);
    final ok = await _confirm(
      context,
      icon: Icons.settings_backup_restore,
      title: l10n.restoreTitle,
      body: l10n.restoreBody(
        dates.fullDateTime(manifest.createdAt.toLocal()),
        l10n.partyCount(manifest.parties),
        l10n.interactionCount(manifest.interactions),
      ),
      action: l10n.restoreAction,
    );
    if (ok != true || !context.mounted) return;
    try {
      await _withProgress(
        context,
        l10n.restoring,
        () => service.restoreBackup(bytes),
      );
      say(
        l10n.restored(
          l10n.partyCount(manifest.parties),
          l10n.interactionCount(manifest.interactions),
        ),
      );
    } on BackupFormatException catch (error) {
      say(localizedMessage(l10n, error.message));
    } on FormatException catch (error) {
      say(l10n.notRestored(localizedMessage(l10n, error.message)));
    } catch (error, stackTrace) {
      logError('backup_restore: restoreBytes failed', error, stackTrace);
      say(l10n.restoreUnchanged);
    }
  }

  static Future<bool?> _confirm(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
    required String action,
  }) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(icon),
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );

  static Future<T> _withProgress<T>(
    BuildContext context,
    String label,
    Future<T> Function() work,
  ) async {
    final navigator = Navigator.of(context);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 24),
                Expanded(child: Text(label)),
              ],
            ),
          ),
        ),
      ),
    );
    try {
      return await work();
    } finally {
      navigator.pop();
    }
  }
}
