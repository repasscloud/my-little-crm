import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/domain/settings.dart';
import 'package:my_little_crm/features/intro/intro.dart';
import 'package:my_little_crm/features/settings/settings.dart';

void main() {
  late MemorySettingsStore store;
  late int taps;

  setUp(() {
    store = MemorySettingsStore();
    taps = 0;
  });

  /// As main() does: the settings are loaded before anything is drawn.
  Future<void> open(WidgetTester tester, {bool enabled = true}) async {
    final settings = SettingsController(store);
    await settings.load();
    await tester.pumpWidget(
      IntroGate(
        key: UniqueKey(),
        settings: settings,
        enabled: enabled,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('The app'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final intro = find.byType(IntroScreen);

  testWidgets('is shown on the first open only, then gives way to the app', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(intro, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(intro, findsOneWidget);
    expect(find.bySemanticsLabel('RePass Cloud'), findsOneWidget);
    expect(find.bySemanticsLabel('The app'), findsNothing);
    expect(store.value.introSeen, isFalse);

    await tester.pumpAndSettle();
    expect(intro, findsNothing);
    expect(store.value.introSeen, isTrue);
    expect(find.bySemanticsLabel('The app'), findsOneWidget);
    await tester.tap(find.text('The app'));
    expect(taps, 1);

    await open(tester);
    expect(intro, findsNothing);
    semantics.dispose();
  });

  testWidgets('a tap skips it and does not reach the app underneath', (
    tester,
  ) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(tester.getCenter(intro));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(intro, findsNothing);
    expect(taps, 0);
    expect(store.value.introSeen, isTrue);
  });

  testWidgets('with reduced motion the logo still stays long enough to read', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(intro, findsOneWidget);
    expect(find.byType(Image), findsOneWidget, reason: 'no moving mark');
    await tester.pumpAndSettle();
    expect(intro, findsNothing);
  });

  testWidgets('the demo never shows it', (tester) async {
    await open(tester, enabled: false);
    expect(intro, findsNothing);
    expect(store.saves, 0);
  });
}
