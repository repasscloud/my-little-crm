// Fictional records for the store screenshots: no real companies or people.
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';

import 'sample_text.dart';

/// Fixed "now" so the sample data and form dates are deterministic.
final sampleNow = DateTime(2026, 11, 14, 10, 30);

/// A ledger in memory only; the app's real database is never opened.
///
/// [today] moves every date so the records are as old as they were on
/// [sampleNow], for pictures that show the device's own date. [language] is
/// one of the app's language codes; the records are in English otherwise.
Future<CrmService> sampleLedger({
  DateTime? today,
  String language = 'en',
}) async {
  final words = sampleText[language] ?? const <String, String>{};
  String t(String english) => words[english] ?? english;
  final now = today ?? sampleNow;
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(sampleNow.year, sampleNow.month, sampleNow.day))
      .inDays;
  DateTime moved(DateTime d) =>
      DateTime(d.year, d.month, d.day + days, d.hour, d.minute);
  final service = CrmService.inMemory(clock: FixedClock(moved(sampleNow)));
  Future<void> add(
    String party,
    String summary,
    DateTime at, {
    CommunicationMethod method = CommunicationMethod.phone,
    String? contact,
    List<String> refs = const [],
    String? commitment,
    DateTime? followUp,
  }) => service.createInteraction(
    CreateInteractionCommand(
      partyName: t(party),
      summary: t(summary),
      timestamp: moved(at),
      method: method,
      contactName: contact == null ? null : t(contact),
      referenceNumbers: refs,
      commitment: commitment == null ? null : t(commitment),
      followUpDueAt: followUp == null ? null : moved(followUp),
    ),
  );

  await add(
    'Brightwave Energy',
    'Disputed estimated meter reading',
    DateTime(2026, 11, 13, 14, 20),
    contact: 'Priya',
    refs: ['CASE-48213'],
    commitment: 'Bill to be re-issued from an actual reading',
    followUp: DateTime(2026, 11, 20, 9),
  );
  await add(
    'Harbour Bank',
    'Refund for duplicate card charge',
    DateTime(2026, 11, 12, 11, 5),
    method: CommunicationMethod.chat,
    contact: 'Marcus',
    refs: ['TXN-99021'],
    commitment: 'Refund within 5 business days',
    followUp: DateTime(2026, 11, 19, 9),
  );
  await add(
    'BrightSure Insurance',
    'Revised home insurance quote promised',
    DateTime(2026, 11, 11, 16, 40),
    method: CommunicationMethod.email,
    contact: 'Alex Chen',
    refs: ['Q-301177'],
    commitment: 'New quote emailed by Friday',
    followUp: DateTime(2026, 11, 15, 9),
  );
  await add(
    'Northside Property Management',
    'Leaking kitchen tap reported',
    DateTime(2026, 11, 10, 9, 15),
    contact: 'Dana',
    refs: ['MR-5520'],
    commitment: 'Plumber booked for next week',
    followUp: DateTime(2026, 11, 18, 9),
  );
  await add(
    'Swift Mobile',
    'Plan downgrade confirmed',
    DateTime(2026, 11, 7, 13, 0),
    method: CommunicationMethod.chat,
    refs: ['SM-77310'],
    commitment: 'New plan starts next billing cycle',
  );
  await add(
    'Brightwave Energy',
    'Asked for refund of late fee',
    DateTime(2026, 11, 4, 10, 30),
    contact: 'Tom',
    refs: ['CASE-47950'],
    commitment: 'Late fee waived as a one-off',
  );
  await add(
    'City Council',
    'Bin replacement requested',
    DateTime(2026, 11, 3, 15, 45),
    method: CommunicationMethod.email,
    refs: ['CRM-208841'],
    commitment: 'New bin delivered within 10 days',
  );
  await add(
    'Brightwave Energy',
    'Moved to monthly billing',
    DateTime(2026, 10, 21, 12, 10),
    method: CommunicationMethod.letter,
    refs: ['ACC-1182-339'],
  );
  return service;
}
