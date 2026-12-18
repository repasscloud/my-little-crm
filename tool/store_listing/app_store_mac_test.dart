// Renders the Mac App Store screenshots (2880 x 1800) of the real app with
// sample data, in the Mac's own font, in every language the app has. Run by
// app_store.sh, on a Mac.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';

import 'sample_data.dart';
import 'sample_text.dart';

// The file name's tag for each language, and the Mac's locale for it.
/// Set by app_store.sh for the Korean run; the other run skips Korean.
const _korean = bool.fromEnvironment('KOREAN');

const _locales = <String, Locale>{
  'en': Locale('en', 'US'),
  'de': Locale('de', 'DE'),
  'es': Locale('es', 'ES'),
  'fr': Locale('fr', 'FR'),
  'it': Locale('it', 'IT'),
  'ko': Locale('ko', 'KR'),
  'pt-BR': Locale('pt', 'BR'),
};

Future<void> _font(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    // Tests fall back only to their own blank font, so Korean, which SF lacks,
    // takes a run of its own in the Mac's Korean font (app_store.sh).
    await _font(
      '.AppleSystemUIFont',
      _korean
          ? '/System/Library/Fonts/AppleSDGothicNeo.ttc'
          : '/System/Library/Fonts/SFNS.ttf',
    );
    await _font(
      'MaterialIcons',
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
          'material_fonts/MaterialIcons-Regular.otf',
    );
  });

  for (final MapEntry(key: tag, value: locale) in _locales.entries) {
    if ((tag == 'ko') != _korean) continue;
    testWidgets('mac $tag', (tester) async {
      final language = locale.languageCode;
      final demo = sampleDemo[language]!;
      tester.platformDispatcher.localesTestValue = [locale];
      tester.platformDispatcher.localeTestValue = locale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTouch;
      tester.view.physicalSize = const Size(2880, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      Future<void> shoot(String name) async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        debugDisableShadows = false; // tests draw them as outlines
        try {
          void repaint(Element element) {
            element.renderObject?.markNeedsPaint();
            element.visitChildren(repaint);
          }

          repaint(tester.element(find.byType(MaterialApp)));
          await tester.pump();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('out/mac/$tag/$name.png'),
          );
        } finally {
          debugDisableShadows = true;
        }
      }

      Future<void> tap(Finder finder) async {
        await tester.tap(finder.first);
        await tester.pumpAndSettle();
      }

      // The tabs by position, so it works in every language.
      const followUps = 1, parties = 2, search = 3;
      Future<void> tab(int index) async {
        tester
            .widget<NavigationRail>(find.byType(NavigationRail))
            .onDestinationSelected!(index);
        await tester.pumpAndSettle();
      }

      final service = await tester.runAsync(
        () => sampleLedger(language: language),
      );
      await tester.pumpWidget(MyLittleCrmApp(service: service));
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/logo.png'),
          tester.element(find.byType(Scaffold).first),
        ),
      );
      await tester.pumpAndSettle();
      await tap(find.text('Brightwave Energy'));
      await shoot('01-interactions');

      await tap(find.byType(FloatingActionButton));
      Future<void> fill(Finder field, String text) =>
          tester.enterText(field, text);
      await fill(find.byKey(const Key('party-name')), demo.party);
      await fill(find.byKey(const Key('summary')), demo.summary);
      await fill(
        find.descendant(
          of: find.byKey(const ValueKey('field-contact')),
          matching: find.byType(TextFormField),
        ),
        demo.contact,
      );
      await shoot('02-add-interaction');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();

      await tab(followUps);
      await shoot('03-follow-ups');
      await tab(parties);
      await tap(find.text('Brightwave Energy'));
      await shoot('04-party-history');
      await tab(search);
      await fill(find.byType(TextField), demo.search);
      await tester.pumpAndSettle();
      await shoot('05-search');
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
