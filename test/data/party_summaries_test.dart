import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';

/// Party summaries (#88) behave the same in SQLite and in memory.
void main() {
  for (final storage in ['sqlite', 'memory']) {
    group('$storage party summaries', () {
      late PartyRepository parties;
      late InteractionRepository interactions;

      setUp(() async {
        if (storage == 'sqlite') {
          final db = await AppDatabase.inMemory();
          addTearDown(db.close);
          parties = LocalPartyRepository(db);
          interactions = LocalInteractionRepository(db);
        } else {
          final memory = MemoryInteractionRepository();
          parties = MemoryPartyRepository(memory);
          memory.parties = parties as MemoryPartyRepository;
          interactions = memory;
        }
      });

      Future<void> log(Party party, String id, DateTime timestamp) =>
          interactions.save(
            Interaction(
              id: id,
              partyId: party.id,
              summary: 'Call $id',
              timestamp: timestamp,
              createdAt: DateTime.utc(2026),
            ),
          );

      test('count interactions and keep the latest contact', () async {
        final acme = await parties.findOrCreate('Acme');
        final empty = await parties.findOrCreate('Zephyr Empty');
        final bright = await parties.findOrCreate('BrightSure');
        await log(acme, 'a1', DateTime.utc(2025, 3, 1, 9));
        await log(acme, 'a2', DateTime.utc(2025, 6, 2, 14, 30));
        await log(acme, 'a3', DateTime.utc(2024, 1, 5));
        await log(bright, 'b1', DateTime.utc(2026, 2, 1));

        final summaries = await parties.summaries();
        expect(summaries.map((s) => s.party.name), [
          'Acme',
          'BrightSure',
          'Zephyr Empty',
        ]);
        expect(summaries.map((s) => s.interactionCount), [3, 1, 0]);
        expect(summaries.map((s) => s.lastContact), [
          DateTime.utc(2025, 6, 2, 14, 30),
          DateTime.utc(2026, 2, 1),
          null,
        ]);
        expect(summaries.last.party.id, empty.id);
      });

      test('filter by case-insensitive name fragment', () async {
        await parties.findOrCreate('Énergie Partners');
        await parties.findOrCreate('Acme');
        await parties.findOrCreate('Green Energy');

        Future<List<String>> names(String filter) async => [
          for (final s in await parties.summaries(filter: filter)) s.party.name,
        ];
        expect(await names('  ÉNER '), ['Énergie Partners']);
        expect(await names('energy'), ['Green Energy']);
        expect(await names('E'), hasLength(3));
        expect(await names('nobody'), isEmpty);
        expect(await names(''), hasLength(3));
      });

      test('treat LIKE wildcards in the filter literally', () async {
        await parties.findOrCreate('100% Fitness');
        await parties.findOrCreate('100 Club');
        await parties.findOrCreate('A_B Holdings');
        await parties.findOrCreate('AxB Holdings');

        Future<List<String>> names(String filter) async => [
          for (final s in await parties.summaries(filter: filter)) s.party.name,
        ];
        expect(await names('100%'), ['100% Fitness']);
        expect(await names('a_b'), ['A_B Holdings']);
        expect(await names(r'\'), isEmpty);
      });

      test('drop deleted parties and their interactions', () async {
        final acme = await parties.findOrCreate('Acme');
        final gone = await parties.findOrCreate('Gone');
        await log(acme, 'a1', DateTime.utc(2025));
        await parties.delete(gone.id);
        final summaries = await parties.summaries();
        expect(summaries.map((s) => s.party.name), ['Acme']);
        expect(summaries.single.interactionCount, 1);
      });
    });
  }
}
