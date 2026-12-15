// Native (dart:io) settings storage. The web counterpart is
// settings_store_web.dart; settings_store.dart picks one.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/settings.dart';

/// The settings file, next to the database in Application Support (see
/// `defaultDatabasePath` in database_opener_io.dart).
const settingsFileName = 'settings.json';

/// The store for this build: a JSON file in Application Support, or memory
/// for the demo, which never touches the real app's files. If the directory
/// cannot be found, settings last only for this run.
Future<SettingsStore> createSettingsStore({
  required bool demo,
  Future<Directory> Function() supportDirectory =
      getApplicationSupportDirectory,
}) async {
  if (demo) return MemorySettingsStore();
  try {
    final dir = await supportDirectory();
    return JsonFileSettingsStore(File('${dir.path}/$settingsFileName'));
  } catch (error) {
    debugPrint('Settings will not be saved: $error');
    return MemorySettingsStore();
  }
}

/// [AppSettings] as a small JSON object in [file].
///
/// Saving writes a temporary file beside it and renames it over [file], so
/// an interrupted save leaves the previous settings intact. Saves run one at
/// a time, in call order, so two never share the temporary file. A missing or
/// unreadable file gives the defaults. Keys this version does not know are
/// kept when saving, so a newer version's settings survive a downgrade.
class JsonFileSettingsStore implements SettingsStore {
  JsonFileSettingsStore(this.file);

  final File file;
  Map<String, Object?> _raw = const {};
  Future<void> _last = Future.value();

  File get _temp => File('${file.path}.tmp');

  @override
  Future<AppSettings> load() async {
    try {
      if (!await file.exists()) return AppSettings.defaults;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Not a JSON object');
      }
      _raw = Map.of(decoded);
      return AppSettings.fromJson(decoded);
    } catch (error) {
      debugPrint('Settings unreadable, using the defaults: $error');
      _raw = const {};
      return AppSettings.defaults;
    }
  }

  @override
  Future<void> save(AppSettings settings) {
    final run = _last.then((_) => _write(settings));
    _last = run.catchError((Object _) {});
    return run;
  }

  Future<void> _write(AppSettings settings) async {
    final data = {..._raw, ...settings.toJson()};
    await file.parent.create(recursive: true);
    final temp = _temp;
    await temp.writeAsString(jsonEncode(data), flush: true);
    await temp.rename(file.path);
    _raw = data;
  }
}
