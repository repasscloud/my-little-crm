// The FTS dialect is cached per connection; replacing the file (restore,
// #44) must read it again from the new file (#115).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('replaceFile reads the search dialect of the new file', () async {
    final directory = await Directory.systemTemp.createTemp('crm-fts-cache-');
    addTearDown(() => directory.delete(recursive: true));
    final path = '${directory.path}/crm.sqlite';
    final db = await AppDatabase.open(path: path, useFfi: true);
    addTearDown(db.close);

    // A search caches the dialect of the open file (FTS5 in the FFI build).
    expect(await db.searchInteractions('call ins'), isEmpty);
    expect(await db.debugUsesFts4(), isFalse);

    // The replacement declares an FTS4 search table, as a backup made on a
    // device whose SQLite has only FTS4 does. Only the declaration is read.
    await db.replaceFile(() async {
      final raw = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await raw.execute('PRAGMA writable_schema = ON');
      await raw.rawUpdate(
        "UPDATE sqlite_master SET sql = 'CREATE VIRTUAL TABLE "
        "interaction_search USING fts4(id, summary)' "
        "WHERE name = 'interaction_search'",
      );
      await raw.execute('PRAGMA writable_schema = OFF');
      await raw.close();
    });

    expect(await db.debugUsesFts4(), isTrue);
  });
}
