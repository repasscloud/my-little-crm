import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/follow_ups/follow_ups_screen.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';
import 'package:my_little_crm/features/parties/party_list_screen.dart';
import 'package:my_little_crm/features/search/search_screen.dart';
import 'package:my_little_crm/features/shell/shell_shortcuts.dart';

// Desktop keyboard shortcuts and the editor's unsaved-changes guard (#71).
// Synthetic window sizes and fictional records only.

final _desktops = TargetPlatformVariant(const {
  TargetPlatform.macOS,
  TargetPlatform.windows,
});

bool get _apple => defaultTargetPlatform == TargetPlatform.macOS;

Future<CrmService> _service() async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime(2026, 11, 15, 12)),
  );
  // Distinct times, so the home list's order (newest first) is fixed.
  for (final (party, summary, hour) in [
    ('Northwind Energy', 'Disputed the bill', 10),
    ('Bluegum Insurance', 'Claim lodged', 9),
  ]) {
    await service.createInteraction(
      CreateInteractionCommand(
        partyName: party,
        summary: summary,
        timestamp: DateTime(2026, 11, 14, hour),
      ),
    );
  }
  return service;
}

Future<CrmService> _start(WidgetTester tester, {double width = 1280}) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  final service = await _service();
  await tester.pumpWidget(MyLittleCrmApp(service: service));
  await tester.pumpAndSettle();
  return service;
}

/// Command (Apple) or Control (elsewhere) plus [key].
Future<void> _chord(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool? command,
}) async {
  final modifier = (command ?? _apple)
      ? LogicalKeyboardKey.metaLeft
      : LogicalKeyboardKey.controlLeft;
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(modifier);
  await tester.pumpAndSettle();
}

Future<void> _escape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

TextField _searchField(WidgetTester tester) => tester.widget<TextField>(
  find.descendant(
    of: find.byType(SearchScreen),
    matching: find.byType(TextField),
  ),
);

void main() {
  tearDown(() => debugWebOverride = null);

  testWidgets('Command/Control+N opens one editor, also when held or '
      'pressed again', (tester) async {
    await _start(tester);
    await _chord(tester, LogicalKeyboardKey.keyN);
    expect(find.byType(InteractionEditor), findsOneWidget);
    await _chord(tester, LogicalKeyboardKey.keyN);
    expect(find.byType(InteractionEditor), findsOneWidget);
    // Typing in the multi-line summary: the shortcut still does not stack.
    await tester.enterText(find.byKey(const Key('summary')), 'Line one');
    await _chord(tester, LogicalKeyboardKey.keyN);
    expect(find.byType(InteractionEditor), findsOneWidget);
  }, variant: _desktops);

  testWidgets('the other platform\'s modifier does nothing', (tester) async {
    await _start(tester);
    await _chord(tester, LogicalKeyboardKey.keyN, command: !_apple);
    expect(find.byType(InteractionEditor), findsNothing);
    await _chord(tester, LogicalKeyboardKey.keyF, command: !_apple);
    expect(find.byType(SearchScreen), findsNothing);
  }, variant: _desktops);

  testWidgets('Command/Control+F goes to Search and focuses the field', (
    tester,
  ) async {
    await _start(tester);
    await _chord(tester, LogicalKeyboardKey.keyF);
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(_searchField(tester).focusNode!.hasFocus, isTrue);
    // Again after moving away, when the search screen is kept.
    await _chord(tester, LogicalKeyboardKey.digit1);
    await _chord(tester, LogicalKeyboardKey.keyF);
    expect(_searchField(tester).focusNode!.hasFocus, isTrue);
  }, variant: _desktops);

  testWidgets('Command/Control+1 to 4 pick the destinations', (tester) async {
    await _start(tester);
    for (final (key, screen) in [
      (LogicalKeyboardKey.digit2, FollowUpsScreen),
      (LogicalKeyboardKey.digit3, PartyListScreen),
      (LogicalKeyboardKey.digit4, SearchScreen),
    ]) {
      await _chord(tester, key);
      expect(find.byType(screen), findsOneWidget);
    }
    await _chord(tester, LogicalKeyboardKey.digit1);
    expect(find.text('Disputed the bill'), findsOneWidget);
  }, variant: _desktops);

  testWidgets('shortcuts work from a pushed history and leave it', (
    tester,
  ) async {
    await _start(tester, width: 500);
    await tester.tap(find.text('Northwind Energy'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    await _chord(tester, LogicalKeyboardKey.keyF);
    expect(find.byType(BackButton), findsNothing);
    expect(_searchField(tester).focusNode!.hasFocus, isTrue);

    await _chord(tester, LogicalKeyboardKey.digit1);
    await tester.tap(find.text('Northwind Energy'));
    await tester.pumpAndSettle();
    // Escape in a pushed history goes back.
    await _escape(tester);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(PartyHistoryScreen), findsNothing);
  }, variant: _desktops);

  testWidgets('Escape closes the nearest thing first: editor, then the '
      'detail selection; and search text', (tester) async {
    await _start(tester);
    await tester.tap(find.text('Northwind Energy'));
    await tester.pumpAndSettle();
    expect(find.byType(PartyHistoryScreen), findsOneWidget);

    await _chord(tester, LogicalKeyboardKey.keyN);
    await _escape(tester); // the editor (unchanged) closes…
    expect(find.byType(InteractionEditor), findsNothing);
    expect(find.byType(PartyHistoryScreen), findsOneWidget); // …not the pane
    await _escape(tester); // then the selection
    expect(find.byType(PartyHistoryScreen), findsNothing);
    expect(
      find.text('Select an interaction to see it in its party history'),
      findsOneWidget,
    );
    await _escape(tester); // nothing left: no change, no error
    expect(tester.takeException(), isNull);

    await _chord(tester, LogicalKeyboardKey.keyF);
    await tester.enterText(find.byType(TextField), 'bill');
    await tester.pumpAndSettle();
    expect(find.text('Disputed the bill'), findsOneWidget);
    await _escape(tester);
    expect(_searchField(tester).controller!.text, isEmpty);
    expect(find.text('Search your records'), findsOneWidget);
  }, variant: _desktops);

  testWidgets('focus returns to the control that opened the editor', (
    tester,
  ) async {
    await _start(tester);
    final fab = Focus.of(tester.element(find.byIcon(Icons.add)));
    fab.requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(InteractionEditor), findsOneWidget);
    expect(fab.hasFocus, isFalse);
    await _escape(tester);
    expect(find.byType(InteractionEditor), findsNothing);
    expect(fab.hasFocus, isTrue);

    // And to a history row opened with the keyboard.
    await tester.tap(find.text('Northwind Energy'));
    await tester.pumpAndSettle();
    final row = Focus.of(
      tester.element(
        find.descendant(
          of: find.byType(PartyHistoryScreen),
          matching: find.text('Disputed the bill'),
        ),
      ),
    );
    row.requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Edit interaction'), findsOneWidget);
    await _escape(tester);
    expect(row.hasFocus, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('tooltips and the menu show the shortcuts on desktops', (
    tester,
  ) async {
    await _start(tester);
    final hint = _apple ? '⌘N' : 'Ctrl+N';
    expect(find.byTooltip('Add interaction ($hint)'), findsOneWidget);
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    expect(find.text(_apple ? '⌘F' : 'Ctrl+F'), findsOneWidget);
    await tester.tap(find.text('Keyboard shortcuts'));
    await tester.pumpAndSettle();
    expect(find.text('Esc'), findsOneWidget);
  }, variant: _desktops);

  testWidgets('no hints on phones', (tester) async {
    await _start(tester, width: 390);
    expect(find.byTooltip(RegExp('Ctrl|⌘')), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  test('the web demo leaves Command/Control shortcuts to the browser', () {
    debugWebOverride = true;
    for (final platform in TargetPlatform.values) {
      // Only Escape, which acts inside the app.
      expect(shellShortcuts(platform).values, [const ShellEscapeIntent()]);
      expect(showsShortcutHints(platform), isFalse);
    }
    debugWebOverride = false;
    expect(shellShortcuts(TargetPlatform.macOS), isNotEmpty);
    expect(
      shellShortcuts(TargetPlatform.macOS).keys
          .cast<SingleActivator>()
          .where((a) => a.trigger != LogicalKeyboardKey.escape)
          .every((a) => a.meta && !a.control && !a.includeRepeats),
      isTrue,
    );
    expect(
      shellShortcuts(TargetPlatform.windows).keys
          .cast<SingleActivator>()
          .where((a) => a.trigger != LogicalKeyboardKey.escape)
          .every((a) => a.control && !a.meta),
      isTrue,
    );
  });

  testWidgets('in the web demo Command/Control+N does nothing', (tester) async {
    debugWebOverride = true;
    await _start(tester);
    await _chord(tester, LogicalKeyboardKey.keyN);
    expect(find.byType(InteractionEditor), findsNothing);
    await _escape(tester);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('Tab and the arrow keys move through the list rows, then on '
      'to the detail pane', (tester) async {
    await _start(tester);
    FocusNode rowFocus(String summary) =>
        Focus.of(tester.element(find.text(summary).first));
    await tester.tap(find.text('Northwind Energy'));
    await tester.pumpAndSettle();
    rowFocus('Disputed the bill').requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(rowFocus('Claim lodged').hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(rowFocus('Disputed the bill').hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(rowFocus('Claim lodged').hasFocus, isTrue);
    // Past the last row, Tab leaves the list for the detail pane.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(
      find
          .ancestor(
            of: find.byElementPredicate((e) => e == focused),
            matching: find.byType(PartyHistoryScreen),
          )
          .evaluate(),
      isNotEmpty,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
