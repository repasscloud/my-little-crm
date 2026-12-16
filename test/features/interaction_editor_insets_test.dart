import 'dart:async';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:iphone_duo/testing.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';

void main() {
  // Regression for #22: on Android (edge-to-edge) the editor sheet's Save
  // button was drawn underneath the system navigation bar.
  testWidgets('editor sheet keeps Save above the system navigation bar', (
    tester,
  ) async {
    const navBarHeight = 48.0;
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 2408);
    tester.view.padding = const FakeViewPadding(bottom: navBarHeight * 3);
    tester.view.viewPadding = const FakeViewPadding(bottom: navBarHeight * 3);
    addTearDown(tester.view.reset);

    final service = CrmService(
      parties: MemoryPartyRepository(),
      interactions: MemoryInteractionRepository(),
      clock: FixedClock(DateTime.utc(2026)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => editInteraction(context, service),
              child: const Text('Add'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    // Scroll to the very end of the sheet.
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();

    final screenHeight = tester.view.physicalSize.height / 3;
    final save = tester.getRect(find.text('Save interaction'));
    final button = tester.getRect(
      find.ancestor(
        of: find.text('Save interaction'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(save.bottom, lessThanOrEqualTo(screenHeight - navBarHeight));
    expect(button.bottom, lessThanOrEqualTo(screenHeight - navBarHeight));
  });

  group('keyboard bar and folds (#67)', () {
    late ValueNotifier<DuoDevice> device;
    late _GatedInteractions interactions;
    late CrmService service;

    // Made inside each test (not in setUp), so the gated save resolves in
    // the test's fake-async zone.
    void setUpService() {
      device = ValueNotifier(DuoDevice.unknown);
      interactions = _GatedInteractions();
      service = CrmService(
        parties: MemoryPartyRepository(),
        interactions: interactions,
        clock: FixedClock(DateTime.utc(2026, 11, 15, 12)),
      );
    }

    /// The editor in a window that reports [device] as `DuoScope` would.
    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        ValueListenableBuilder<DuoDevice>(
          valueListenable: device,
          builder: (context, value, _) => MaterialApp(
            builder: (context, child) => BarEdgeScope.of(
              MediaQuery.of(context),
              device: value,
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => editInteraction(context, service),
                  child: const Text('Add'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
    }

    /// An on-screen keyboard [height] points tall (0: none).
    Future<void> keyboard(WidgetTester tester, double height) async {
      tester.view.viewInsets = FakeViewPadding(
        bottom: height * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
    }

    final bar = find.byKey(const Key('editor-keyboard-bar'));
    Finder inBar(String label) =>
        find.descendant(of: bar, matching: find.text(label));
    Rect dialogRect(WidgetTester tester) => tester.getRect(
      find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first,
    );

    testWidgets('the bar shows above an on-screen keyboard and goes with it', (
      tester,
    ) async {
      setUpService();
      DuoSimulator.phone.applyTo(tester);
      await open(tester);
      expect(bar, findsNothing);
      await tester.tap(find.byKey(const Key('summary')));
      await keyboard(tester, 336);
      expect(bar, findsOneWidget);
      final barRect = tester.getRect(bar);
      expect(barRect.bottom, lessThanOrEqualTo(844 - 336 + 0.01));
      // The focused field stays in view, above the bar.
      final summary = tester.getRect(find.byKey(const Key('summary')));
      expect(summary.bottom, lessThanOrEqualTo(barRect.top));
      expect(summary.top, greaterThanOrEqualTo(0));

      await keyboard(tester, 0);
      expect(bar, findsNothing);
      expect(find.text('Save interaction'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final duo in const [
      DuoSimulator.phone,
      DuoSimulator.closed,
      DuoSimulator.onItsSide,
      DuoSimulator.upright,
    ]) {
      for (final key in const ['party-name', 'summary', 'phone-number']) {
        testWidgets('the keyboard stays up for $key on $duo', (tester) async {
          setUpService();
          duo.applyTo(tester);
          device.value = duo.device;
          await open(tester);
          final field = find.byWidgetPredicate(
            (w) => w is TextFormField && (w.key as ValueKey?)?.value == key,
          );
          final text = find.descendant(
            of: field,
            matching: find.byType(EditableText),
          );
          await tester.ensureVisible(field);
          await tester.pumpAndSettle();
          await tester.tap(field);
          await tester.pump();
          final before = tester.state(text);
          // It rises a little at a time, and goes the same way.
          for (final height in const [20.0, 150.0, 300.0]) {
            await keyboard(tester, height);
            // The same field, still focused: rebuilding it closed the
            // keyboard as soon as it opened.
            expect(tester.state(text), same(before));
            expect(tester.testTextInput.isVisible, isTrue);
          }
          tester.testTextInput.enterText('Typed');
          await tester.pumpAndSettle();
          expect(tester.widget<EditableText>(text).controller.text, 'Typed');
          await keyboard(tester, 0);
          expect(tester.state(text), same(before));
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('open flat on its side: the editor is wide, across the fold', (
      tester,
    ) async {
      setUpService();
      DuoSimulator.onItsSide.applyTo(tester);
      device.value = DuoSimulator.onItsSide.device;
      await open(tester);
      final rect = dialogRect(tester);
      expect(rect.width, greaterThan(700));
      expect(rect.right, lessThanOrEqualTo(951 - 84));
      // Two fields to a row.
      expect(
        tester.getRect(find.byKey(const ValueKey('field-method'))).top,
        tester.getRect(find.byKey(const ValueKey('field-party'))).top,
      );
    });

    testWidgets('a hardware keyboard (no inset) gets no bar', (tester) async {
      setUpService();
      DuoSimulator.phone.applyTo(tester);
      await open(tester);
      await tester.enterText(find.byKey(const Key('summary')), 'Typed');
      await tester.pumpAndSettle();
      expect(bar, findsNothing);
    });

    testWidgets('Save in the bar runs the form validation and shows the '
        'field to fix', (tester) async {
      setUpService();
      DuoSimulator.phone.applyTo(tester);
      await open(tester);
      await tester.enterText(find.byKey(const Key('summary')), 'No party');
      await keyboard(tester, 336);
      await tester.tap(inBar('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractionEditor), findsOneWidget);
      expect(interactions.saves, 0);
      final message = tester.getRect(find.text('Enter a company or person'));
      expect(message.top, greaterThanOrEqualTo(0));
      expect(message.bottom, lessThanOrEqualTo(tester.getRect(bar).top));
    });

    testWidgets('Save tapped twice saves once', (tester) async {
      setUpService();
      DuoSimulator.phone.applyTo(tester);
      await open(tester);
      await tester.enterText(find.byKey(const Key('party-name')), 'Northwind');
      await tester.enterText(find.byKey(const Key('summary')), 'Twice');
      await keyboard(tester, 336);
      await tester.tap(inBar('Save'));
      await tester.pump();
      await tester.tap(inBar('Save'), warnIfMissed: false);
      await tester.pump();
      expect(interactions.saves, 1);
      interactions.release.complete();
      await tester.pumpAndSettle();
      expect(find.byType(InteractionEditor), findsNothing);
      expect(interactions.saves, 1);
    });

    testWidgets('Follow-up and Done in the bar', (tester) async {
      setUpService();
      DuoSimulator.phone.applyTo(tester);
      await open(tester);
      await tester.tap(find.byKey(const Key('summary')));
      await keyboard(tester, 336);
      await tester.tap(inBar('Follow-up'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Follow-up:'), findsOneWidget);
      await tester.tap(find.byKey(const Key('summary')));
      await tester.pump();
      await tester.tap(inBar('Done'));
      await tester.pumpAndSettle();
      final focus = FocusManager.instance.primaryFocus;
      expect(focus?.context?.widget, isNot(isA<EditableText>()));
    });

    testWidgets('no fold reported: the dialog sits where it always has', (
      tester,
    ) async {
      setUpService();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(669, 951);
      addTearDown(tester.view.reset);
      await open(tester);
      final rect = dialogRect(tester);
      expect(rect.center.dx, moreOrLessEquals(669 / 2, epsilon: 1));
      expect(rect.center.dy, moreOrLessEquals(951 / 2, epsilon: 1));
    });

    testWidgets('folding mid-edit moves the form above the fold, keeping the '
        'draft; the keyboard stays below it', (tester) async {
      setUpService();
      DuoSimulator.upright.applyTo(tester);
      await open(tester);
      final fold = DuoSimulator.foldAcross.frame;
      await tester.enterText(find.byKey(const Key('summary')), 'Draft');
      await tester.pumpAndSettle();
      // iOS says nothing yet: centred, across the fold.
      expect(dialogRect(tester).overlaps(fold), isTrue);

      device.value = DuoSimulator.tabletop.device;
      await tester.pumpAndSettle();
      expect(dialogRect(tester).bottom, lessThanOrEqualTo(fold.top));
      expect(find.text('Draft'), findsOneWidget);

      // A keyboard up to the fold: the form stays put, the bar shows above
      // the fold, and nothing pads for the keyboard twice.
      final before = dialogRect(tester);
      await keyboard(tester, 400);
      expect(dialogRect(tester), before);
      expect(tester.getRect(bar).bottom, lessThanOrEqualTo(fold.top));
      // A keyboard taller than the part under the fold pushes it up.
      await keyboard(tester, 600);
      expect(dialogRect(tester).bottom, lessThanOrEqualTo(951 - 600));
      expect(tester.takeException(), isNull);

      // Opened flat again (the fold stays a region to keep off).
      device.value = DuoSimulator.upright.device;
      await tester.pumpAndSettle();
      expect(find.text('Draft'), findsOneWidget);
    });

    testWidgets('a fold down the window: the end half', (tester) async {
      setUpService();
      DuoSimulator.book.applyTo(tester);
      device.value = DuoSimulator.book.device;
      await open(tester);
      final rect = dialogRect(tester);
      expect(
        rect.left,
        greaterThanOrEqualTo(DuoSimulator.foldDown.frame.right),
      );
      expect(rect.right, lessThanOrEqualTo(951 - 84));
    });

    testWidgets('an Android fold across the window (display features)', (
      tester,
    ) async {
      setUpService();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(700, 900)
        ..displayFeatures = [
          const DisplayFeature(
            bounds: Rect.fromLTWH(0, 450, 700, 0),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
      addTearDown(tester.view.reset);
      await open(tester);
      expect(dialogRect(tester).bottom, lessThanOrEqualTo(450));
    });
  });
}

/// Holds every save until [release] completes, counting them.
class _GatedInteractions extends MemoryInteractionRepository {
  final release = Completer<void>();
  int saves = 0;
  @override
  Future<Interaction> save(Interaction value) async {
    saves++;
    await release.future;
    return super.save(value);
  }
}
