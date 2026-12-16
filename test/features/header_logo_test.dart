import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iphone_duo/testing.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/domain/crm_service.dart';

void main() {
  // The test font is far wider than any real one; the fit needs real widths.
  setUpAll(() async {
    for (final family in [
      'Roboto',
      'CupertinoSystemDisplay',
      '.AppleSystemUIFont',
      'Segoe UI',
    ]) {
      final font = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
      await font.load();
    }
  });

  Future<void> expectLogoBesideName(WidgetTester tester) async {
    await tester.pumpWidget(MyLittleCrmApp(service: CrmService.inMemory()));
    await tester.pumpAndSettle();
    final logo = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(Image),
    );
    final name = find.text('My Little CRM');
    expect(logo, findsOneWidget);
    expect(name, findsOneWidget);
    expect(
      tester.getRect(logo).right,
      lessThanOrEqualTo(tester.getRect(name).left),
    );
    expect(
      tester.renderObject<RenderParagraph>(name).didExceedMaxLines,
      isFalse,
      reason: 'the whole name shows',
    );
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'the header shows the logo beside the name',
    expectLogoBesideName,
    variant: TargetPlatformVariant.all(),
  );

  testWidgets('the logo and the whole name fit a narrow phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await expectLogoBesideName(tester);
  }, variant: TargetPlatformVariant.mobile());

  testDuoWidgets(
    'the header shows the logo beside the name',
    (tester, duo) => expectLogoBesideName(tester),
  );
}
