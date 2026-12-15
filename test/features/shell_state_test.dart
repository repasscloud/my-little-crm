import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';
import 'package:my_little_crm/features/interactions/recent_interactions_list.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/search/search_screen.dart';
import 'package:my_little_crm/features/shell/shell_state.dart';

// Synthetic window widths: regression fixtures for the breakpoints only, not
// a claim about any real device (#64). Real Duo/iPad/desktop evidence is
// recorded separately (#7).
const _height = 844.0;

Future<void> _resize(WidgetTester tester, num width) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width.toDouble(), _height);
  await tester.pumpAndSettle();
}

Future<CrmService> _service() async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime.utc(2026, 11, 15, 12)),
  );
  for (var i = 0; i < 30; i++) {
    await service.createInteraction(
      CreateInteractionCommand(
        partyName: ['Northwind', 'Acme Rentals', 'Harbour Bank'][i % 3],
        summary: 'Note ${i.toString().padLeft(2, '0')}',
        timestamp: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
      ),
    );
  }
  return service;
}

Future<void> _start(
  WidgetTester tester,
  CrmService service,
  double width,
) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width.toDouble(), _height);
  await tester.pumpWidget(MyLittleCrmApp(service: service));
  await tester.pumpAndSettle();
}

ScrollPosition _listPosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: find.byType(RecentInteractionsList),
        matching: find.byType(Scrollable),
      ),
    )
    .position;

/// Every party history in the tree, including ones under other routes.
int _histories() =>
    find.byType(PartyHistoryScreen, skipOffstage: false).evaluate().length;

bool _selected(WidgetTester tester, Finder text) => tester
    .widget<ListTile>(find.ancestor(of: text, matching: find.byType(ListTile)))
    .selected;

void main() {
  _followsMovedInteraction();

  testWidgets('one app keeps destination, selection and scroll across '
      '390 → 600 → 900 → 599 → 390 and the 839/840 boundary', (tester) async {
    final service = await _service();
    await _start(tester, service, 390);
    expect(find.byType(NavigationBar), findsOneWidget);

    _listPosition(tester).jumpTo(700);
    // Far enough down that "Note 20" sits mid-screen, clear of the FAB.
    await tester.pumpAndSettle();
    await tester.tap(find.text('Note 20'));
    await tester.pumpAndSettle();
    // Compact: the history is pushed, with the interaction marked.
    expect(find.byType(BackButton), findsOneWidget);
    expect(_histories(), 1);
    expect(_selected(tester, find.text('Note 20')), isTrue);

    for (final width in [600.0, 599, 600, 839]) {
      await _resize(tester, width);
      expect(find.byType(BackButton), findsOneWidget, reason: '$width');
      expect(_histories(), 1, reason: '$width');
    }

    // Expanded: the pushed route gives way to the detail pane.
    await _resize(tester, 840);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(_histories(), 1);
    expect(find.text('Note 20'), findsNWidgets(2)); // list + detail
    expect(_selected(tester, find.text('Note 20').first), isTrue);
    expect(_selected(tester, find.text('Note 20').last), isTrue);
    expect(_listPosition(tester).pixels, 700);

    await _resize(tester, 900);
    expect(_histories(), 1);
    expect(_listPosition(tester).pixels, 700);

    // Narrow again: the same record is pushed once, Back returns to the list.
    await _resize(tester, 599);
    expect(find.byType(BackButton), findsOneWidget);
    expect(_histories(), 1);
    await _resize(tester, 390);
    expect(find.byType(BackButton), findsOneWidget);
    expect(_histories(), 1);
    expect(_selected(tester, find.text('Note 20')), isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);
    expect(_histories(), 0);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    expect(_listPosition(tester).pixels, 700);

    // Back cleared the selection, so widening shows the placeholder.
    await _resize(tester, 900);
    expect(
      find.text('Select an interaction to see it in its party history'),
      findsOneWidget,
    );
    expect(_histories(), 0);
  });

  testWidgets('parties destination and selection survive resizes', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, 900);
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Harbour Bank'));
    await tester.pumpAndSettle();
    expect(find.text('Harbour Bank'), findsNWidgets(2)); // list + app bar

    await _resize(tester, 390);
    expect(
      tester
          .widget<NavigationBar>(
            find.byType(NavigationBar, skipOffstage: false),
          )
          .selectedIndex,
      2,
    );
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Harbour Bank'), findsOneWidget); // pushed app bar
    expect(_histories(), 1);

    await _resize(tester, 900);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Harbour Bank'), findsNWidgets(2));
    expect(_histories(), 1);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex,
      2,
    );
  });

  testWidgets('search query, results and focus survive resizes', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, 390);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    // Matches are newest first, so "Note 18" is on screen.
    await tester.enterText(find.byType(TextField), 'Note 1');
    await tester.pumpAndSettle();
    final searchField = find.descendant(
      of: find.byType(SearchScreen),
      matching: find.byType(EditableText),
    );
    bool focused() =>
        tester.widget<EditableText>(searchField).focusNode.hasFocus;
    expect(focused(), isTrue);
    expect(find.text('Note 18'), findsOneWidget);

    for (final width in [600.0, 900, 599, 390]) {
      await _resize(tester, width);
      expect(find.text('Note 1'), findsOneWidget, reason: '$width');
      expect(find.text('Note 18'), findsOneWidget, reason: '$width');
      expect(focused(), isTrue, reason: '$width');
    }

    // The query also outlives a trip to another destination.
    await tester.tap(find.text('Interactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Note 1'), findsOneWidget);
    expect(find.text('Note 18'), findsOneWidget);
  });

  testWidgets('an open editor keeps its draft across 599/600 and 840, and '
      'saves once', (tester) async {
    final service = await _service();
    await _start(tester, service, 390);
    await tester.tap(find.text('Add interaction'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.enterText(find.byKey(const Key('party-name')), 'Kestrel Ltd');
    await tester.enterText(find.byKey(const Key('summary')), 'Draft notes');
    final editor = tester.state(find.byType(InteractionEditor));
    bool summaryFocused() => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(const Key('summary')),
            matching: find.byType(EditableText),
          ),
        )
        .focusNode
        .hasFocus;
    expect(summaryFocused(), isTrue);

    for (final (width, dialog) in [
      (599.0, false),
      (600.0, true),
      (840.0, true),
      (900.0, true),
      (599.0, false),
      (390.0, false),
    ]) {
      await _resize(tester, width);
      expect(find.byType(Dialog), dialog ? findsOneWidget : findsNothing);
      expect(find.byType(BottomSheet), dialog ? findsNothing : findsOneWidget);
      expect(find.text('Kestrel Ltd'), findsOneWidget, reason: '$width');
      expect(find.text('Draft notes'), findsOneWidget, reason: '$width');
      // The same editor State throughout: nothing was rebuilt from scratch.
      expect(tester.state(find.byType(InteractionEditor)), same(editor));
      expect(summaryFocused(), isTrue, reason: '$width');
    }

    await tester.ensureVisible(find.text('Save interaction'));
    await tester.tap(find.text('Save interaction'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractionEditor), findsNothing);
    expect(await service.searchInteractions('Draft notes'), hasLength(1));
    expect((await service.snapshot()).interactions, hasLength(31));
  });

  testWidgets('the editor sheet still closes with a downward drag', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, 390);
    await tester.tap(find.text('Add interaction'));
    await tester.pumpAndSettle();
    await tester.fling(
      find.text('New interaction'),
      const Offset(0, 400),
      1500,
    );
    await tester.pumpAndSettle();
    expect(find.byType(InteractionEditor), findsNothing);
    expect((await service.snapshot()).interactions, hasLength(30));
  });

  testWidgets('an editor over the pushed history stays on top when the '
      'window widens and narrows', (tester) async {
    final service = await _service();
    await _start(tester, service, 390);
    await tester.tap(find.text('Note 29'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Note 29')); // in the history: edit it
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('summary')), 'Note 29 edited');

    // Widening removes the pushed history under the editor, not the editor.
    await _resize(tester, 900);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Note 29 edited'), findsOneWidget);
    expect(_histories(), 1); // the detail pane only

    // Narrowing with the editor open must not push a history over it.
    await _resize(tester, 390);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Note 29 edited'), findsOneWidget);
    expect(_histories(), 0);

    await tester.ensureVisible(find.text('Save interaction'));
    await tester.tap(find.text('Save interaction'));
    await tester.pumpAndSettle();
    // Once the editor closes, the selected party's history is pushed once.
    expect(find.byType(BackButton), findsOneWidget);
    expect(_histories(), 1);
    expect(find.text('Note 29 edited'), findsOneWidget);
    expect(await service.searchInteractions('edited'), hasLength(1));
    expect((await service.snapshot()).interactions, hasLength(30));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_histories(), 0);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('deleted or merged-away selections are cleared', (tester) async {
    final service = await _service();
    await _start(tester, service, 900);
    final parties = {for (final p in await service.parties.list()) p.name: p};

    // Select a party, then an interaction of a different party.
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acme Rentals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Note 29')); // Harbour Bank
    await tester.pumpAndSettle();
    expect(_histories(), 1);

    // Deleting the selected interaction clears the mark, not the party.
    final note29 = (await service.searchInteractions('Note 29')).single;
    await service.deleteInteraction(note29.id);
    await tester.pumpAndSettle();
    expect(find.text('Note 29'), findsNothing);
    expect(find.text('Harbour Bank'), findsWidgets); // detail still shown
    expect(_histories(), 1);

    // The Parties selection is deleted while not shown: cleared.
    await service.deleteParty(parties['Acme Rentals']!.id);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text('Select a party to see its history'), findsOneWidget);
    expect(find.text('Acme Rentals'), findsNothing);

    // The shown party is merged away: the pane follows the merge target.
    await tester.tap(find.text('Interactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Party actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Merge into another party'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Northwind'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Merge'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar).evaluate().length, 2);
    expect(
      find.descendant(
        of: find.byType(PartyHistoryScreen),
        matching: find.text('Northwind'),
      ),
      findsOneWidget,
    );

    // Deleting the shown party clears the pane; narrowing pushes nothing.
    await tester.tap(find.byTooltip('Party actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete party'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Delete party and'));
    await tester.pumpAndSettle();
    expect(
      find.text('Select an interaction to see it in its party history'),
      findsOneWidget,
    );
    await _resize(tester, 390);
    expect(find.byType(BackButton), findsNothing);
    expect(_histories(), 0);
  });

  testWidgets('a merge in the pushed history keeps a single route', (
    tester,
  ) async {
    final service = await _service();
    await _start(tester, service, 390);
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acme Rentals'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Party actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Merge into another party'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Northwind'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Merge'));
    await tester.pumpAndSettle();
    expect(find.text('Northwind'), findsOneWidget); // pushed app bar
    expect(_histories(), 1);

    await _resize(tester, 900);
    expect(_histories(), 1);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Northwind'), findsNWidgets(2)); // list + app bar

    await _resize(tester, 390);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_histories(), 0);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Acme Rentals'), findsNothing);
  });
}

void _followsMovedInteraction() {
  for (final shown in [false, true]) {
    test('the selected interaction is followed to the party it moves to '
        '(${shown ? 'detail shown' : 'detail hidden'})', () async {
      final service = await _service();
      final state = ShellState(service);
      addTearDown(state.dispose);
      final note = (await service.searchInteractions('Note 03')).single;
      final from = (await service.parties.get(note.partyId))!;
      state.selectInteraction(from, note.id);

      await service.updateInteraction(
        UpdateInteractionCommand(
          interaction: note,
          summary: note.summary,
          targetPartyName: 'Harbour Bank',
        ),
      );
      await state.verifySelections(
        displayed: {if (shown) ShellDestination.interactions},
      );

      expect(from.name, isNot('Harbour Bank'));
      expect(await service.parties.get(from.id), isNotNull);
      expect(state.interactionParty?.name, 'Harbour Bank');
      expect(state.selectedInteraction, note.id);
    });
  }
}
