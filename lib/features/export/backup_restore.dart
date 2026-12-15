import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/date_format.dart';
import '../../core/log.dart';
import '../../domain/backup_format.dart';
import '../../domain/crm_service.dart';
import '../../domain/ledger_backup.dart';

/// "Back up…" and "Restore from backup…" (#44): the whole ledger as one
/// unencrypted `.crmbackup` file. Native only; the demo says so.
class BackupRestore {
  const BackupRestore(this.service);
  final CrmService service;

  static const notEncryptedNotice =
      'The backup holds your whole ledger. It is NOT encrypted: anyone who '
      'can open the file can read your records. Keep it somewhere you trust.';

  Future<void> backUp(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    if (service.backup == null) return say(backupUnavailableMessage);
    final ok = await _confirm(
      context,
      icon: Icons.lock_open_outlined,
      title: 'Back up everything?',
      body: notEncryptedNotice,
      action: 'Create unencrypted backup',
    );
    if (ok != true || !context.mounted) return;
    try {
      final bytes = await _withProgress(
        context,
        'Creating backup…',
        service.createBackup,
      );
      final day = service.clock.now().toUtc().toIso8601String().substring(
        0,
        10,
      );
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Save backup',
        fileName: 'my-little-crm-$day.${BackupManifest.fileExtension}',
        bytes: bytes,
        mimeType: 'application/zip',
      );
      if (saved != null) say('Backup saved (not encrypted)');
    } catch (error, stackTrace) {
      logError('backup_restore: backUp failed', error, stackTrace);
      say('Could not create the backup. Please try again.');
    }
  }

  Future<void> restore(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (service.backup == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text(backupUnavailableMessage)),
      );
      return;
    }
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Choose a My Little CRM backup',
        type: FileType.custom,
        allowedExtensions: const [BackupManifest.fileExtension],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!context.mounted) return;
      await restoreBytes(context, bytes);
    } catch (error, stackTrace) {
      logError('backup_restore: restore failed', error, stackTrace);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not restore. Please try again.')),
      );
    }
  }

  /// Checks [bytes], shows what the backup holds, and after confirmation
  /// replaces the ledger with it. A refused file changes nothing.
  Future<void> restoreBytes(BuildContext context, List<int> bytes) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    final BackupManifest manifest;
    try {
      manifest = service.inspectBackup(bytes);
    } on BackupFormatException catch (error) {
      return say(error.message);
    }
    if (!context.mounted) return;
    final dates = AppDateFormat.of(context);
    final ok = await _confirm(
      context,
      icon: Icons.settings_backup_restore,
      title: 'Restore this backup?',
      body:
          'Backup from ${dates.fullDateTime(manifest.createdAt.toLocal())}: '
          '${manifest.parties} parties and ${manifest.interactions} '
          'interactions.\n\nIt replaces everything in this ledger. The '
          'current ledger is kept as a copy beside it first.',
      action: 'Replace and restore',
    );
    if (ok != true || !context.mounted) return;
    try {
      await _withProgress(
        context,
        'Checking and restoring…',
        () => service.restoreBackup(bytes),
      );
      say(
        'Restored ${manifest.parties} parties and '
        '${manifest.interactions} interactions',
      );
    } on BackupFormatException catch (error) {
      say(error.message);
    } on FormatException catch (error) {
      say('Not restored: ${error.message}');
    } catch (error, stackTrace) {
      logError('backup_restore: restoreBytes failed', error, stackTrace);
      say('Could not restore. Your ledger was not changed.');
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
          child: const Text('Cancel'),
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
