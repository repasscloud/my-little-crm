// Readable method and follow-up status labels in the UI (#85).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/parties/party_history_screen.dart';

Future<(CrmService, Party)> _service() async {
  final service = CrmService.inMemory(
    clock: FixedClock(DateTime.utc(2026, 11, 16, 2)),
  );
  final party = await service.parties.findOrCreate('BrightSure');
  await service.interactions.save(
    Interaction(
      id: 'sms',
      partyId: party.id,
      summary: 'Texted the renewal desk',
      timestamp: DateTime.utc(2026, 11, 10, 3),
      createdAt: DateTime.utc(2026, 11, 10, 3),
      method: CommunicationMethod.sms,
      followUp: FollowUp(
        dueAt: DateTime.utc(2026, 11, 12),
        status: FollowUpStatus.completed,
      ),
    ),
  );
  await service.interactions.save(
    Interaction(
      id: 'chat',
      partyId: party.id,
      summary: 'Chat about the renewal',
      timestamp: DateTime.utc(2026, 11, 11, 3),
      createdAt: DateTime.utc(2026, 11, 11, 3),
      method: CommunicationMethod.chat,
      followUp: FollowUp(dueAt: DateTime.utc(2026, 11, 20)),
    ),
  );
  return (service, party);
}

void main() {
  test('one label per method and status', () {
    expect(
      {for (final m in CommunicationMethod.values) m.name: m.label},
      {
        'phone': 'Phone',
        'email': 'Email',
        'sms': 'SMS',
        'letter': 'Letter',
        'chat': 'Chat',
        'other': 'Other',
      },
    );
    expect(
      {for (final s in FollowUpStatus.values) s.name: s.label},
      {'open': 'Open', 'completed': 'Completed'},
    );
  });

  testWidgets('the editor lists methods by label', (tester) async {
    final (service, _) = await _service();
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.tap(find.text('Add interaction'));
    await tester.pumpAndSettle();
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('phone'), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<CommunicationMethod>));
    await tester.pumpAndSettle();
    for (final method in CommunicationMethod.values) {
      expect(find.text(method.label), findsWidgets, reason: method.name);
      expect(find.text(method.name), findsNothing, reason: method.name);
    }
  });

  testWidgets('party history shows method and status labels', (tester) async {
    final (service, party) = await _service();
    await tester.pumpWidget(
      MaterialApp(
        home: PartyHistoryScreen(service: service, party: party),
      ),
    );
    await tester.pumpAndSettle();
    // C4's timeline rows name the method beside its icon and the follow-up
    // in words (#70).
    expect(find.text('SMS'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.textContaining('Follow-up completed'), findsOneWidget);
    expect(find.textContaining(RegExp('Follow-up (due|overdue)')), findsOne);
    expect(find.text('sms'), findsNothing);
    expect(find.textContaining(': completed'), findsNothing);
    expect(find.textContaining(': open'), findsNothing);
  });

  testWidgets('search results show the method label', (tester) async {
    final (service, _) = await _service();
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'renewal');
    await tester.pumpAndSettle();
    expect(find.text('SMS'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('sms'), findsNothing);
  });

  testWidgets('the recent list names each method icon for screen readers', (
    tester,
  ) async {
    final (service, _) = await _service();
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MyLittleCrmApp(service: service));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('SMS')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Chat')), findsWidgets);
    semantics.dispose();
  });
}
