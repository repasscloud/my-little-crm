// Renders the Mac App Store screenshots (2880 x 1800) of the real app with
// sample data, in the Mac's own font. Run by app_store.sh, on a Mac.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';

import 'sample_data.dart';

Future<void> _font(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await _font('.AppleSystemUIFont', '/System/Library/Fonts/SFNS.ttf');
    await _font(
      'MaterialIcons',
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
          'material_fonts/MaterialIcons-Regular.otf',
    );
  });

  testWidgets('mac', (tester) async {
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
          matchesGoldenFile('out/mac/$name.png'),
        );
      } finally {
        debugDisableShadows = true;
      }
    }

    Future<void> tap(Finder finder) async {
      await tester.tap(finder.first);
      await tester.pumpAndSettle();
    }

    Future<void> tab(String label) => tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text(label),
      ),
    );

    final service = await tester.runAsync(sampleLedger);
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

    await tap(find.text('Add interaction'));
    Future<void> fill(Finder field, String text) =>
        tester.enterText(field, text);
    await fill(find.byKey(const Key('party-name')), 'Harbour Bank');
    await fill(
      find.byKey(const Key('summary')),
      'Called to chase the duplicate charge refund',
    );
    await fill(
      find.widgetWithText(TextFormField, 'Contact name (optional)'),
      'Marcus',
    );
    await shoot('02-add-interaction');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    await tab('Follow-ups');
    await shoot('03-follow-ups');
    await tab('Parties');
    await tap(find.text('Brightwave Energy'));
    await shoot('04-party-history');
    await tab('Search');
    await fill(find.byType(TextField), 'refund');
    await tester.pumpAndSettle();
    await shoot('05-search');
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
