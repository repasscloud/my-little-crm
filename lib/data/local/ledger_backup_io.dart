import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/app_version.dart';
import '../../core/clock.dart';
import '../../core/log.dart';
import '../../domain/backup_format.dart';
import '../../domain/ledger.dart';
import '../../domain/ledger_backup.dart';
import '../../domain/models.dart';
import 'app_database.dart';
import 'database_opener_io.dart';

/// Backup and restore for a file database, or null for an in-memory one
/// (the demo), which has nothing to back up.
LedgerBackup? localLedgerBackup(
  AppDatabase database, {
  Clock clock = const SystemClock(),
}) => database.filePath == null
    ? null
    : LocalLedgerBackup(database, clock: clock);

/// How many `crm.sqlite.pre-restore-*.bak` copies are kept.
const keptRestoreBackups = 3;

class LocalLedgerBackup implements LedgerBackup {
  LocalLedgerBackup(this._database, {this.clock = const SystemClock()});
  final AppDatabase _database;
  final Clock clock;

  /// Test-only failure injection, called with `swapped` after the restored
  /// file has been moved into place and before it is reopened.
  @visibleForTesting
  void Function(String point)? debugFailpoint;

  String get _livePath =>
      _database.filePath ?? (throw UnsupportedError(backupUnavailableMessage));

  @override
  Future<Uint8List> create() async {
    final folder = await Directory.systemTemp.createTemp('crm-backup-');
    try {
      final snapshot = '${folder.path}/${BackupManifest.databaseName}';
      await _database.snapshotInto(snapshot);
      // Count from the snapshot itself, so the manifest matches the file.
      final copy = await AppDatabase.open(
        path: snapshot,
        useFfi: _database.useFfi,
        upgradeBackup: false,
      );
      final int parties;
      final int interactions;
      try {
        // Files of deleted records wait here for an undo or the next start;
        // leave them, and every trace of them, out of the backup.
        if (await copy.purgeAttachmentContents() > 0) await copy.compact();
        final (p, i) = await copy.snapshot();
        parties = p.length;
        interactions = i.length;
      } finally {
        await copy.close();
      }
      final bytes = await File(snapshot).readAsBytes();
      return encodeBackup(
        bytes,
        BackupManifest(
          schemaVersion: AppDatabase.schemaVersion,
          appVersion: appVersion,
          createdAt: clock.now(),
          parties: parties,
          interactions: interactions,
          sha256: sha256Hex(bytes),
        ),
      );
    } finally {
      await folder.delete(recursive: true);
    }
  }

  @override
  BackupManifest inspect(List<int> bytes) =>
      decodeBackup(bytes, currentSchema: AppDatabase.schemaVersion).manifest;

  @override
  Future<void> restore(List<int> bytes) async {
    final live = _livePath;
    final decoded = decodeBackup(
      bytes,
      currentSchema: AppDatabase.schemaVersion,
    );
    // The candidate sits beside the live file so the final move is a rename
    // on one file system.
    final candidate = '$live.restore-candidate';
    _deleteWithSidecars(candidate);
    try {
      await File(candidate).writeAsBytes(decoded.database, flush: true);
      await _validate(candidate, decoded.manifest);

      // Keep the current ledger, as one self-contained file.
      final kept = _keptPath(live);
      await _database.snapshotInto(kept);
      try {
        await _database.replaceFile(() async {
          _deleteSidecars(live);
          File(candidate).renameSync(live);
          debugFailpoint?.call('swapped');
        });
      } catch (error, stackTrace) {
        logError(
          'Restore failed after the swap; rolling back',
          error,
          stackTrace,
        );
        await _database.replaceFile(() async {
          _deleteSidecars(live);
          final back = '$live.rollback';
          File(kept).copySync(back);
          File(back).renameSync(live);
        });
        rethrow;
      }
      _pruneKept(live);
    } finally {
      _deleteWithSidecars(candidate);
    }
  }

  /// Opens the candidate in its temporary place, upgrading an older schema
  /// there, and runs every check before anything live is touched.
  Future<void> _validate(String candidate, BackupManifest manifest) async {
    final int version;
    try {
      version = await readSchemaVersion(candidate, useFfi: _database.useFfi);
    } on Object catch (error, stackTrace) {
      logError('Restore: the backup could not be read', error, stackTrace);
      throw const BackupFormatException(
        'This backup file is incomplete or damaged.',
      );
    }
    if (version != manifest.schemaVersion ||
        version < 1 ||
        version > AppDatabase.schemaVersion) {
      throw const BackupFormatException(
        'This backup file is incomplete or damaged.',
      );
    }
    // A backup made where SQLite has FTS5 restored where it has only FTS4:
    // rebuild the derived search table, in the candidate only. The reverse
    // (FTS4 into an FTS5 build) loads as it is.
    try {
      await AppDatabase.rebuildUnloadableSearch(
        candidate,
        useFfi: _database.useFfi,
      );
    } on Object catch (error, stackTrace) {
      logError(
        'Restore: the search index could not be rebuilt',
        error,
        stackTrace,
      );
      throw const BackupFormatException(
        'This backup file is incomplete or damaged.',
      );
    }
    final AppDatabase opened;
    try {
      opened = await AppDatabase.open(
        path: candidate,
        useFfi: _database.useFfi,
        upgradeBackup: false,
      );
    } on Object catch (error, stackTrace) {
      logError('Restore: the backup could not be opened', error, stackTrace);
      throw const BackupFormatException(
        'This backup file is incomplete or damaged.',
      );
    }
    try {
      try {
        await opened.checkIntegrity();
        await opened.checkSchema();
        await opened.checkAttachments();
        await opened.checkWritable();
      } on Object catch (error, stackTrace) {
        logError('Restore: the database is not usable', error, stackTrace);
        throw const BackupFormatException(
          'This backup file is incomplete or damaged.',
        );
      }
      final List<Party> parties;
      final List<Interaction> interactions;
      try {
        (parties, interactions) = await opened.snapshot();
      } on Object catch (error, stackTrace) {
        logError('Restore: the backup holds no ledger', error, stackTrace);
        throw const BackupFormatException(
          'This file is not a My Little CRM backup.',
        );
      }
      // The same checks as importing an export (#63).
      validateLedger(parties: parties, interactions: interactions);
      if (parties.length != manifest.parties ||
          interactions.length != manifest.interactions) {
        throw const BackupFormatException(
          'This backup file is incomplete or damaged.',
        );
      }
    } finally {
      await opened.close();
    }
  }

  String _keptPath(String live) {
    final stamp = clock
        .now()
        .toUtc()
        .toIso8601String()
        .replaceAll(RegExp(r'[-:.]'), '')
        .substring(0, 18);
    var path = '$live.pre-restore-${stamp}Z.bak';
    for (var n = 2; File(path).existsSync(); n++) {
      path = '$live.pre-restore-${stamp}Z-$n.bak';
    }
    return path;
  }

  void _pruneKept(String live) {
    final file = File(live);
    final prefix = '${file.uri.pathSegments.last}.pre-restore-';
    final kept =
        [
          for (final entry in file.parent.listSync())
            if (entry is File &&
                entry.uri.pathSegments.last.startsWith(prefix) &&
                entry.path.endsWith('.bak'))
              entry,
        ]..sort(
          (a, b) => b.uri.pathSegments.last.compareTo(a.uri.pathSegments.last),
        );
    for (final old in kept.skip(keptRestoreBackups)) {
      old.deleteSync();
    }
  }

  static void _deleteSidecars(String path) {
    for (final suffix in ['-wal', '-shm', '-journal']) {
      final file = File('$path$suffix');
      if (file.existsSync()) file.deleteSync();
    }
  }

  static void _deleteWithSidecars(String path) {
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
    _deleteSidecars(path);
  }
}
