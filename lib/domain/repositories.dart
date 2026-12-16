import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../core/clock.dart';
import 'ledger.dart';
import 'models.dart';

abstract interface class PartyRepository {
  Future<Party> findOrCreate(String name);
  Future<Party?> get(PartyId id);
  Future<List<Party>> list();

  /// Parties whose Unicode-folded name contains [filter], by name, each with
  /// its interaction count and last contact (#88).
  Future<List<PartySummary>> summaries({String filter = ''});

  /// Inserts a party with a known ID (used by ledger import).
  Future<Party> restore(Party party);

  /// Renames a party, keeping its ID. Throws [PartyNameConflict] when another
  /// party already uses the (Unicode-folded) name.
  Future<Party> rename(PartyId id, String name);

  /// Moves every interaction of [source] to [target] and removes [source],
  /// atomically. Returns what changed, for [unmerge].
  Future<MergeRecord> merge({required PartyId source, required PartyId target});

  /// Undoes [merge] atomically: recreates the source party with its ID, name
  /// and `createdAt`, and moves exactly the recorded interactions back. Throws
  /// a [StateError] (and changes nothing) if a party with that ID or folded
  /// name exists, or any recorded interaction is gone or no longer with the
  /// target.
  Future<void> unmerge(MergeRecord record);

  /// Removes a party and all of its interactions, atomically, returning what
  /// was removed (null if the party did not exist).
  Future<PartyArchive?> delete(PartyId id);

  /// Undoes [delete] atomically with the original IDs. Throws a [StateError]
  /// (and changes nothing) if a party with that ID or folded name, or any of
  /// the interaction IDs, exists again.
  Future<void> restoreArchive(PartyArchive archive);
}

abstract interface class InteractionRepository {
  /// Creates or replaces an interaction (creates and undo of a delete).
  Future<Interaction> save(Interaction value);

  /// Changes an existing interaction, keeping its `createdAt`. Throws a
  /// [StateError] with [interactionGoneMessage] if it no longer exists,
  /// rather than recreating it (#103).
  Future<Interaction> update(Interaction value);

  /// Saves every item atomically where the store supports transactions.
  Future<void> saveAll(List<Interaction> values);
  Future<Interaction?> get(InteractionId id);

  /// Matches joined with their party, best first: exact reference, then exact
  /// party, contact or summary, then any other match; newest first and by ID
  /// within a rank. Pages continue strictly after [after]; a null [limit]
  /// returns every match.
  Future<List<SearchEntry>> search(
    String query, {
    int? limit = 50,
    SearchCursor? after,
  });
  Future<List<Interaction>> forParty(PartyId partyId);
  Future<List<Interaction>> openFollowUps();

  /// Up to [limit] completed follow-ups, the most recently completed first
  /// (#101). With [since], only those completed at or after it, so the ones
  /// completed before schema 5 recorded the time are left out; without it
  /// they come last, latest due date first.
  Future<List<Interaction>> completedFollowUps({
    DateTime? since,
    int limit = 20,
  });

  /// Sets the follow-up status of [id] only if its follow-up still matches
  /// [expected] (due date, time flag and status), as one atomic step, and
  /// records [at] as the completion time when completing or clears it when
  /// reopening (#101). Returns false, changing nothing, if it changed or was
  /// deleted.
  Future<bool> setFollowUpStatus(
    InteractionId id, {
    required FollowUp expected,
    required FollowUpStatus status,
    required DateTime at,
  });

  /// Newest-first page of interactions joined with their party.
  Future<List<InteractionEntry>> recent({int limit = 50, RecentCursor? after});
  Future<int> countForParty(PartyId partyId);
  Future<int> count();

  /// Inserts every party and interaction into an empty ledger as one atomic
  /// operation: if anything fails (or the app stops) nothing is kept. Throws a
  /// [StateError] with [ledgerNotEmptyMessage] if any record already exists.
  Future<void> importAll({
    required List<Party> parties,
    required List<Interaction> interactions,
  });

  /// Every interaction, oldest first (used by full-ledger export).
  Future<List<Interaction>> all();
  Future<void> delete(InteractionId id);

  /// Finds the party named [partyName] (Unicode-folded), or creates it with
  /// [partyCreatedAt], and saves the interaction [build] returns for that
  /// party, as one atomic operation (#74). If anything fails, no record
  /// changes and no new party is kept. A saved interaction that already
  /// exists keeps its original `createdAt`.
  /// With [mustExist], the interaction is changed as by [update].
  Future<Interaction> saveWithParty(
    String partyName,
    Interaction Function(Party party) build, {
    required DateTime partyCreatedAt,
    bool mustExist = false,
  });

  /// Marks the open follow-up of [id] completed [at] that moment, changing
  /// nothing else. Returns false when there is no open follow-up to complete.
  Future<bool> completeFollowUp(InteractionId id, {required DateTime at});

  /// Every party (by name) and interaction (oldest first, with references)
  /// as one consistent view, finished before the caller formats or saves it
  /// (#74).
  Future<(List<Party>, List<Interaction>)> snapshot();

  /// Stores the contents of a new attachment. It belongs to nothing until an
  /// interaction that lists [id] is saved; saving an interaction that lists
  /// an attachment without contents is refused with a [StateError].
  ///
  /// Contents outlive their interaction, so deleting one can be undone
  /// without keeping files in memory, until [purgeAttachmentContents].
  Future<void> putAttachmentContent(AttachmentId id, Uint8List bytes);

  /// The contents of an attachment, or null if there are none.
  Future<Uint8List?> attachmentContent(AttachmentId id);

  /// Drops contents that no interaction lists any more. Run at startup, when
  /// no undo can still need them. Returns how many files were dropped.
  Future<int> purgeAttachmentContents();
}

/// In-memory repositories for tests and previews. They follow the SQLite
/// repositories' observable behaviour (shared contract suite in
/// test/data/repository_contract_test.dart, #78).
class MemoryPartyRepository implements PartyRepository {
  /// Link [interactions] so that [merge] and [delete] cascade like SQLite.
  /// [clock] stamps new parties' `createdAt` (#76).
  MemoryPartyRepository([
    this._interactions,
    this._clock = const SystemClock(),
  ]);
  final MemoryInteractionRepository? _interactions;
  final Clock _clock;
  final Map<PartyId, Party> _items = {};

  /// Like SQLite: a Unicode-folded match, preferring the exact spelling and
  /// then the smallest ID; otherwise a new party with a generated ID.
  @override
  Future<Party> findOrCreate(String name) async {
    final (party, _) = _resolve(name, _clock.now());
    return _items[party.id] = party;
  }

  void _require(PartyId id) {
    if (!_items.containsKey(id)) throw StateError('Party no longer exists');
  }

  /// The existing party for [name], or a new (not yet stored) one.
  (Party, bool isNew) _resolve(String name, DateTime createdAt) {
    final normalized = name.trim();
    final matches =
        _items.values
            .where((p) => p.name.toLowerCase() == normalized.toLowerCase())
            .toList()
          ..sort((a, b) {
            final exact = (b.name == normalized ? 1 : 0).compareTo(
              a.name == normalized ? 1 : 0,
            );
            return exact != 0 ? exact : a.id.compareTo(b.id);
          });
    if (matches.isNotEmpty) return (matches.first, false);
    return (
      Party(id: const Uuid().v4(), name: normalized, createdAt: createdAt),
      true,
    );
  }

  @override
  Future<Party?> get(PartyId id) async => _items[id];

  /// Ordered like SQLite's `name COLLATE NOCASE` (ASCII-only case folding).
  @override
  Future<List<Party>> list() async => _sorted();

  List<Party> _sorted() =>
      _items.values.toList()
        ..sort((a, b) => _asciiFold(a.name).compareTo(_asciiFold(b.name)));

  static String _asciiFold(String value) => String.fromCharCodes(
    value.codeUnits.map((c) => c >= 0x41 && c <= 0x5a ? c + 0x20 : c),
  );

  /// Rejects a used ID or a case-folded name clash, as SQLite's constraints do.
  @override
  Future<Party> restore(Party party) async {
    if (_items.containsKey(party.id)) {
      throw StateError('A party with ID "${party.id}" already exists');
    }
    final clash = _items.values
        .where((p) => p.name.toLowerCase() == party.name.toLowerCase())
        .firstOrNull;
    if (clash != null) throw PartyNameConflict(clash);
    return _items[party.id] = party.createdAt == null
        ? party.copyWith(createdAt: _clock.now())
        : party;
  }

  @override
  Future<List<PartySummary>> summaries({String filter = ''}) async {
    final folded = filter.trim().toLowerCase();
    final interactions = _interactions?._items.values ?? const <Interaction>[];
    return [
      for (final party in await list())
        if (party.name.toLowerCase().contains(folded))
          _summary(party, interactions.where((i) => i.partyId == party.id)),
    ];
  }

  static PartySummary _summary(Party party, Iterable<Interaction> items) =>
      PartySummary(
        party: party,
        interactionCount: items.length,
        lastContact: items
            .map((i) => i.timestamp)
            .fold<DateTime?>(
              null,
              (latest, t) => latest == null || t.isAfter(latest) ? t : latest,
            ),
      );

  @override
  Future<Party> rename(PartyId id, String name) async {
    final trimmed = name.trim();
    final current = _items[id] ?? (throw StateError('Party no longer exists'));
    final clash = _items.values
        .where(
          (p) => p.id != id && p.name.toLowerCase() == trimmed.toLowerCase(),
        )
        .firstOrNull;
    if (clash != null) throw PartyNameConflict(clash);
    return _items[id] = current.copyWith(name: trimmed);
  }

  @override
  Future<MergeRecord> merge({
    required PartyId source,
    required PartyId target,
  }) async {
    final party = _items[source];
    if (party == null || !_items.containsKey(target)) {
      throw StateError('Party no longer exists');
    }
    final moved = _interactions?._reassign(source, target) ?? const [];
    _items.remove(source);
    return MergeRecord(source: party, target: target, moved: moved);
  }

  @override
  Future<void> unmerge(MergeRecord record) async {
    _refuseClash(record.source);
    final items = _interactions?._items ?? const <InteractionId, Interaction>{};
    if (record.moved.any((id) => items[id]?.partyId != record.target)) {
      throw StateError(undoChangedMessage);
    }
    _items[record.source.id] = record.source;
    for (final id in record.moved) {
      items[id] = items[id]!.copyWith(partyId: record.source.id);
    }
  }

  @override
  Future<PartyArchive?> delete(PartyId id) async {
    final party = _items.remove(id);
    final removed = _interactions?._removeParty(id) ?? const [];
    return party == null
        ? null
        : PartyArchive(party: party, interactions: removed);
  }

  @override
  Future<void> restoreArchive(PartyArchive archive) async {
    _refuseClash(archive.party);
    final items = _interactions?._items ?? const <InteractionId, Interaction>{};
    if (archive.interactions.any((i) => items.containsKey(i.id))) {
      throw StateError(undoChangedMessage);
    }
    _items[archive.party.id] = archive.party;
    for (final item in archive.interactions) {
      items[item.id] = item;
    }
  }

  void _refuseClash(Party party) {
    final clash = _items.values
        .where(
          (p) =>
              p.id == party.id ||
              p.name.toLowerCase() == party.name.toLowerCase(),
        )
        .firstOrNull;
    if (clash != null) throw UndoNameClash(clash.name);
  }
}

class MemoryInteractionRepository implements InteractionRepository {
  MemoryInteractionRepository([this.parties]);

  /// Optional party lookup so [recent] can return names.
  PartyRepository? parties;
  final Map<InteractionId, Interaction> _items = {};
  final Map<AttachmentId, Uint8List> _contents = {};

  @override
  Future<void> putAttachmentContent(AttachmentId id, Uint8List bytes) async =>
      _contents[id] = bytes;

  @override
  Future<Uint8List?> attachmentContent(AttachmentId id) async => _contents[id];

  @override
  Future<int> purgeAttachmentContents() async {
    final used = {
      for (final item in _items.values)
        for (final attachment in item.attachments) attachment.id,
    };
    final before = _contents.length;
    _contents.removeWhere((id, _) => !used.contains(id));
    return before - _contents.length;
  }

  @override
  Future<Interaction?> get(InteractionId id) async => _items[id];

  /// Like SQLite: an existing record keeps its original `createdAt`, and the
  /// party must exist when a party store is linked (the foreign key).
  @override
  Future<Interaction> save(Interaction value) async => _put(value);

  @override
  Future<Interaction> update(Interaction value) async {
    if (!_items.containsKey(value.id)) throw StateError(interactionGoneMessage);
    return save(value);
  }

  @override
  Future<void> saveAll(List<Interaction> values) async {
    final store = parties;
    if (store is MemoryPartyRepository) {
      for (final value in values) {
        store._require(value.partyId);
      }
    }
    values.forEach(_put);
  }

  Interaction _put(Interaction value) {
    final store = parties;
    if (store is MemoryPartyRepository) store._require(value.partyId);
    if (value.attachments.any((a) => !_contents.containsKey(a.id))) {
      throw StateError(attachmentMissingMessage);
    }
    final existing = _items[value.id];
    return _items[value.id] = existing == null
        ? value
        : value.copyWith(createdAt: existing.createdAt);
  }

  /// Matches summary, party name, contact name and address, and references like SQLite
  /// (A1 #97), ranked by exact reference, then exact party/contact/summary,
  /// then newest and ID, and paged like SQLite (D1 #69).
  @override
  Future<List<SearchEntry>> search(
    String query, {
    int? limit = 50,
    SearchCursor? after,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final words = _words(q);
    final addressQuery = foldContactAddress(q);
    final matches = <SearchEntry>[];
    for (final item in _items.values) {
      final party =
          await parties?.get(item.partyId) ??
          Party(id: item.partyId, name: item.partyId);
      final partyName = party.name.toLowerCase();
      final summary = item.summary.toLowerCase();
      final contact = item.contactName?.toLowerCase();
      final address = switch (item.contactAddress) {
        final value? => foldContactAddress(value),
        null => null,
      };
      final references = item.referenceNumbers.map((r) => r.toLowerCase());
      final summaryWords = _words(summary);
      final found =
          summary.contains(q) ||
          partyName.contains(q) ||
          (contact?.contains(q) ?? false) ||
          (address?.contains(addressQuery) ?? false) ||
          references.any((r) => r.contains(q)) ||
          (words.isNotEmpty &&
              words.every((w) => summaryWords.any((s) => s.startsWith(w))));
      if (!found) continue;
      matches.add(
        SearchEntry(
          party: party,
          interaction: item,
          rank: references.contains(q)
              ? 0
              : partyName == q ||
                    contact == q ||
                    address == addressQuery ||
                    summary == q
              ? 1
              : 2,
        ),
      );
    }
    matches.sort((a, b) => _searchOrder(SearchCursor.after(a), b));
    final page = after == null
        ? matches
        : matches.where((e) => _searchOrder(after, e) < 0);
    return (limit == null ? page : page.take(limit)).toList();
  }

  static List<String> _words(String text) => [
    for (final m in RegExp(r'[\p{L}\p{N}]+', unicode: true).allMatches(text))
      m.group(0)!,
  ];

  @override
  Future<List<Interaction>> forParty(PartyId partyId) async =>
      _items.values.where((item) => item.partyId == partyId).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  @override
  Future<List<Interaction>> openFollowUps() async =>
      _items.values
          .where((item) => item.followUp?.status == FollowUpStatus.open)
          .toList()
        ..sort((a, b) => a.followUp!.dueAt.compareTo(b.followUp!.dueAt));

  @override
  Future<List<Interaction>> completedFollowUps({
    DateTime? since,
    int limit = 20,
  }) async {
    final done = _items.values.where((item) {
      final followUp = item.followUp;
      if (followUp?.status != FollowUpStatus.completed) return false;
      final at = followUp!.completedAt;
      return since == null || (at != null && !at.isBefore(since));
    }).toList();
    int byCompletion(Interaction a, Interaction b) {
      final x = a.followUpCompletedAt;
      final y = b.followUpCompletedAt;
      if (x != null && y != null && x != y) return y.compareTo(x);
      if ((x == null) != (y == null)) return x == null ? 1 : -1;
      final due = b.followUp!.dueAt.compareTo(a.followUp!.dueAt);
      return due != 0 ? due : a.id.compareTo(b.id);
    }

    return (done..sort(byCompletion)).take(limit).toList();
  }

  @override
  Future<bool> setFollowUpStatus(
    InteractionId id, {
    required FollowUp expected,
    required FollowUpStatus status,
    required DateTime at,
  }) async {
    final item = _items[id];
    final current = item?.followUp;
    if (item == null || current == null || !current.sameAs(expected)) {
      return false;
    }
    _items[id] = item.copyWith(
      followUp: status == FollowUpStatus.completed
          ? current.complete(at)
          : current.reopen(),
    );
    return true;
  }

  @override
  Future<List<InteractionEntry>> recent({
    int limit = 50,
    RecentCursor? after,
  }) async {
    final sorted = _items.values.toList()..sort(_newestFirst);
    final page = sorted
        .where(
          (i) =>
              after == null ||
              i.timestamp.isBefore(after.timestamp) ||
              (i.timestamp == after.timestamp && i.id.compareTo(after.id) < 0),
        )
        .take(limit);
    return [
      for (final item in page)
        InteractionEntry(
          party:
              await parties?.get(item.partyId) ??
              Party(id: item.partyId, name: item.partyId),
          interaction: item,
        ),
    ];
  }

  /// Negative when [b] comes after the position [a].
  static int _searchOrder(SearchCursor a, SearchEntry b) {
    final byRank = a.rank.compareTo(b.rank);
    if (byRank != 0) return byRank;
    final byTime = b.interaction.timestamp.compareTo(a.timestamp);
    return byTime != 0 ? byTime : a.id.compareTo(b.interaction.id);
  }

  static int _newestFirst(Interaction a, Interaction b) {
    final byTime = b.timestamp.compareTo(a.timestamp);
    return byTime != 0 ? byTime : b.id.compareTo(a.id);
  }

  @override
  Future<int> countForParty(PartyId partyId) async =>
      _items.values.where((i) => i.partyId == partyId).length;
  @override
  Future<int> count() async => _items.length;
  @override
  Future<List<Interaction>> all() async => _oldestFirst();

  List<Interaction> _oldestFirst() =>
      _items.values.toList()..sort((a, b) => -_newestFirst(a, b));

  @override
  Future<Interaction> saveWithParty(
    String partyName,
    Interaction Function(Party party) build, {
    required DateTime partyCreatedAt,
    bool mustExist = false,
  }) async {
    final store = parties;
    if (store is! MemoryPartyRepository) {
      // Not atomic: only for tests that pair memory interactions with some
      // other party store.
      final party =
          await store?.findOrCreate(partyName) ??
          (throw StateError('Link a party repository to save'));
      final item = build(party);
      return mustExist ? update(item) : save(item);
    }
    final (party, isNew) = store._resolve(partyName, partyCreatedAt);
    // Store the party first so a concurrent save of the same name finds it,
    // and take it back out if this save fails and nothing else uses it.
    if (isNew) store._items[party.id] = party;
    try {
      final item = build(party);
      return await (mustExist ? update(item) : save(item));
    } catch (_) {
      if (isNew && !_items.values.any((i) => i.partyId == party.id)) {
        store._items.remove(party.id);
      }
      rethrow;
    }
  }

  @override
  Future<bool> completeFollowUp(
    InteractionId id, {
    required DateTime at,
  }) async {
    final item = _items[id];
    final followUp = item?.followUp;
    if (followUp == null || followUp.status != FollowUpStatus.open) {
      return false;
    }
    await save(item!.copyWith(followUp: followUp.complete(at)));
    return true;
  }

  /// Copied in one synchronous step, so nothing can change in between.
  @override
  Future<(List<Party>, List<Interaction>)> snapshot() async {
    final store = parties;
    if (store is MemoryPartyRepository) {
      return (store._sorted(), _oldestFirst());
    }
    return (await store?.list() ?? const <Party>[], _oldestFirst());
  }

  @override
  Future<void> delete(InteractionId id) async => _items.remove(id);

  @override
  Future<void> importAll({
    required List<Party> parties,
    required List<Interaction> interactions,
  }) async {
    final store = this.parties;
    if (store == null) throw StateError('Link a party repository to import');
    if (_items.isNotEmpty || (await store.list()).isNotEmpty) {
      throw StateError(ledgerNotEmptyMessage);
    }
    // SQLite's constraints and the single transaction make a bad ledger keep
    // nothing; check everything up front for the same all-or-nothing result.
    validateLedger(parties: parties, interactions: interactions);
    final now = store is MemoryPartyRepository
        ? store._clock.now()
        : DateTime.now().toUtc();
    for (final party in withPartyDates(parties, interactions, now)) {
      await store.restore(party);
    }
    await saveAll(interactions);
  }

  /// Returns the IDs that moved.
  List<InteractionId> _reassign(PartyId source, PartyId target) => [
    for (final item in _items.values.toList())
      if (item.partyId == source)
        (_items[item.id] = item.copyWith(partyId: target)).id,
  ];

  /// Returns the removed interactions, oldest first.
  List<Interaction> _removeParty(PartyId id) {
    final removed = _oldestFirst().where((i) => i.partyId == id).toList();
    for (final item in removed) {
      _items.remove(item.id);
    }
    return removed;
  }
}
