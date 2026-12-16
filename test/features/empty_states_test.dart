import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';

// Empty and first-run states say what the place is for and what to do
// next (#70).

CrmService _empty() =>
    CrmService.inMemory(clock: FixedClock(DateTime.utc(2026, 11, 15, 12)));

void main() {
  testWidgets('empty Interactions explains itself, with one way to add', (
    tester,
  ) async {
    await tester.pumpWidget(MyLittleCrmApp(service: _empty()));
    await tester.pumpAndSettle();
    expect(find.text('No interactions yet'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    await tester.tap(find.text('Add interaction'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('party-name')), findsOneWidget);
  });

  testWidgets('Follow-ups gives an all-clear; Parties explains itself', (
    tester,
  ) async {
    await tester.pumpWidget(MyLittleCrmApp(service: _empty()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow-ups'));
    await tester.pumpAndSettle();
    expect(find.text('No outstanding follow-ups'), findsOneWidget);
    expect(find.textContaining("You're all caught up"), findsOneWidget);
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text('No parties yet'), findsOneWidget);
  });

  testWidgets('Search starts with a hint and says when nothing matches', (
    tester,
  ) async {
    final service = _empty();
    await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'Northwind Energy',
        summary: 'Disputed the bill',
      ),
    );
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Search your records'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'bill');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsNothing);
    expect(find.text('Disputed the bill'), findsOneWidget);
  });

  testWidgets('state changes do not animate when the platform asks for no '
      'animations', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(MyLittleCrmApp(service: _empty()));
    await tester.pump();
    await tester.pump();
    // No cross-fade: the empty state is fully shown without settling.
    final opacity = tester.widgetList<FadeTransition>(
      find.ancestor(
        of: find.text('No interactions yet'),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(opacity.every((f) => f.opacity.value == 1), isTrue);
  });
}
