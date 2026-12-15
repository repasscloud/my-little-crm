import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';

final _clock = FixedClock(DateTime.utc(2026, 11, 15, 12));

/// Deletes the interaction right after the service reads it, as another
/// window or an undo would between the read and the write (#103).
mixin _DeleteAfterRead on InteractionRepository {
  bool armed = false;
  @override
  Future<Interaction?> get(InteractionId id) async {
    final value = await super.get(id);
    if (armed) await delete(id);
    return value;
  }
}

class _MemoryRacing extends MemoryInteractionRepository with _DeleteAfterRead {}

class _SqliteRacing extends LocalInteractionRepository with _DeleteAfterRead {
  _SqliteRacing(super.database);
}

typedef _Store = ({CrmService service, _DeleteAfterRead racing});

final _stores = <String, Future<_Store> Function()>{
  'memory': () async {
    final items = _MemoryRacing();
    final service = CrmService(
      parties: MemoryPartyRepository(items, _clock),
      interactions: items,
      clock: _clock,
    );
    return (service: service, racing: items);
  },
  'SQLite': () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    final items = _SqliteRacing(db);
    return (
      service: CrmService(
        parties: LocalPartyRepository(db, clock: _clock),
        interactions: items,
        clock: _clock,
      ),
      racing: items,
    );
  },
};

/// The whole ledger plus some searches, to compare before and after.
Future<String> _state(CrmService service) async => jsonEncode({
  'ledger': jsonDecode((await service.snapshot()).toJson())
    ..remove('generatedAt'),
  for (final q in ['quote', 'CASE-1', 'Sam', 'Acme', 'acme ins', 'Typo'])
    q: [for (final i in await service.searchInteractions(q)) i.id],
});

Future<int> _notifications(
  CrmService service,
  Future<void> Function() run,
) async {
  var count = 0;
  void listener() => count++;
  service.revision.addListener(listener);
  try {
    await run();
  } finally {
    service.revision.removeListener(listener);
  }
  return count;
}

void main() {
  for (final MapEntry(key: name, value: open) in _stores.entries) {
    group(name, () {
      late CrmService service;
      late _DeleteAfterRead racing;
      late Interaction quote;
      late Interaction typo;
      setUp(() async {
        (:service, :racing) = await open();
        quote = await service.createInteraction(
          CreateInteractionCommand(
            partyName: 'Acme Insurance',
            summary: 'Quote call',
            contactName: 'Sam Example',
            referenceNumbers: const ['CASE-1', 'POL-2'],
            commitment: 'Send the quote',
            followUpDueAt: DateTime.utc(2026, 12, 1, 9),
            followUpHasTime: true,
            timestamp: DateTime.utc(2026, 11, 1),
          ),
        );
        await service.createInteraction(
          CreateInteractionCommand(
            partyName: 'Acme Insurance',
            summary: 'Renewal letter',
            timestamp: DateTime.utc(2026, 11, 2),
          ),
        );
        typo = await service.createInteraction(
          CreateInteractionCommand(
            partyName: 'Acme Ins.',
            summary: 'Typo record',
            referenceNumbers: const ['CASE-9'],
            timestamp: DateTime.utc(2026, 11, 3),
          ),
        );
        await service.completeFollowUp(quote.id);
      });

      group('undo party delete (#81)', () {
        test('restores everything with the original IDs', () async {
          final before = await _state(service);
          late PartyArchive archive;
          expect(
            await _notifications(service, () async {
              archive = (await service.deleteParty(quote.partyId))!;
            }),
            1,
          );
          expect(archive.party.createdAt, _clock.now());
          expect(archive.interactions, hasLength(2));
          expect(await service.searchInteractions('quote'), isEmpty);

          expect(
            await _notifications(
              service,
              () => service.undoDeleteParty(archive),
            ),
            1,
          );
          expect(await _state(service), before);
          final back = (await service.getInteraction(quote.id))!;
          expect(back.followUp!.status, FollowUpStatus.completed);
          expect(back.followUp!.hasTime, isTrue);
          expect(back.createdAt, quote.createdAt);
        });

        test('is refused when the name is taken again', () async {
          final archive = (await service.deleteParty(quote.partyId))!;
          await service.createInteraction(
            const CreateInteractionCommand(
              partyName: 'ACME INSURANCE',
              summary: 'New record',
            ),
          );
          final before = await _state(service);
          final revision = service.revision.value;
          await expectLater(
            service.undoDeleteParty(archive),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                undoNameClashMessage('ACME INSURANCE'),
              ),
            ),
          );
          expect(await _state(service), before);
          expect(service.revision.value, revision);
        });

        test('is refused when the party ID exists again', () async {
          final archive = (await service.deleteParty(quote.partyId))!;
          await service.parties.restore(
            Party(
              id: archive.party.id,
              name: 'Someone else',
              createdAt: _clock.now(),
            ),
          );
          final before = await _state(service);
          await expectLater(
            service.undoDeleteParty(archive),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                undoNameClashMessage('Someone else'),
              ),
            ),
          );
          expect(await _state(service), before);
        });

        test('is refused when an interaction ID is back', () async {
          final archive = (await service.deleteParty(quote.partyId))!;
          await service.interactions.save(
            archive.interactions.first.copyWith(partyId: typo.partyId),
          );
          final before = await _state(service);
          await expectLater(
            service.undoDeleteParty(archive),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                undoChangedMessage,
              ),
            ),
          );
          expect(await _state(service), before);
        });
      });

      group('undo merge (#81)', () {
        test(
          'recreates the source and moves exactly its records back',
          () async {
            final before = await _state(service);
            late MergeRecord record;
            expect(
              await _notifications(service, () async {
                record = await service.mergeParties(
                  source: typo.partyId,
                  target: quote.partyId,
                );
              }),
              1,
            );
            expect(record.source.name, 'Acme Ins.');
            expect(record.moved, [typo.id]);
            // A record added to the target after the merge stays there.
            final later = await service.createInteraction(
              const CreateInteractionCommand(
                partyName: 'acme insurance',
                summary: 'After the merge',
              ),
            );

            expect(
              await _notifications(service, () => service.undoMerge(record)),
              1,
            );
            await service.deleteInteraction(later.id);
            expect(await _state(service), before);
            expect(
              (await service.getInteraction(typo.id))!.partyId,
              typo.partyId,
            );
            expect(
              (await service.parties.get(typo.partyId))!.createdAt,
              _clock.now(),
            );
          },
        );

        Future<void> expectRefused(MergeRecord record, String message) async {
          final before = await _state(service);
          final revision = service.revision.value;
          await expectLater(
            service.undoMerge(record),
            throwsA(
              isA<StateError>().having((e) => e.message, 'message', message),
            ),
          );
          expect(await _state(service), before);
          expect(service.revision.value, revision);
        }

        test('is refused when a moved record moved again', () async {
          final record = await service.mergeParties(
            source: typo.partyId,
            target: quote.partyId,
          );
          final moved = (await service.getInteraction(typo.id))!;
          await service.updateInteraction(
            UpdateInteractionCommand(
              interaction: moved,
              summary: moved.summary,
              targetPartyName: 'Elsewhere',
            ),
          );
          await expectRefused(record, undoChangedMessage);
        });

        test('is refused when a moved record was deleted', () async {
          final record = await service.mergeParties(
            source: typo.partyId,
            target: quote.partyId,
          );
          await service.deleteInteraction(typo.id);
          await expectRefused(record, undoChangedMessage);
        });

        test('is refused when the source name is taken again', () async {
          final record = await service.mergeParties(
            source: typo.partyId,
            target: quote.partyId,
          );
          await service.createInteraction(
            const CreateInteractionCommand(
              partyName: 'acme ins.',
              summary: 'Someone new',
            ),
          );
          await expectRefused(record, undoNameClashMessage('acme ins.'));
        });
      });

      group('edits never resurrect a deleted record (#103)', () {
        for (final move in [false, true]) {
          test(move ? 'moving to a new party' : 'editing in place', () async {
            racing.armed = true;
            final revision = service.revision.value;
            final partyCount = (await service.parties.list()).length;
            await expectLater(
              service.updateInteraction(
                UpdateInteractionCommand(
                  interaction: quote,
                  summary: 'Edited after the delete',
                  targetPartyName: move ? 'Brand New Party' : null,
                ),
              ),
              throwsA(
                isA<StateError>().having(
                  (e) => e.message,
                  'message',
                  interactionGoneMessage,
                ),
              ),
            );
            racing.armed = false;
            expect(await service.getInteraction(quote.id), isNull);
            expect(await service.interactions.count(), 2);
            expect(await service.searchInteractions('Edited'), isEmpty);
            expect(await service.parties.list(), hasLength(partyCount));
            expect(service.revision.value, revision);
          });
        }

        test('an edit of a live record still saves once', () async {
          expect(
            await _notifications(
              service,
              () => service.updateInteraction(
                UpdateInteractionCommand(
                  interaction: quote,
                  summary: 'Edited',
                  targetPartyName: 'Acme Ins.',
                ),
              ),
            ),
            1,
          );
          final saved = (await service.getInteraction(quote.id))!;
          expect(saved.summary, 'Edited');
          expect(saved.partyId, typo.partyId);
          expect(saved.createdAt, quote.createdAt);
          expect(
            (await service.searchInteractions('CASE-1')).single.id,
            quote.id,
          );
        });
      });
    });
  }
}
