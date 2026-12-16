import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:iphone_duo/testing.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';
import 'package:my_little_crm/features/interactions/recent_interactions_list.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/search/search_screen.dart';

// Window sizes and insets: the iPhone Duo simulator's (from
// package:iphone_duo/testing.dart) and synthetic ones, as regression
// fixtures. Real simulator evidence is recorded separately (#65, #7).

const _longName =
    'Northwind Traders International Holdings Proprietary Limited (Billing)';

Future<CrmService> _service() async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime.utc(2026, 11, 15, 12)),
  );
  for (var i = 0; i < 12; i++) {
    await service.createInteraction(
      CreateInteractionCommand(
        partyName: i.isEven ? _longName : 'Acme Rentals',
        summary: 'Note $i: asked about the renewal quote and the refund',
        timestamp: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
        // Two overdue follow-ups for the badge.
        followUpDueAt: i < 2 ? DateTime.utc(2026, 11, 2) : null,
      ),
    );
  }
  return service;
}

Future<void> _pump(WidgetTester tester, CrmService service) async {
  await tester.pumpWidget(MyLittleCrmApp(service: service));
  await tester.pumpAndSettle();
}

void _view(
  WidgetTester tester,
  Size size,
  FakeViewPadding padding, {
  double textScale = 1,
}) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = padding
    ..viewPadding = padding;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

double _windowWidth(WidgetTester tester) =>
    tester.view.physicalSize.width / tester.view.devicePixelRatio;

void main() {
  testDuoWidgets(
    'closed Duo: tabs, badge, New, Back and the overflow in the column',
    (tester, duo) async {
      final service = await _service();
      await _pump(tester, service);
      final width = _windowWidth(tester);
      final columnLeft = width - duo.insets.right;

      // No bottom bar or floating button: they moved into the column.
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(SideTabBar), findsOneWidget);
      // Every action is there exactly once.
      expect(find.byTooltip('Add interaction'), findsOneWidget);
      expect(find.byTooltip('More'), findsOneWidget);
      expect(
        tester.getCenter(find.byTooltip('Add interaction')).dx,
        greaterThan(columnLeft),
      );
      expect(find.bySemanticsLabel('Follow-ups, 2 overdue'), findsOneWidget);
      expect(find.widgetWithText(Badge, '2'), findsOneWidget);

      // The list keeps out of the column.
      expect(
        tester.getRect(find.byType(RecentInteractionsList)).right,
        lessThanOrEqualTo(columnLeft),
      );

      // The tabs switch destinations.
      for (final label in ['Parties', 'Search', 'Follow-ups', 'Interactions']) {
        await tester.tap(find.bySemanticsLabel(RegExp('^$label')).last);
        await tester.pumpAndSettle();
      }
      expect(find.byType(RecentInteractionsList), findsOneWidget);

      // Back stands in the column on a pushed history; it returns once.
      await tester.tap(find.textContaining('Note 11'));
      await tester.pumpAndSettle();
      expect(find.byType(PartyHistoryScreen), findsOneWidget);
      final back = find.byTooltip('Back');
      expect(back, findsOneWidget);
      expect(tester.getCenter(back).dx, greaterThan(columnLeft));
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(PartyHistoryScreen), findsNothing);

      // The overflow keeps export and import.
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      expect(
        find.text('Export everything (JSON, not encrypted)'),
        findsOneWidget,
      );
      expect(find.text('Export everything (PDF report)'), findsOneWidget);
      expect(find.text('Import an export (empty ledger only)'), findsOneWidget);
      await tester.tap(find.text('Export everything (JSON, not encrypted)'));
      await tester.pumpAndSettle();
      expect(find.text('Export unencrypted file'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // New opens the editor, kept out of the column too.
      await tester.tap(find.byTooltip('Add interaction'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(InteractionEditor)).right,
        lessThanOrEqualTo(columnLeft),
      );
      expect(tester.takeException(), isNull);
    },
    simulators: const [DuoSimulator.closed],
  );

  testDuoWidgets(
    'open Duo on its side: the buttons stand in the column, under the clock',
    (tester, duo) async {
      await _pump(tester, await _service());
      final columnLeft = _windowWidth(tester) - duo.insets.right;
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byTooltip('More options'), findsNothing);
      final add = find.byTooltip('Add interaction');
      final more = find.byTooltip('More');
      final tabs = find.bySemanticsLabel(RegExp('^Parties'));
      for (final button in [add, more, tabs]) {
        expect(button, findsOneWidget);
        expect(tester.getCenter(button).dx, greaterThan(columnLeft));
      }
      expect(tester.getRect(add).bottom, lessThan(tester.getRect(more).top));
      expect(tester.getRect(more).bottom, lessThan(tester.getRect(tabs).top));

      // List and detail still sit side by side, clear of the column.
      await tester.tap(find.textContaining('Note 11'));
      await tester.pumpAndSettle();
      final detail = tester.getRect(find.byType(PartyHistoryScreen));
      expect(find.byType(RecentInteractionsList), findsOneWidget);
      expect(detail.right, lessThanOrEqualTo(columnLeft));
      await tester.tap(tabs);
      await tester.pumpAndSettle();
      expect(find.text('Filter parties'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    simulators: const [DuoSimulator.onItsSide],
  );

  testDuoWidgets(
    'the tabs stay clear of New and the overflow with the keyboard up',
    (tester, duo) async {
      await _pump(tester, await _service());
      await tester.tap(find.bySemanticsLabel(RegExp('^Search')).last);
      await tester.pumpAndSettle();
      final firstTab = find.bySemanticsLabel(RegExp('^Interactions')).last;
      final before = tester.getRect(firstTab);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(firstTab), before);
      expect(
        before.top,
        greaterThanOrEqualTo(tester.getRect(find.byTooltip('More')).bottom),
      );
      // The page itself still ends above the keyboard.
      expect(
        tester.getRect(find.byType(SearchScreen)).bottom,
        lessThanOrEqualTo(duo.window.height - 300),
      );
      expect(tester.takeException(), isNull);
    },
    simulators: const [DuoSimulator.closed, DuoSimulator.onItsSide],
  );

  testDuoWidgets('New is a coloured round button in the column', (
    tester,
    duo,
  ) async {
    await _pump(tester, await _service());
    final button = tester.widget<SideToolbarButton>(
      find.widgetWithIcon(SideToolbarButton, Icons.add),
    );
    final scheme = Theme.of(tester.element(find.byType(RecentInteractionsList)))
        .colorScheme;
    expect(button.backgroundColor, scheme.primary);
    expect(button.foregroundColor, scheme.onPrimary);
  }, simulators: const [DuoSimulator.closed, DuoSimulator.onItsSide]);

  testWidgets('a column on the left (the other side) is used the same way', (
    tester,
  ) async {
    _view(
      tester,
      const Size(466, 678),
      const FakeViewPadding(left: 84, bottom: 34),
    );
    await _pump(tester, await _service());
    expect(find.byType(NavigationBar), findsNothing);
    expect(
      tester.getCenter(find.byTooltip('Add interaction')).dx,
      lessThan(84),
    );
    expect(
      tester.getRect(find.byType(RecentInteractionsList)).left,
      greaterThanOrEqualTo(84),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('asymmetric insets without a column: plain bars, nothing under '
      'the inset', (tester) async {
    // A deep top and a one-sided inset (no status bar column): the bars stay.
    _view(
      tester,
      const Size(466, 678),
      const FakeViewPadding(left: 60, top: 70, bottom: 34),
    );
    await _pump(tester, await _service());
    expect(find.byType(SideTabBar), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Add interaction'), findsOneWidget);
    expect(
      tester.getRect(find.byType(RecentInteractionsList)).left,
      greaterThanOrEqualTo(60),
    );
    expect(
      tester.getRect(find.byType(FloatingActionButton)).left,
      greaterThanOrEqualTo(60),
    );
    await tester.tap(find.text('Add interaction'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(InteractionEditor)).left,
      greaterThanOrEqualTo(60),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('closed Duo at 200% text with long names: keyboard open, save '
      'once, and cancel saves nothing', (tester) async {
    _view(
      tester,
      DuoSimulator.closed.window,
      const FakeViewPadding(right: 84, bottom: 34),
      textScale: 2,
    );
    final service = await _service();
    await _pump(tester, service);
    for (final label in ['Parties', 'Search', 'Follow-ups', 'Interactions']) {
      await tester.tap(find.bySemanticsLabel(RegExp('^$label')).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
    await tester.tap(find.textContaining('Note 10'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    Future<void> openEditorWithKeyboard() async {
      await tester.tap(find.byTooltip('Add interaction'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('party-name')), _longName);
      await tester.enterText(find.byKey(const Key('summary')), 'Typed draft');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // Cancel (Back) with the keyboard up: nothing is saved.
    await openEditorWithKeyboard();
    await tester.binding.handlePopRoute(); // system Back / Escape
    await tester.pumpAndSettle();
    // The typed draft is unsaved, so Back asks first (#71).
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractionEditor), findsNothing);
    expect(await service.searchInteractions('Typed draft'), isEmpty);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    // Save stays reachable above the keyboard and saves exactly once.
    await openEditorWithKeyboard();
    final save = find.text('Save interaction');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(save).bottom,
      lessThanOrEqualTo(DuoSimulator.closed.window.height - 300),
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byType(InteractionEditor), findsNothing);
    expect(await service.searchInteractions('Typed draft'), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  for (final (name, size, padding) in const [
    ('iPhone', Size(390, 844), FakeViewPadding(top: 47, bottom: 34)),
    ('Android', Size(412, 915), FakeViewPadding(top: 24, bottom: 48)),
  ]) {
    testWidgets('$name phone keeps the bottom bar and floating button', (
      tester,
    ) async {
      _view(tester, size, padding);
      await _pump(tester, await _service());
      expect(find.byType(SideTabBar), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byType(DuoAppBar), findsNothing);
      expect(find.byTooltip('More options'), findsOneWidget);
      expect(
        tester.getRect(find.byType(RecentInteractionsList)).width,
        size.width,
      );
    });
  }
}
