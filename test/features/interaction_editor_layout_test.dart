import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/theme/app_theme.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';

void main() {
  for (final size in const [Size(644, 600), Size(1000, 900), Size(390, 844)]) {
    testWidgets('editor fields are spaced apart at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final service = CrmService(
        parties: MemoryPartyRepository(),
        interactions: MemoryInteractionRepository(),
        clock: FixedClock(DateTime.utc(2026, 12, 15, 12)),
      );
      final existing = await service.createInteraction(
        CreateInteractionCommand(
          partyName: 'Red Energy',
          summary: 'Payment of gas bill.\nReceipt ID: 123\nPaid in full',
          timestamp: DateTime.utc(2026, 12, 15, 10),
          method: CommunicationMethod.other,
          referenceNumbers: const ['123'],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => editInteraction(
                  context,
                  service,
                  existing: existing,
                  partyName: 'Red Energy',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Outlined fields put their label on the border, so touching fields
      // draw labels over the field or helper text above.
      final fields = find.byType(InputDecorator);
      expect(fields, findsNWidgets(6));
      final rects = [for (var i = 0; i < 6; i++) tester.getRect(fields.at(i))];
      for (final (i, a) in rects.indexed) {
        for (final b in rects.skip(i + 1)) {
          expect(
            a.inflate(AppSpace.m - 0.1).overlaps(b),
            isFalse,
            reason: '$a is too close to $b',
          );
        }
      }

      // In a dialog, Save and Delete show without scrolling.
      if (size.width >= editorDialogMinWidth) {
        expect(find.text('Save interaction').hitTestable(), findsOneWidget);
        expect(find.text('Delete interaction').hitTestable(), findsOneWidget);
      }
    });
  }

  // Everything on a new interaction shows without scrolling.
  for (final (platform, size) in const [
    (TargetPlatform.macOS, Size(800, 572)),
    (TargetPlatform.macOS, Size(1100, 772)),
    (TargetPlatform.windows, Size(1264, 681)),
    (TargetPlatform.iOS, Size(390, 844)),
  ]) {
    testWidgets('the whole form fits $platform at $size', (tester) async {
      // For real, not just in the theme: spacing is tighter on a computer.
      debugDefaultTargetPlatformOverride = platform;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    editInteraction(context, CrmService.inMemory()),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('fields')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(find.text('Add follow-up date').hitTestable(), findsOneWidget);
      expect(find.text('Save interaction').hitTestable(), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
