import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/data/local/settings_store_io.dart';
import 'package:my_little_crm/domain/settings.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('mlc-settings-');
    file = File('${dir.path}/$settingsFileName');
  });
  tearDown(() => dir.delete(recursive: true));

  test('a missing file gives the defaults (details shown)', () async {
    final settings = await JsonFileSettingsStore(file).load();
    expect(settings, AppSettings.defaults);
    expect(settings.showReminderDetails, isTrue);
  });

  test('round-trips through the file', () async {
    const hidden = AppSettings(showReminderDetails: false);
    await JsonFileSettingsStore(file).save(hidden);
    expect(jsonDecode(await file.readAsString()), {
      'showReminderDetails': false,
      'language': null,
      'appearance': 'system',
      'introSeen': false,
    });
    expect(await JsonFileSettingsStore(file).load(), hidden);
  });

  test(
    'a corrupt file falls back to the defaults, and saving repairs it',
    () async {
      for (final content in ['{not json', '[1, 2]', '"text"', '']) {
        await file.writeAsString(content);
        expect(
          await JsonFileSettingsStore(file).load(),
          AppSettings.defaults,
          reason: content,
        );
      }
      await file.writeAsString('{"showReminderDetails": "no"}');
      expect(await JsonFileSettingsStore(file).load(), AppSettings.defaults);

      final store = JsonFileSettingsStore(file);
      await store.load();
      await store.save(const AppSettings(showReminderDetails: false));
      expect(
        await JsonFileSettingsStore(file).load(),
        const AppSettings(showReminderDetails: false),
      );
    },
  );

  test('saving is atomic: a failed write leaves the old file intact', () async {
    final store = JsonFileSettingsStore(file);
    await store.save(const AppSettings(showReminderDetails: false));
    expect(File('${file.path}.tmp').existsSync(), isFalse);
    final before = await file.readAsString();

    // Make the temporary file impossible to write.
    await Directory('${file.path}.tmp').create();
    await expectLater(store.save(AppSettings.defaults), throwsA(anything));
    expect(await file.readAsString(), before);
    expect(
      await JsonFileSettingsStore(file).load(),
      const AppSettings(showReminderDetails: false),
    );
  });

  test(
    'a leftover temporary file from an interrupted save is ignored',
    () async {
      await JsonFileSettingsStore(file)
          .save(const AppSettings(showReminderDetails: false));
      await File('${file.path}.tmp').writeAsString('{"showReminderDetai');
      expect(
        await JsonFileSettingsStore(file).load(),
        const AppSettings(showReminderDetails: false),
      );
      await JsonFileSettingsStore(file).save(AppSettings.defaults);
      expect(await JsonFileSettingsStore(file).load(), AppSettings.defaults);
    },
  );

  test('overlapping saves run in order and keep the last value', () async {
    final store = JsonFileSettingsStore(file);
    var show = true;
    await Future.wait([
      for (var i = 0; i < 20; i++)
        store.save(AppSettings(showReminderDetails: show = !show)),
    ]);
    expect(show, isTrue);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
    expect(await JsonFileSettingsStore(file).load(), AppSettings.defaults);
  });

  test('a failed save does not block the next one', () async {
    final store = JsonFileSettingsStore(file);
    await Directory('${file.path}.tmp').create();
    final failed = store.save(AppSettings.defaults);
    final next = store.save(const AppSettings(showReminderDetails: false));
    await expectLater(failed, throwsA(anything));
    await expectLater(next, throwsA(anything)); // still blocked
    await Directory('${file.path}.tmp').delete();
    await store.save(const AppSettings(showReminderDetails: false));
    expect(
      await JsonFileSettingsStore(file).load(),
      const AppSettings(showReminderDetails: false),
    );
  });

  test('a chosen language is kept, and can go back to the device\'s', () async {
    final store = JsonFileSettingsStore(file);
    await store.save(AppSettings.defaults.withLanguage('de'));
    expect((await JsonFileSettingsStore(file).load()).language, 'de');
    await store.save(AppSettings.defaults.withLanguage(null));
    expect((await JsonFileSettingsStore(file).load()).language, isNull);
  });

  test(
    'a chosen appearance is kept; an unknown one follows the device',
    () async {
      final store = JsonFileSettingsStore(file);
      for (final appearance in AppAppearance.values) {
        final chosen = AppSettings(language: 'de', appearance: appearance);
        await store.save(chosen);
        expect(await JsonFileSettingsStore(file).load(), chosen);
      }
      await file.writeAsString('{"appearance": "sepia"}');
      expect(await JsonFileSettingsStore(file).load(), AppSettings.defaults);
      // Changing one setting leaves the others.
      const seen = AppSettings(introSeen: true);
      await store.save(
        seen.withLanguage('fr').copyWith(appearance: AppAppearance.dark),
      );
      expect((await JsonFileSettingsStore(file).load()).introSeen, isTrue);
      const dark = AppSettings(appearance: AppAppearance.dark);
      expect(dark.withLanguage('fr').appearance, AppAppearance.dark);
      expect(
        dark.copyWith(showReminderDetails: false).appearance,
        AppAppearance.dark,
      );
    },
  );

  test('keys from a newer version are kept when saving', () async {
    await file.writeAsString('{"showReminderDetails": true, "future": 3}');
    final store = JsonFileSettingsStore(file);
    await store.load();
    await store.save(const AppSettings(showReminderDetails: false));
    expect(jsonDecode(await file.readAsString()), {
      'showReminderDetails': false,
      'language': null,
      'appearance': 'system',
      'introSeen': false,
      'future': 3,
    });
  });

  test(
    'the demo and a missing support directory keep settings in memory',
    () async {
      expect(
        await createSettingsStore(
          demo: true,
          supportDirectory: () async => throw StateError('never asked'),
        ),
        isA<MemorySettingsStore>(),
      );
      expect(
        await createSettingsStore(
          demo: false,
          supportDirectory: () async => throw StateError('no directory'),
        ),
        isA<MemorySettingsStore>(),
      );
      final store = await createSettingsStore(
        demo: false,
        supportDirectory: () async => dir,
      );
      expect(store, isA<JsonFileSettingsStore>());
      expect((store as JsonFileSettingsStore).file.path, file.path);
    },
  );
}
