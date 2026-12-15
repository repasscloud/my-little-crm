import 'dart:typed_data';

import 'backup_format.dart';

/// Whole-ledger backup and restore (#44): an unencrypted `.crmbackup` file
/// holding a consistent SQLite snapshot and a manifest. Native file databases
/// only; the web build and the demo have none.
abstract interface class LedgerBackup {
  /// A complete backup file of the live ledger.
  Future<Uint8List> create();

  /// The manifest of [bytes], after checking the file's structure, format and
  /// schema versions and checksum. Throws [BackupFormatException].
  BackupManifest inspect(List<int> bytes);

  /// Checks [bytes] completely (format, checksum, versions, SQLite integrity
  /// and ledger validation) in a temporary file, and only then replaces the
  /// live ledger with it, keeping the previous ledger as a backup file. On
  /// any failure the live ledger is left (or put back) as it was.
  ///
  /// Throws a `BackupFormatException` or `FormatException` with a message
  /// that can be shown when the file is refused.
  Future<void> restore(List<int> bytes);
}

/// Shown instead of backup and restore in the demo and on the web.
const backupUnavailableMessage =
    'Backup and restore are not available in the demo.';
