// Native (dart:io) database opening. The web counterpart is
// database_opener_web.dart; app_database.dart picks one by conditional import
// so the web build never sees dart:io, dart:ffi or the sqflite plugin (#30).
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as native;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Where the live database lives: the app's private, persistent Application
/// Support directory, resolved by path_provider at run time (#54):
///
/// - macOS (sandboxed): `~/Library/Containers/<bundle id>/Data/Library/`
///   `Application Support/<bundle id>/`
/// - iOS: `<app container>/Library/Application Support/`
/// - Android: `/data/data/<applicationId>/files/`
/// - Windows: `%APPDATA%\<CompanyName>\<ProductName>\`
/// - Linux: `$XDG_DATA_HOME` (`~/.local/share`)`/<APPLICATION_ID>/`
///
/// Never inside the app bundle, so it survives updates and reinstalls of
/// new release builds. User-chosen locations are only for exports.
Future<String> defaultDatabasePath(
  String fileName, {
  Future<Directory> Function() supportDirectory =
      getApplicationSupportDirectory,
}) async => '${(await supportDirectory()).path}/$fileName';

/// Writes a backup of the database file `from` to the new file `to`
/// (replaced by tests to inject failures).
typedef WriteBackup = Future<void> Function(String from, String to);

/// Opens (creating if needed) the database file at [path], or at
/// [defaultDatabasePath] when it is null. When the file is at an older schema
/// than `options.version`, a backup is written first with
/// [backupBeforeUpgrade] (#80).
Future<Database> openFileDatabase(
  String? path, {
  required String fileName,
  required bool useFfi,
  required OpenDatabaseOptions options,
  WriteBackup? writeBackup,
  bool upgradeBackup = true,
}) async {
  final factory = fileDatabaseFactory(useFfi: useFfi);
  final location = path ?? await defaultDatabasePath(fileName);
  await Directory(File(location).parent.path).create(recursive: true);
  final target = options.version;
  if (target != null && upgradeBackup) {
    await backupBeforeUpgrade(
      factory,
      location,
      targetVersion: target,
      writeBackup: writeBackup,
    );
  }
  return factory.openDatabase(location, options: options);
}

/// The SQLite factory for database files on this platform.
DatabaseFactory fileDatabaseFactory({required bool useFfi}) {
  if (useFfi || Platform.isWindows || Platform.isLinux) sqfliteFfiInit();
  return !useFfi && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)
      ? native.databaseFactory
      : databaseFactoryFfi;
}

/// The schema version (`PRAGMA user_version`) of the file at [path], read
/// through a short read-only connection.
Future<int> readSchemaVersion(String path, {required bool useFfi}) async {
  final probe = await fileDatabaseFactory(useFfi: useFfi).openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
  );
  try {
    return await probe.getVersion();
  } finally {
    await probe.close();
  }
}

/// How many pre-upgrade backups are kept next to the database.
const keptUpgradeBackups = 3;

final _backupName = RegExp(r'\.pre-v(\d+)-(\d{8}T\d{9}Z)\.bak$');

/// Before a schema upgrade, writes a backup of the database to
/// `<file>.pre-v<old>-<UTC time>.bak` beside it, keeping the newest
/// [keptUpgradeBackups] (#80). Returns the backup path, or null when there is
/// nothing to upgrade.
///
/// The backup is one self-contained SQLite file: `VACUUM INTO` on a
/// read-only connection, so anything still in a `-wal` file is included and
/// no write transaction is open. On SQLite older than 3.27 (Android 7 to 10)
/// the file and its WAL are copied with no connection open, and the copied
/// WAL is folded into the copy; the original is not written to. The backup is written
/// under a temporary name and renamed when complete; if writing fails, the
/// partial file is removed and the error rethrown, so the upgrade does not run
/// and the original is untouched.
Future<String?> backupBeforeUpgrade(
  DatabaseFactory factory,
  String path, {
  required int targetVersion,
  WriteBackup? writeBackup,
  DateTime? now,
  @visibleForTesting bool vacuumInto = true,
}) async {
  if (!File(path).existsSync()) return null;
  final probe = await factory.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
  );
  final String backup;
  final partial = File('$path.backup-in-progress');
  try {
    final version = await probe.getVersion();
    // 0 is a new, empty file: onCreate runs, there is nothing to protect.
    if (version == 0 || version >= targetVersion) return null;
    final stamp = (now ?? DateTime.now())
        .toUtc()
        .toIso8601String()
        .replaceAll(RegExp(r'[-:.]'), '')
        .substring(0, 18);
    backup = '$path.pre-v$version-${stamp}Z.bak';
    if (partial.existsSync()) partial.deleteSync();
    try {
      if (writeBackup != null) {
        await writeBackup(path, partial.path);
      } else if (vacuumInto && await _vacuumInto(probe, partial.path)) {
        // Written.
      } else {
        // No connection is open now, so nothing can change while copying.
        await probe.close();
        await _copyWithLog(path, partial.path);
        await _foldLog(factory, partial.path);
      }
    } catch (_) {
      if (partial.existsSync()) partial.deleteSync();
      rethrow;
    }
  } finally {
    if (probe.isOpen) await probe.close();
  }
  partial.renameSync(backup);
  _pruneBackups(path);
  return backup;
}

/// Returns false when this SQLite has no `VACUUM INTO` (before 3.27).
Future<bool> _vacuumInto(Database source, String target) async {
  try {
    await source.execute('VACUUM INTO ?', [target]);
    return true;
  } on DatabaseException catch (error) {
    if (error.toString().contains('syntax error')) return false;
    rethrow;
  }
}

/// Writes a consistent, self-contained copy of the database open on
/// [source] (the app's only connection to it) to the new file [target] (#44).
///
/// `VACUUM INTO` where SQLite has it (3.27 and later). On older SQLite
/// (Android 7 to 10) the file and its WAL are copied while [source] holds an
/// exclusive transaction: sqflite queues every other call on the connection
/// until it ends, and SQLite refuses other writers, so no write can land in
/// between. The copied WAL is then folded into the copy, which must pass
/// `integrity_check`. The live file is never written to.
Future<void> snapshotInto(
  Database source,
  String target, {
  required bool useFfi,
  bool vacuumInto = true,
}) async {
  if (vacuumInto && await _vacuumInto(source, target)) return;
  try {
    await source.transaction(
      (transaction) => _copyWithLog(source.path, target),
      exclusive: true,
    );
    await _foldLog(fileDatabaseFactory(useFfi: useFfi), target);
  } catch (_) {
    _deleteWithLog(target);
    rethrow;
  }
}

/// Copies the database file [path] and, if it has one, its `-wal` log to
/// [target]. Callers make sure nothing writes to [path] meanwhile. The `-shm`
/// index is not needed: SQLite rebuilds it from the log.
Future<void> _copyWithLog(String path, String target) async {
  _deleteWithLog(target);
  await File(path).copy(target);
  final wal = File('$path-wal');
  if (wal.existsSync() && wal.lengthSync() > 0) {
    await wal.copy('$target-wal');
  }
}

/// Folds a copied `-wal` log into the copy at [path], leaves it as one
/// rollback-journal file, and checks it.
Future<void> _foldLog(DatabaseFactory factory, String path) async {
  final copy = await factory.openDatabase(
    path,
    options: OpenDatabaseOptions(singleInstance: false),
  );
  try {
    await copy.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    await copy.rawQuery('PRAGMA journal_mode = DELETE');
    final check = await copy.rawQuery('PRAGMA integrity_check');
    if (check.length != 1 || check.single.values.single != 'ok') {
      throw StateError('The copied database failed its integrity check');
    }
  } finally {
    await copy.close();
  }
  for (final suffix in ['-wal', '-shm']) {
    final left = File('$path$suffix');
    if (left.existsSync() && left.lengthSync() > 0) {
      throw StateError('The database log could not be folded into the copy');
    }
    if (left.existsSync()) left.deleteSync();
  }
}

/// Deletes the database file [path] and any `-wal`, `-shm` or `-journal`
/// files beside it.
void deleteDatabaseFiles(String path) => _deleteWithLog(path);

/// Renames the closed, self-contained database file [from] to [to].
void renameDatabaseFile(String from, String to) => File(from).renameSync(to);

void _deleteWithLog(String path) {
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final file = File('$path$suffix');
    if (file.existsSync()) file.deleteSync();
  }
}

void _pruneBackups(String path) {
  final file = File(path);
  final name = file.uri.pathSegments.last;
  final backups = [
    for (final entry in file.parent.listSync())
      if (entry is File)
        if (entry.uri.pathSegments.last case final n
            when n.startsWith('$name.pre-v') && _backupName.hasMatch(n))
          (entry, _backupName.firstMatch(n)!.group(2)!),
  ]..sort((a, b) => b.$2.compareTo(a.$2)); // Newest first.
  for (final (old, _) in backups.skip(keptUpgradeBackups)) {
    old.deleteSync();
  }
}

/// A private in-memory database: nothing is written to disk.
Future<Database> openMemoryDatabase() {
  sqfliteFfiInit();
  // Each call gets its own private in-memory database.
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(singleInstance: false),
  );
}
