import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';
import 'package:my_little_crm/features/interactions/recent_interactions_list.dart';

/// Serves the first page, then fails every later page until [failMore] is
/// cleared, counting each page request.
class _FlakyInteractions extends MemoryInteractionRepository {
  bool failMore = true;
  int laterPageCalls = 0;
  @override
  Future<List<InteractionEntry>> recent({
    int limit = 50,
    RecentCursor? after,
  }) async {
    if (after != null) {
      laterPageCalls++;
      if (failMore) throw StateError('Storage unavailable');
    }
    return super.recent(limit: limit, after: after);
  }
}

void main() {
  testWidgets('a failed "load more" stops retrying, says so and offers Retry '
      '(#83)', (tester) async {
    final interactions = _FlakyInteractions();
    final service = CrmService(
      parties: MemoryPartyRepository(),
      interactions: interactions,
      clock: FixedClock(DateTime.utc(2026, 11, 15, 12)),
    );
    for (var i = 0; i < 8; i++) {
      await service.createInteraction(
        CreateInteractionCommand(
          partyName: 'Northwind',
          summary: 'Note $i',
          timestamp: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
        ),
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecentInteractionsList(
            service: service,
            onOpen: (_) {},
            pageSize: 3,
          ),
        ),
      ),
    );
    // Many frames: the old code rescheduled the page after every frame.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(interactions.laterPageCalls, 1);
    expect(find.text("Couldn't load more"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Scrolling does not retry on its own either.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(interactions.laterPageCalls, 1);

    // Retry asks again; once storage is back the rest of the list loads.
    interactions.failMore = false;
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load more"), findsNothing);
    await tester.scrollUntilVisible(find.text('Note 0'), 200);
    expect(find.text('Note 0'), findsOneWidget);
    expect(interactions.laterPageCalls, lessThanOrEqualTo(4));
  });
}
