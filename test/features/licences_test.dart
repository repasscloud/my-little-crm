import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/l10n.dart';
import 'package:my_little_crm/core/theme/app_theme.dart';
import 'package:my_little_crm/domain/settings.dart';
import 'package:my_little_crm/features/licences/licences.dart';
import 'package:my_little_crm/features/licences/licences_screen.dart';
import 'package:my_little_crm/features/settings/settings.dart';

const _mit =
    'MIT License\n\n    Copyright (c) 2026 Someone\n\n  1. Keep   this.';

Stream<LicenseEntry> _sample() => Stream.fromIterable(const [
  LicenseEntryWithLineBreaks(['zebra', 'Apple'], 'Shared licence'),
  LicenseEntryWithLineBreaks(['banana'], _mit),
  LicenseEntryWithLineBreaks(['Apple'], 'Second Apple licence'),
]);

Widget _app(Widget home, {ThemeData? theme, double textScale = 1}) =>
    MaterialApp(
      theme: theme ?? AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'groups by package in alphabetical order, keeping every notice',
    () async {
      final all = await loadLicences(_sample());
      expect([for (final p in all) p.name], ['Apple', 'banana', 'zebra']);
      expect(all[0].notices, ['Shared licence', 'Second Apple licence']);
      expect(all[1].notices, [_mit], reason: 'the original text, unchanged');
      expect(all[2].notices, ['Shared licence']);
    },
  );

  test('search ignores case and surrounding spaces', () async {
    final all = await loadLicences(_sample());
    List<String> names(String q) => [
      for (final p in filterLicences(all, q)) p.name,
    ];
    expect(names(' APP '), ['Apple']);
    expect(names('A'), ['Apple', 'banana', 'zebra']);
    expect(names(''), hasLength(3));
    expect(names('nothing'), isEmpty);
  });

  group('third-party notices', () {
    Future<Map<String, List<String>>> on(
      TargetPlatform platform, {
      bool web = false,
    }) async => {
      for (final p in await loadLicences(
        thirdPartyNotices(rootBundle, platform: platform, web: web),
      ))
        p.name: p.notices,
    };

    test('cover the bundled fonts and icons everywhere', () async {
      for (final platform in TargetPlatform.values) {
        final notices = await on(platform);
        expect(notices['Noto Sans']!.single, contains('SIL OPEN FONT LICENSE'));
        expect(notices['Noto Sans KR']!.single, contains('Adobe'));
        expect(notices['Material Icons']!.single, contains('Attribution 4.0'));
      }
    });

    test('cover the Android libraries on Android only', () async {
      final android = await on(TargetPlatform.android);
      expect(android['AndroidX']!.single, startsWith('AndroidX'));
      expect(android['AndroidX']!.single, contains('Apache License'));
      expect(android['desugar_jdk_libs'], hasLength(2));
      expect(
        android['desugar_jdk_libs']!.first,
        allOf(contains('GNU General Public License'), contains('CLASSPATH')),
      );
      expect((await on(TargetPlatform.iOS)).keys, isNot(contains('AndroidX')));
      expect(
        (await on(TargetPlatform.android, web: true)).keys,
        isNot(contains('AndroidX')),
      );
    });

    test('are added to the licence registry', () async {
      LicenseRegistry.reset();
      addTearDown(LicenseRegistry.reset);
      registerThirdPartyNotices();
      final all = await loadLicences();
      expect([for (final p in all) p.name], contains('Noto Sans'));
    });

    test('every file in the list exists', () {
      final list = jsonDecode(
        File('assets/licences/notices.json').readAsStringSync(),
      ) as List;
      for (final entry in list.cast<Map<String, Object?>>()) {
        expect(File(entry['file']! as String).existsSync(), isTrue);
      }
    });
  });

  testWidgets('Settings > Legal opens the list, a licence and back', (
    tester,
  ) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    LicenseRegistry.addLicense(_sample);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: SettingsDialog(
            settings: SettingsController(MemorySettingsStore()),
          ),
        ),
      ),
    );
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Legal'), findsOneWidget);
    await tester.ensureVisible(find.text('Open Source Licences'));
    await tester.tap(find.text('Open Source Licences'));
    await tester.pumpAndSettle();
    expect(find.byType(LicencesScreen), findsOneWidget);
    expect(find.text('2 notices'), findsOneWidget);
    await tester.tap(find.text('banana'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Copyright (c) 2026 Someone'), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('zebra'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDialog), findsOneWidget);
  });

  testWidgets('a package shows all of its notices, unaltered', (tester) async {
    await tester.pumpWidget(_app(const LicencesScreen(source: _sample)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Shared licence'), findsOneWidget);
    expect(find.textContaining('Second Apple licence'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('banana'));
    await tester.pumpAndSettle();
    expect(find.textContaining('  1. Keep   this.'), findsOneWidget);
  });

  testWidgets('filters while typing and says when nothing matches', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const LicencesScreen(source: _sample)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'BAN');
    await tester.pumpAndSettle();
    expect(find.text('banana'), findsOneWidget);
    expect(find.text('Apple'), findsNothing);
    await tester.enterText(find.byType(TextField), 'qqq');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Apple'), findsOneWidget);
  });

  testWidgets('shows loading, then an error with Retry', (tester) async {
    var calls = 0;
    final first = Completer<void>();
    Stream<LicenseEntry> source() async* {
      if (calls++ == 0) {
        await first.future;
        throw StateError('broken');
      }
      yield* _sample();
    }

    await tester.pumpWidget(_app(LicencesScreen(source: source)));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    first.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load the licences'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Apple'), findsOneWidget);
  });

  testWidgets('works from the keyboard', (tester) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LicencesScreen(source: _sample),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'ban');
    await tester.pumpAndSettle();
    // Tab reaches the package; Enter opens it; Escape goes back.
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      if (Focus.of(tester.element(find.text('banana'))).hasPrimaryFocus) {
        break;
      }
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(LicenceDetailScreen), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(LicenceDetailScreen), findsNothing);
    // Escape clears the search first, then leaves.
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Apple'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(LicencesScreen), findsNothing);
  }, variant: TargetPlatformVariant.desktop());

  for (final (name, size) in [
    ('narrow', const Size(320, 640)),
    ('wide', const Size(1280, 800)),
  ]) {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('$name ${theme.brightness.name} with large text is '
          'readable and labelled', (tester) async {
        final semantics = tester.ensureSemantics();
        _size(tester, size);
        await tester.pumpWidget(
          _app(
            const LicencesScreen(source: _sample),
            theme: theme,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await tester.tap(find.text('banana'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }
}
