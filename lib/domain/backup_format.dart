import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

/// A refused or unreadable backup file. [message] can be shown as is.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  static const notABackup = 'This file is not a My Little CRM backup.';
  static const damaged = 'This backup file is incomplete or damaged.';
  static const newer =
      'This backup was made by a newer version of My Little CRM.';

  final String message;
  @override
  String toString() => message;
}

/// What a `.crmbackup` file says about itself (#44). Stored as
/// `manifest.json` next to the database snapshot `crm.sqlite`.
class BackupManifest {
  const BackupManifest({
    required this.schemaVersion,
    required this.appVersion,
    required this.createdAt,
    required this.parties,
    required this.interactions,
    required this.sha256,
  });

  static const format = 'my-little-crm-backup';
  static const formatVersion = 1;
  static const fileExtension = 'crmbackup';
  static const manifestName = 'manifest.json';
  static const databaseName = 'crm.sqlite';

  final int schemaVersion;
  final String appVersion;
  final DateTime createdAt;
  final int parties;
  final int interactions;

  /// SHA-256 of the database bytes, lowercase hex.
  final String sha256;

  Map<String, Object?> toJson() => {
    'format': format,
    'formatVersion': formatVersion,
    'encrypted': false,
    'schemaVersion': schemaVersion,
    'appVersion': appVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'counts': {'parties': parties, 'interactions': interactions},
    'database': {'file': databaseName, 'sha256': sha256},
  };

  static BackupManifest fromJson(Map<String, Object?> json) {
    final version = json['formatVersion'];
    if (json['format'] != format || version is! int || version < 1) {
      throw const BackupFormatException(_notABackup);
    }
    if (version > formatVersion) throw const BackupFormatException(_newer);
    try {
      final counts = json['counts']! as Map<String, Object?>;
      final database = json['database']! as Map<String, Object?>;
      return BackupManifest(
        schemaVersion: json['schemaVersion']! as int,
        appVersion: json['appVersion']! as String,
        createdAt: DateTime.parse(json['createdAt']! as String).toUtc(),
        parties: counts['parties']! as int,
        interactions: counts['interactions']! as int,
        sha256: database['sha256']! as String,
      );
    } on Object {
      throw const BackupFormatException(_damaged);
    }
  }
}

const _notABackup = BackupFormatException.notABackup;
const _damaged = BackupFormatException.damaged;
const _newer = BackupFormatException.newer;

/// The first 16 bytes of every SQLite database file.
final _sqliteHeader = ascii.encode('SQLite format 3\u0000');

String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

/// Packs a database snapshot and its manifest into a `.crmbackup` file: a
/// standard ZIP archive with exactly two entries. It is not encrypted.
Uint8List encodeBackup(Uint8List database, BackupManifest manifest) {
  final archive = Archive()
    ..add(
      ArchiveFile.string(
        BackupManifest.manifestName,
        const JsonEncoder.withIndent('  ').convert(manifest.toJson()),
      ),
    )
    ..add(ArchiveFile.bytes(BackupManifest.databaseName, database));
  return ZipEncoder().encodeBytes(archive);
}

/// Unpacks and checks a `.crmbackup` file: its structure, manifest, format
/// and schema versions (a newer schema than [currentSchema] is refused), and
/// the database checksum. Throws [BackupFormatException] with a message that
/// can be shown.
({BackupManifest manifest, Uint8List database}) decodeBackup(
  List<int> bytes, {
  required int currentSchema,
}) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes, verify: true);
  } on Object {
    throw const BackupFormatException(_notABackup);
  }
  final names = {for (final file in archive.files) file.name};
  if (names.length != 2 ||
      !names.contains(BackupManifest.manifestName) ||
      !names.contains(BackupManifest.databaseName)) {
    throw const BackupFormatException(_notABackup);
  }
  final Object? json;
  try {
    json = jsonDecode(
      utf8.decode(
        archive.findFile(BackupManifest.manifestName)!.readBytes() ?? const [],
      ),
    );
  } on Object {
    throw const BackupFormatException(_damaged);
  }
  if (json is! Map<String, Object?>) {
    throw const BackupFormatException(_notABackup);
  }
  final manifest = BackupManifest.fromJson(json);
  if (manifest.schemaVersion < 1) throw const BackupFormatException(_damaged);
  if (manifest.schemaVersion > currentSchema) {
    throw const BackupFormatException(_newer);
  }
  final Uint8List database;
  try {
    database =
        archive.findFile(BackupManifest.databaseName)!.readBytes() ??
        Uint8List(0);
  } on Object {
    throw const BackupFormatException(_damaged);
  }
  if (sha256Hex(database) != manifest.sha256 ||
      database.length < _sqliteHeader.length ||
      !_startsWith(database, _sqliteHeader)) {
    throw const BackupFormatException(_damaged);
  }
  return (manifest: manifest, database: database);
}

bool _startsWith(List<int> bytes, List<int> prefix) {
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}
