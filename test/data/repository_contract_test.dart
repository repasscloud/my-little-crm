import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/domain/repositories.dart';

/// One store's repositories, linked the way the app links them.
typedef _Repos = ({PartyRepository parties, InteractionRepository items});

/// The same contract runs against the in-memory repositories (used by widget
/// tests and `CrmService.inMemory`) and the SQLite ones the app ships (#78).
final _implementations = <String, Future<_Repos> Function()>{
  'memory': () async {
    final items = MemoryInteractionRepository();
    final parties = MemoryPartyRepository(items);
    items.parties = parties;
    return (parties: parties, items: items);
  },
  'SQLite': () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    return (
      parties: LocalPartyRepository(db),
      items: LocalInteractionRepository(db),
    );
  },
};

Interaction _item(
  String id,
  PartyId partyId, {
  String? summary,
  String? contact,
  List<String> refs = const [],
  DateTime? at,
}) => Interaction(
  id: id,
  partyId: partyId,
  summary: summary ?? 'Note $id',
  timestamp: at ?? DateTime.utc(2026, 1, 1),
  createdAt: DateTime.utc(2026, 1, 1),
  contactName: contact,
  referenceNumbers: refs,
);

void main() {
  for (final MapEntry(key: name, value: open) in _implementations.entries) {
    group('$name repositories', () {
      group('find or create', () {
        test('folds case, including non-ASCII letters', () async {
          final r = await open();
          final first = await r.parties.findOrCreate('Énergie');
          expect((await r.parties.findOrCreate('éNERGIE')).id, first.id);
          expect((await r.parties.findOrCreate('ÉNERGIE')).id, first.id);
          final acme = await r.parties.findOrCreate('Acme');
          expect((await r.parties.findOrCreate('ACME')).id, acme.id);
          expect(await r.parties.list(), hasLength(2));
        });

        test('trims names and keeps the first spelling', () async {
          final r = await open();
          final party = await r.parties.findOrCreate('  BrightSure  ');
          expect(party.name, 'BrightSure');
          await r.parties.findOrCreate('brightsure');
          expect((await r.parties.get(party.id))!.name, 'BrightSure');
        });

        test('gives new parties generated IDs, not their names', () async {
          final r = await open();
          final a = await r.parties.findOrCreate('Alpha');
          final b = await r.parties.findOrCreate('Beta');
          expect(a.id, isNot('Alpha'));
          expect(a.id, isNot(b.id));
          expect(a.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
        });
      });

      test('lists parties by name, ignoring ASCII case', () async {
        final r = await open();
        for (final n in ['charlie', 'Bravo', 'alpha']) {
          await r.parties.findOrCreate(n);
        }
        expect((await r.parties.list()).map((p) => p.name), [
          'alpha',
          'Bravo',
          'charlie',
        ]);
      });

      test('restore rejects a used ID or an ASCII case clash', () async {
        final r = await open();
        await r.parties.restore(const Party(id: 'p', name: 'Acme'));
        await expectLater(
          r.parties.restore(const Party(id: 'p', name: 'Other')),
          throwsA(anything),
        );
        await expectLater(
          r.parties.restore(const Party(id: 'q', name: 'ACME')),
          throwsA(anything),
        );
        expect((await r.parties.list()).single.name, 'Acme');
      });

      test('rename refuses a Unicode-folded clash', () async {
        final r = await open();
        final a = await r.parties.findOrCreate('Ärzte');
        final b = await r.parties.findOrCreate('Other');
        await expectLater(
          r.parties.rename(b.id, 'ÄRZTE'),
          throwsA(
            isA<PartyNameConflict>().having(
              (e) => e.existing.id,
              'existing',
              a.id,
            ),
          ),
        );
        expect((await r.parties.rename(a.id, 'ärzte')).name, 'ärzte');
      });

      group('search', () {
        late _Repos r;
        late Party acme;
        late Party zeta;
        setUp(() async {
          r = await open();
          acme = await r.parties.findOrCreate('Acme Énergie');
          zeta = await r.parties.findOrCreate('Zeta');
          await r.items.save(
            _item(
              'old',
              zeta.id,
              summary: 'Premium dispute raised',
              contact: 'Ölaf Contact',
              refs: ['CASE-7'],
              at: DateTime.utc(2025),
            ),
          );
          await r.items.save(
            _item(
              'new',
              acme.id,
              summary: 'Called about case-7 follow up',
              at: DateTime.utc(2027),
            ),
          );
          await r.items.save(
            _item(
              'mid',
              zeta.id,
              summary: 'Unrelated',
              refs: ['CASE-77'],
              at: DateTime.utc(2026),
            ),
          );
        });

        Future<List<String>> ids(String query) async =>
            (await r.items.search(query)).map((e) => e.interaction.id).toList();

        test('matches summary, party, contact and references', () async {
          expect(await ids('premium'), ['old']);
          expect(await ids('énergie'), ['new']);
          expect(await ids('ÉNERG'), ['new']);
          expect(await ids('ölaf'), ['old']);
          expect(await ids('case-77'), ['mid']);
          expect(await ids('nothing like it'), isEmpty);
        });

        test('matches summary words in any order by prefix', () async {
          expect(await ids('disp prem'), ['old']);
        });

        test('a blank query finds nothing', () async {
          expect(await ids(''), isEmpty);
          expect(await ids('   '), isEmpty);
        });

        test('ranks an exact reference first, then newest', () async {
          // "case-7" is an exact reference of "old", a summary substring of
          // "new" and a reference prefix of "mid".
          expect(await ids('CASE-7'), ['old', 'new', 'mid']);
        });

        test('ranks an exact name, contact or summary next', () async {
          await r.items.save(
            _item('exact', acme.id, summary: 'zeta', at: DateTime.utc(2020)),
          );
          // Every Zeta interaction and the "zeta" summary match exactly; ties
          // are newest first, then by ID.
          await r.items.save(
            _item('tie', zeta.id, summary: 'Tie', at: DateTime.utc(2026)),
          );
          expect(await ids('Zeta'), ['mid', 'tie', 'old', 'exact']);
        });
      });

      group('import', () {
        test('keeps nothing when an interaction ID repeats', () async {
          final r = await open();
          await expectLater(
            r.items.importAll(
              parties: const [Party(id: 'p', name: 'P')],
              interactions: [
                _item('same', 'p', refs: ['A']),
                _item('same', 'p', refs: ['B']),
              ],
            ),
            throwsA(anything),
          );
          expect(await r.parties.list(), isEmpty);
          expect(await r.items.count(), 0);
        });

        test('keeps nothing when a party is missing', () async {
          final r = await open();
          await expectLater(
            r.items.importAll(
              parties: const [Party(id: 'p', name: 'P')],
              interactions: [_item('a', 'p'), _item('b', 'missing')],
            ),
            throwsA(anything),
          );
          expect(await r.parties.list(), isEmpty);
          expect(await r.items.count(), 0);
        });

        test('keeps nothing on a party name clash', () async {
          final r = await open();
          await expectLater(
            r.items.importAll(
              parties: const [
                Party(id: 'a', name: 'Ärzte'),
                Party(id: 'b', name: 'äRZTE'),
              ],
              interactions: const [],
            ),
            throwsA(anything),
          );
          expect(await r.parties.list(), isEmpty);
        });

        test('refuses a ledger that is not empty', () async {
          final r = await open();
          await r.parties.findOrCreate('Existing');
          await expectLater(
            r.items.importAll(parties: const [], interactions: const []),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                ledgerNotEmptyMessage,
              ),
            ),
          );
        });

        test('imports parties and interactions with their IDs', () async {
          final r = await open();
          await r.items.importAll(
            parties: const [Party(id: 'p', name: 'P')],
            interactions: [
              _item('a', 'p', refs: ['R-1']),
            ],
          );
          expect((await r.parties.get('p'))!.name, 'P');
          expect((await r.items.get('a'))!.referenceNumbers, ['R-1']);
          expect((await r.items.search('R-1')).single.interaction.id, 'a');
        });
      });

      group('atomic writes (#74, #76)', () {
        test('save with party reuses a folded match or creates one', () async {
          final r = await open();
          final at = DateTime.utc(2024, 1, 2);
          final first = await r.items.saveWithParty(
            ' Énergie ',
            (party) => _item('1', party.id),
            partyCreatedAt: at,
          );
          final party = (await r.parties.get(first.partyId))!;
          expect(party.name, 'Énergie');
          expect(party.createdAt, at);
          final second = await r.items.saveWithParty(
            'éNERGIE',
            (party) => _item('2', party.id),
            partyCreatedAt: DateTime.utc(2030),
          );
          expect(second.partyId, first.partyId);
          expect((await r.parties.list()).single.createdAt, at);
        });

        test('a failing build keeps no new party', () async {
          final r = await open();
          await expectLater(
            r.items.saveWithParty(
              'Ghost',
              (_) => throw StateError('no'),
              partyCreatedAt: DateTime.utc(2024),
            ),
            throwsStateError,
          );
          expect(await r.parties.list(), isEmpty);
        });

        test('saving again keeps the original createdAt', () async {
          final r = await open();
          final p = await r.parties.findOrCreate('P');
          await r.items.save(_item('a', p.id));
          await r.items.save(
            _item(
              'a',
              p.id,
              summary: 'Edited',
            ).copyWith(createdAt: DateTime.utc(2099)),
          );
          final saved = (await r.items.get('a'))!;
          expect(saved.summary, 'Edited');
          expect(saved.createdAt, DateTime.utc(2026, 1, 1));
        });

        test('an interaction needs an existing party', () async {
          final r = await open();
          await expectLater(
            r.items.save(_item('x', 'nobody')),
            throwsA(anything),
          );
          expect(await r.items.count(), 0);
        });

        test('completing a follow-up only once', () async {
          final r = await open();
          final p = await r.parties.findOrCreate('P');
          await r.items.save(
            _item(
              'f',
              p.id,
            ).copyWith(followUp: FollowUp(dueAt: DateTime.utc(2027))),
          );
          final at = DateTime.utc(2026, 12, 15, 9, 30, 0, 0, 123);
          expect(await r.items.completeFollowUp('f', at: at), isTrue);
          expect(
            await r.items.completeFollowUp('f', at: DateTime.utc(2027)),
            isFalse,
          );
          expect(await r.items.completeFollowUp('missing', at: at), isFalse);
          final done = (await r.items.get('f'))!;
          expect(done.followUp!.status, FollowUpStatus.completed);
          expect(done.followUpCompletedAt, at, reason: 'kept, not moved');
        });

        test('reopening a follow-up clears its completion time', () async {
          final r = await open();
          final p = await r.parties.findOrCreate('P');
          final pending = _item(
            'f',
            p.id,
          ).copyWith(followUp: FollowUp(dueAt: DateTime.utc(2027)));
          await r.items.save(pending);
          await r.items.completeFollowUp('f', at: DateTime.utc(2026, 12));
          await r.items.update(pending);
          final reopened = (await r.items.get('f'))!;
          expect(reopened.followUp!.status, FollowUpStatus.open);
          expect(reopened.followUpCompletedAt, isNull);
          expect(
            FollowUp(
              dueAt: DateTime.utc(2027),
              completedAt: DateTime.utc(2026),
            ).completedAt,
            isNull,
            reason: 'an open follow-up never has one',
          );
        });

        test('completed follow-ups, most recently completed first', () async {
          final r = await open();
          final p = await r.parties.findOrCreate('P');
          Future<void> add(String id, DateTime due, {DateTime? done}) async {
            await r.items.save(
              _item(id, p.id).copyWith(followUp: FollowUp(dueAt: due)),
            );
            if (done != null) {
              await r.items.completeFollowUp(id, at: done);
            }
          }

          await add('open', DateTime.utc(2026, 12, 20));
          await add(
            'old',
            DateTime.utc(2026, 11, 1),
            done: DateTime.utc(2026, 11, 2),
          );
          await add(
            'recent',
            DateTime.utc(2026, 10, 1),
            done: DateTime.utc(2026, 12, 10),
          );
          await add(
            'latest',
            DateTime.utc(2026, 9, 1),
            done: DateTime.utc(2026, 12, 14),
          );
          // Completed before schema 5 recorded the time.
          await r.items.save(
            _item('legacy-a', p.id).copyWith(
              followUp: FollowUp(
                dueAt: DateTime.utc(2026, 12, 1),
                status: FollowUpStatus.completed,
              ),
            ),
          );
          await r.items.save(
            _item('legacy-b', p.id).copyWith(
              followUp: FollowUp(
                dueAt: DateTime.utc(2026, 12, 5),
                status: FollowUpStatus.completed,
              ),
            ),
          );

          Future<List<String>> ids({DateTime? since, int limit = 20}) async => [
            for (final i in await r.items.completedFollowUps(
              since: since,
              limit: limit,
            ))
              i.id,
          ];
          expect(await ids(), [
            'latest',
            'recent',
            'old',
            'legacy-b',
            'legacy-a',
          ]);
          expect(await ids(since: DateTime.utc(2026, 12, 1)), [
            'latest',
            'recent',
          ]);
          expect(await ids(since: DateTime.utc(2026, 12, 14)), [
            'latest',
          ], reason: 'the window includes its start');
          expect(await ids(limit: 2), ['latest', 'recent']);
        });

        test(
          'snapshot holds parties with dates and full interactions',
          () async {
            final r = await open();
            await r.items.importAll(
              parties: [
                Party(id: 'b', name: 'beta', createdAt: DateTime.utc(2020)),
                Party(id: 'a', name: 'Alpha', createdAt: DateTime.utc(2021)),
              ],
              interactions: [
                _item('2', 'a', refs: ['R-2'], at: DateTime.utc(2026, 2)),
                _item('1', 'b', refs: ['R-1'], at: DateTime.utc(2026, 1)),
              ],
            );
            final (parties, items) = await r.items.snapshot();
            expect(parties.map((p) => (p.id, p.createdAt)), [
              ('a', DateTime.utc(2021)),
              ('b', DateTime.utc(2020)),
            ]);
            expect(items.map((i) => i.id), ['1', '2']);
            expect(items.map((i) => i.referenceNumbers.single), ['R-1', 'R-2']);
          },
        );
      });

      test('merge and delete cascade to interactions', () async {
        final r = await open();
        final a = await r.parties.findOrCreate('A');
        final b = await r.parties.findOrCreate('B');
        await r.items.save(_item('1', a.id));
        await r.items.save(_item('2', b.id));
        await r.parties.merge(source: a.id, target: b.id);
        expect(await r.parties.get(a.id), isNull);
        expect(await r.items.countForParty(b.id), 2);
        await r.parties.delete(b.id);
        expect(await r.items.count(), 0);
      });

      test('pages recent interactions newest first', () async {
        final r = await open();
        final p = await r.parties.findOrCreate('Party');
        for (final (id, year) in [('a', 2025), ('b', 2026), ('c', 2026)]) {
          await r.items.save(_item(id, p.id, at: DateTime.utc(year)));
        }
        final first = await r.items.recent(limit: 2);
        expect(first.map((e) => e.interaction.id), ['c', 'b']);
        expect(first.first.party.name, 'Party');
        final next = await r.items.recent(
          limit: 2,
          after: RecentCursor.after(first.last.interaction),
        );
        expect(next.map((e) => e.interaction.id), ['a']);
      });
    });
  }
}
