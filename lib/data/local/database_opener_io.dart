// Native (dart:io) database opening. The web counterpart is
// database_opener_web.dart; app_database.dart picks one by conditional import
// so the web build never sees dart:io, dart:ffi or the sqflite plugin (#30).
import 'dart:io';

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

/// Copies one file to another (replaced by tests to inject failures).
typedef CopyFile = Future<void> Function(String from, String to);

Future<void> _copyFile(String from, String to) async {
  await File(from).copy(to);
}

/// Opens (creating if needed) the database file at [path], or at
/// [defaultDatabasePath] when it is null. When the file is at an older schema
/// than `options.version`, it is first copied aside with
/// [backupBeforeUpgrade] (#80).
Future<Database> openFileDatabase(
  String? path, {
  required String fileName,
  required bool useFfi,
  required OpenDatabaseOptions options,
  CopyFile? copyFile,
}) async {
  final factory =
      !useFfi && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)
      ? native.databaseFactory
      : databaseFactoryFfi;
  if (useFfi || Platform.isWindows || Platform.isLinux) sqfliteFfiInit();
  final location = path ?? await defaultDatabasePath(fileName);
  await Directory(File(location).parent.path).create(recursive: true);
  final target = options.version;
  if (target != null) {
    await backupBeforeUpgrade(
      factory,
      location,
      targetVersion: target,
      copyFile: copyFile ?? _copyFile,
    );
  }
  return factory.openDatabase(location, options: options);
}

/// How many pre-upgrade backups are kept next to the database.
const keptUpgradeBackups = 3;

final _backupName = RegExp(r'\.pre-v(\d+)-(\d{8}T\d{9}Z)\.bak$');

/// Before a schema upgrade, copies the database file (and its `-wal` and
/// `-shm` files, if present) to `<file>.pre-v<old>-<UTC time>.bak` beside it,
/// keeping the newest [keptUpgradeBackups] (#80). Returns the backup path, or
/// null when there is nothing to upgrade.
///
/// The version is read through a short read-only connection that is closed
/// before copying, so no write transaction is open during the copy. If the
/// copy fails, the partial backup is removed and the error is rethrown, so
/// the upgrade does not run and the original is untouched.
Future<String?> backupBeforeUpgrade(
  DatabaseFactory factory,
  String path, {
  required int targetVersion,
  CopyFile copyFile = _copyFile,
  DateTime? now,
}) async {
  if (!File(path).existsSync()) return null;
  final probe = await factory.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
  );
  final int version;
  try {
    version = await probe.getVersion();
  } finally {
    await probe.close();
  }
  // 0 is a new, empty file: onCreate runs, there is nothing to protect.
  if (version == 0 || version >= targetVersion) return null;

  final stamp = (now ?? DateTime.now())
      .toUtc()
      .toIso8601String()
      .replaceAll(RegExp(r'[-:.]'), '')
      .substring(0, 18);
  final backup = '$path.pre-v$version-${stamp}Z.bak';
  final copied = <String>[];
  try {
    for (final suffix in ['', '-wal', '-shm']) {
      if (suffix.isNotEmpty && !File('$path$suffix').existsSync()) continue;
      copied.add('$backup$suffix');
      await copyFile('$path$suffix', '$backup$suffix');
    }
  } catch (_) {
    for (final file in copied) {
      final partial = File(file);
      if (partial.existsSync()) partial.deleteSync();
    }
    rethrow;
  }
  _pruneBackups(path);
  return backup;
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
    for (final suffix in ['', '-wal', '-shm']) {
      final companion = File('${old.path}$suffix');
      if (companion.existsSync()) companion.deleteSync();
    }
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
