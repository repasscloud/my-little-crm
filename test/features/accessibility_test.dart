import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/follow_ups/follow_ups_screen.dart';
import 'package:my_little_crm/features/parties/party_list_screen.dart';
import 'package:my_little_crm/features/search/search_screen.dart';

// Accessibility checks on the main screens, in light and dark (#84, #70).
// Synthetic window sizes and fictional records only.

Future<CrmService> _service() async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime(2026, 11, 15, 12)),
  );
  final rows = [
    (
      'Harbourside Dental',
      'Confirmed the check-up',
      CommunicationMethod.phone,
      -1,
    ),
    (
      'Northwind Energy',
      'Disputed the November bill',
      CommunicationMethod.email,
      0,
    ),
    ('Bluegum Insurance', 'Claim CL-48213 lodged', CommunicationMethod.sms, 2),
    ('City Library', 'Renewed two books', CommunicationMethod.chat, null),
  ];
  for (var i = 0; i < rows.length; i++) {
    final (party, summary, method, due) = rows[i];
    await service.createInteraction(
      CreateInteractionCommand(
        partyName: party,
        summary: summary,
        method: method,
        timestamp: DateTime(2026, 11, 15, 10).subtract(Duration(hours: i * 5)),
        followUpDueAt: due == null ? null : DateTime(2026, 11, 15 + due),
      ),
    );
  }
  final done = (await service.outstandingFollowUps()).firstWhere(
    (i) => i.summary == 'Claim CL-48213 lodged',
  );
  await service.completeFollowUp(done.id);
  return service;
}

Future<void> _start(
  WidgetTester tester,
  CrmService service, {
  required Size size,
  required Brightness brightness,
  double textScale = 1,
}) async {
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  await tester.pumpWidget(MyLittleCrmApp(service: service));
  await tester.pumpAndSettle();
}

Future<void> _meetsGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

const _screens = {
  'Follow-ups': FollowUpsScreen,
  'Parties': PartyListScreen,
  'Search': SearchScreen,
};

/// Taps a destination wherever it is shown: bar, rail or icon-only rail.
Future<void> _go(WidgetTester tester, String destination) async {
  for (final finder in [
    find.text(destination).hitTestable(),
    find.byTooltip(destination).hitTestable(),
  ]) {
    if (finder.evaluate().isNotEmpty) return tester.tap(finder.first);
  }
  // An icon-only rail keeps the label, transparent, inside the destination;
  // a tap there still lands on the destination.
  await tester.tap(find.text(destination).first, warnIfMissed: false);
}

void main() {
  for (final brightness in Brightness.values) {
    for (final (name, size) in [
      ('compact', const Size(390, 844)),
      ('expanded', const Size(1280, 800)),
    ]) {
      testWidgets('main screens meet the a11y guidelines, $name, '
          '${brightness.name}', (tester) async {
        final semantics = tester.ensureSemantics();
        await _start(
          tester,
          await _service(),
          size: size,
          brightness: brightness,
        );
        expect(
          Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
          brightness,
        );
        await _meetsGuidelines(tester); // Interactions

        await tester.tap(find.text('Northwind Energy'));
        await tester.pumpAndSettle();
        await _meetsGuidelines(tester); // party history (pushed or pane)
        if (name == 'compact') {
          await tester.pageBack();
          await tester.pumpAndSettle();
        }

        for (final destination in ['Follow-ups', 'Parties', 'Search']) {
          await _go(tester, destination);
          await tester.pumpAndSettle();
          await _meetsGuidelines(tester);
        }
        await tester.enterText(find.byType(TextField), 'claim');
        await tester.pumpAndSettle();
        await _meetsGuidelines(tester);
        semantics.dispose();
      });
    }
  }

  testWidgets('method icons and follow-up states have words for screen '
      'readers, not just an icon or a colour', (tester) async {
    final semantics = tester.ensureSemantics();
    await _start(
      tester,
      await _service(),
      size: const Size(1280, 800),
      brightness: Brightness.light,
    );
    // The method is named on each home row.
    expect(find.bySemanticsLabel(RegExp('Email')), findsWidgets);
    expect(find.text('Email'), findsOneWidget);
    await tester.tap(find.text('Bluegum Insurance'));
    await tester.pumpAndSettle();
    // The completed follow-up says so in words.
    expect(find.textContaining('Follow-up completed'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('SMS')), findsWidgets);
    semantics.dispose();
  });

  for (final width in [320.0, 390.0, 600.0, 840.0, 1280.0]) {
    testWidgets('no overflow at 200% text, ${width.toInt()} px wide', (
      tester,
    ) async {
      await _start(
        tester,
        await _service(),
        size: Size(width, 800),
        brightness: Brightness.light,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Northwind Energy'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (width < 840) {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      for (final destination in ['Follow-ups', 'Parties', 'Search']) {
        await _go(tester, destination);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: destination);
        expect(find.byType(_screens[destination]!), findsOneWidget);
      }
      await tester.enterText(find.byType(TextField), 'claim');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final add = find.byTooltip('Add interaction');
      await tester.tap(
        add.evaluate().isNotEmpty
            ? add.first
            : find.text('Add interaction').first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'editor');
    });
  }

  for (final size in [const Size(320, 568), const Size(1280, 800)]) {
    testWidgets('party suggestions and the merge dialog fit a '
        '${size.width.toInt()}x${size.height.toInt()} window at 200% text', (
      tester,
    ) async {
      await _start(
        tester,
        await _service(),
        size: size,
        brightness: Brightness.dark,
        textScale: 2,
      );
      final add = find.byTooltip('Add interaction');
      await tester.tap(
        add.evaluate().isNotEmpty
            ? add.first
            : find.text('Add interaction').first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('party-name')), 'n');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The suggestions list fits inside the window.
      final list = tester.getRect(
        find.ancestor(
          of: find.text('Northwind Energy').last,
          matching: find.byType(ListView),
        ),
      );
      expect(list.right, lessThanOrEqualTo(size.width));
      expect(list.bottom, lessThanOrEqualTo(size.height));
      await tester.binding.handlePopRoute(); // close the editor…
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard')); // …dropping the typed draft
      await tester.pumpAndSettle();

      await _go(tester, 'Parties');
      await tester.pumpAndSettle();
      // At 200% text the filter box (D2) leaves room for few lazy rows.
      await tester.scrollUntilVisible(
        find.text('City Library'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(PartyListScreen),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      // Clear of the floating Add button.
      await Scrollable.ensureVisible(
        tester.element(find.text('City Library')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('City Library'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Party actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Merge into another party'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final dialog = tester.getRect(find.byType(AlertDialog));
      expect(dialog.width, lessThanOrEqualTo(size.width));
      expect(dialog.height, lessThanOrEqualTo(size.height));
    });
  }
}
