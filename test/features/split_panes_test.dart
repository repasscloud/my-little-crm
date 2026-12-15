import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/interactions/recent_interactions_list.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/parties/party_list_screen.dart';
import 'package:my_little_crm/features/shell/pane_layout.dart';

// Synthetic window sizes and display features: regression fixtures for the
// pane rules only, not evidence for any real device (#66).

const _parties = [
  'Northwind Traders International Holdings Proprietary Limited',
  'Acme Rentals',
  'Harbour Bank Customer Resolutions and Complaints Department',
];

Future<CrmService> _service() async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime.utc(2026, 11, 15, 12)),
  );
  for (var i = 0; i < 30; i++) {
    await service.createInteraction(
      CreateInteractionCommand(
        partyName: _parties[i % 3],
        summary:
            'Note ${i.toString().padLeft(2, '0')}: called about the renewal '
            'quote, the missing refund and the reference numbers they gave '
            'last time, and agreed to follow up in writing',
        contactName: 'Alexandra Montgomery-Fitzwilliam',
        referenceNumbers: const ['REF-2026-000123456', 'CLAIM-99887766'],
        timestamp: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
      ),
    );
  }
  return service;
}

Future<void> _window(
  WidgetTester tester,
  Size size, {
  FakeViewPadding padding = FakeViewPadding.zero,
  List<DisplayFeature> features = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  tester.view.displayFeatures = features;
  await tester.pumpAndSettle();
}

Future<void> _start(
  WidgetTester tester,
  CrmService service,
  Size size, {
  double textScale = 1,
}) async {
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  await tester.pumpWidget(MyLittleCrmApp(service: service));
  await tester.pumpAndSettle();
}

Finder _note(int i) =>
    find.textContaining('Note ${i.toString().padLeft(2, '0')}:');

int _histories() =>
    find.byType(PartyHistoryScreen, skipOffstage: false).evaluate().length;

DisplayFeature _hinge(
  Rect bounds, {
  DisplayFeatureType type = DisplayFeatureType.hinge,
}) => DisplayFeature(
  bounds: bounds,
  type: type,
  state: type == DisplayFeatureType.cutout
      ? DisplayFeatureState.unknown
      : DisplayFeatureState.postureFlat,
);

void main() {
  group('splitPanes', () {
    test('bounds the list and keeps a usable detail', () {
      expect(splitPanes(759), const PaneSplit(listWidth: 320, gap: 1));
      expect(
        splitPanes(1000),
        const PaneSplit(listWidth: 400, gap: paneDividerWidth),
      );
      expect(splitPanes(2000)!.listWidth, paneListMaxWidth);
      expect(splitPanes(681), const PaneSplit(listWidth: 320, gap: 1));
      expect(splitPanes(680), isNull);
      expect(splitPanes(400), isNull);
    });

    test('puts the divider on a fold and keeps out of a hinge', () {
      final hinge = Rect.fromLTWH(500, 0, 20, 800);
      expect(
        splitPanes(1000, fold: hinge),
        const PaneSplit(listWidth: 500, gap: 20),
      );
      // A zero-width fold still gets the divider.
      expect(
        splitPanes(1000, fold: Rect.fromLTWH(600, 0, 0, 800)),
        const PaneSplit(listWidth: 600, gap: 1),
      );
      // Too little room on either side of the fold: one pane.
      expect(splitPanes(1000, fold: Rect.fromLTWH(200, 0, 20, 800)), isNull);
      expect(splitPanes(1000, fold: Rect.fromLTWH(700, 0, 20, 800)), isNull);
      // A fold outside the content area (e.g. under the rail) is ignored.
      expect(
        splitPanes(1000, fold: Rect.fromLTWH(-100, 0, 20, 800)),
        splitPanes(1000),
      );
    });

    test('verticalFold ignores cutouts and horizontal folds', () {
      expect(verticalFold(const []), isNull);
      expect(
        verticalFold([
          _hinge(Rect.fromLTWH(0, 0, 100, 30), type: DisplayFeatureType.cutout),
          _hinge(Rect.fromLTWH(0, 400, 1000, 20)),
        ]),
        isNull,
      );
      expect(
        verticalFold([_hinge(Rect.fromLTWH(590, 0, 20, 800))]),
        Rect.fromLTWH(590, 0, 20, 800),
      );
    });
  });

  testWidgets('list width follows the space left, not a fixed 400', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, const Size(900, 800));
    // 900 - 81 (rail) = 819: 40% is 327.6.
    expect(
      tester.getSize(find.byType(RecentInteractionsList)).width,
      closeTo(327.6, 0.01),
    );
    await _window(tester, const Size(1366, 1024));
    // Extended rail (257): 1109 * 40% = 443.6, capped at 440.
    expect(
      tester.getSize(find.byType(RecentInteractionsList)).width,
      paneListMaxWidth,
    );
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isTrue);
  });

  testWidgets('a vertical hinge in the middle carries the divider', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, const Size(1200, 800));
    await _window(
      tester,
      const Size(1200, 800),
      features: [_hinge(const Rect.fromLTWH(590, 0, 20, 800))],
    );
    await tester.tap(_note(29).first);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);
    expect(tester.getRect(find.byType(RecentInteractionsList)).right, 590);
    expect(tester.getRect(find.byType(PartyHistoryScreen)).left, 610);

    // The same on Parties.
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(PartyListScreen)).right, 590);
    expect(tester.takeException(), isNull);
  });

  for (final (name, padding) in const [
    ('trailing', FakeViewPadding(right: 24)),
    ('leading', FakeViewPadding(left: 24)),
  ]) {
    testWidgets('a hinge with a $name safe inset still carries the divider', (
      tester,
    ) async {
      final service = await _service();
      await _start(tester, service, const Size(1200, 800));
      await _window(
        tester,
        const Size(1200, 800),
        padding: padding,
        features: [_hinge(const Rect.fromLTWH(650, 0, 20, 800))],
      );
      await tester.tap(_note(29).first);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(RecentInteractionsList)).right, 650);
      expect(tester.getRect(find.byType(PartyHistoryScreen)).left, 670);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('right to left: the list sits on the leading (right) side of '
      'the hinge', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    const windowPadding = EdgeInsets.only(left: 24); // trailing in RTL
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(1200, 800),
          padding: windowPadding,
          displayFeatures: [_hinge(const Rect.fromLTWH(530, 0, 20, 800))],
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            children: [
              const SizedBox(
                width: extendedRailWidth,
              ), // the rail, on the right
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  right: false,
                  child: ListDetailPanes(
                    windowPadding: windowPadding,
                    list: const SizedBox.expand(key: Key('list')),
                    detail: const SizedBox.expand(key: Key('detail')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.getRect(find.byKey(const Key('list'))).left, 550);
    expect(tester.getRect(find.byKey(const Key('detail'))).right, 530);
    expect(tester.getRect(find.byKey(const Key('detail'))).left, 24);
  });

  testWidgets('an off-centre fold moves the divider or collapses to one pane', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, const Size(1200, 800));
    // Fold at 800: the list may be wider than usual so the divider sits on it.
    await _window(
      tester,
      const Size(1200, 800),
      features: [
        _hinge(
          const Rect.fromLTWH(800, 0, 0, 800),
          type: DisplayFeatureType.fold,
        ),
      ],
    );
    expect(tester.getRect(find.byType(RecentInteractionsList)).right, 800);
    await tester.tap(_note(29).first);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);
    expect(_histories(), 1);

    // Fold at 380: too little list on the left, so one pane: the selection is
    // handed to a pushed history, exactly once.
    await _window(
      tester,
      const Size(1200, 800),
      features: [_hinge(const Rect.fromLTWH(380, 0, 20, 800))],
    );
    expect(find.byType(BackButton), findsOneWidget);
    expect(_histories(), 1);

    // The fold goes away (unfolded flat, or another window): two panes again.
    await _window(tester, const Size(1200, 800));
    expect(find.byType(BackButton), findsNothing);
    expect(_histories(), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('insets that leave too little room collapse to one pane, '
      'and Back still works', (tester) async {
    final service = await _service();
    await _start(tester, service, const Size(840, 600));
    await tester.tap(_note(29).first);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);

    // Landscape notch insets: 840 - 2 * 47 - 81 = 665 < 681.
    await _window(
      tester,
      const Size(840, 600),
      padding: const FakeViewPadding(left: 47, right: 47),
    );
    expect(find.byType(BackButton), findsOneWidget);
    expect(_histories(), 1);

    await _window(tester, const Size(840, 600));
    expect(find.byType(BackButton), findsNothing);
    expect(_histories(), 1);

    await _window(
      tester,
      const Size(840, 600),
      padding: const FakeViewPadding(left: 47, right: 47),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_histories(), 0);
    expect(find.byType(BackButton), findsNothing);
    await _window(tester, const Size(840, 600));
    expect(
      find.text('Select an interaction to see it in its party history'),
      findsOneWidget,
    );
  });

  testWidgets('iPad rotation and Split View keep the selection visible', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, const Size(1366, 1024));
    // Select a row near the end of the list.
    await tester.scrollUntilVisible(
      _note(1),
      400,
      scrollable: find
          .descendant(
            of: find.byType(RecentInteractionsList),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(_note(1).first);
    await tester.pumpAndSettle();
    await tester.tap(_note(1).first);
    await tester.pumpAndSettle();

    for (final size in const [
      Size(1024, 768), // landscape
      Size(768, 1024), // portrait: one pane
      Size(507, 1024), // Split View, half
      Size(694, 1024), // Split View, two thirds
      Size(1366, 1024), // full width again
      Size(981, 1024), // Split View, two thirds of 12.9"
    ]) {
      await _window(tester, size);
      expect(tester.takeException(), isNull, reason: '$size');
      final twoPane = size.width >= 840;
      expect(
        find.byType(BackButton),
        twoPane ? findsNothing : findsOneWidget,
        reason: '$size',
      );
      expect(_histories(), 1, reason: '$size');
      // The selected interaction is on screen in every layout.
      expect(_note(1).hitTestable(), findsWidgets, reason: '$size');
    }
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('no overflow at text scale $textScale from narrow to wide', (
      tester,
    ) async {
      final service = await _service();
      await _start(tester, service, const Size(390, 844), textScale: textScale);
      for (final size in const [
        Size(390, 844),
        Size(507, 1024),
        Size(599, 800),
        Size(600, 800),
        Size(694, 1024),
        Size(839, 700),
        Size(840, 700),
        Size(1024, 768),
        Size(1366, 1024),
      ]) {
        await _window(tester, size);
        for (final destination in [
          'Parties',
          'Search',
          'Follow-ups',
          'Interactions',
        ]) {
          await tester.tap(find.text(destination).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$destination $size');
        }
        // Open a record on each width; Back where it was pushed.
        await tester.tap(_note(29).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'detail $size');
        if (find.byType(BackButton).evaluate().isNotEmpty) {
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        expect(_histories(), size.width >= 840 ? 1 : 0, reason: '$size');
      }
    });
  }
}
