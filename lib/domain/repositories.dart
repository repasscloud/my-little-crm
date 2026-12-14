import 'package:uuid/uuid.dart';

import 'ledger.dart';
import 'models.dart';

abstract interface class PartyRepository {
  Future<Party> findOrCreate(String name);
  Future<Party?> get(PartyId id);
  Future<List<Party>> list();

  /// Inserts a party with a known ID (used by ledger import).
  Future<Party> restore(Party party);

  /// Renames a party, keeping its ID. Throws [PartyNameConflict] when another
  /// party already uses the (Unicode-folded) name.
  Future<Party> rename(PartyId id, String name);

  /// Moves every interaction of [source] to [target] and removes [source],
  /// atomically.
  Future<void> merge({required PartyId source, required PartyId target});

  /// Removes a party and all of its interactions.
  Future<void> delete(PartyId id);
}

abstract interface class InteractionRepository {
  Future<Interaction> save(Interaction value);

  /// Saves every item atomically where the store supports transactions.
  Future<void> saveAll(List<Interaction> values);
  Future<Interaction?> get(InteractionId id);
  Future<List<Interaction>> search(String query);
  Future<List<Interaction>> forParty(PartyId partyId);
  Future<List<Interaction>> openFollowUps();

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
}

/// In-memory repositories for tests and previews. They follow the SQLite
/// repositories' observable behaviour (shared contract suite in
/// test/data/repository_contract_test.dart, #78).
class MemoryPartyRepository implements PartyRepository {
  /// Link [interactions] so that [merge] and [delete] cascade like SQLite.
  MemoryPartyRepository([this._interactions]);
  final MemoryInteractionRepository? _interactions;
  final Map<PartyId, Party> _items = {};

  /// Like SQLite: a Unicode-folded match, preferring the exact spelling and
  /// then the smallest ID; otherwise a new party with a generated ID.
  @override
  Future<Party> findOrCreate(String name) async {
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
    if (matches.isNotEmpty) return matches.first;
    final party = Party(id: const Uuid().v4(), name: normalized);
    return _items[party.id] = party;
  }

  @override
  Future<Party?> get(PartyId id) async => _items[id];

  /// Ordered like SQLite's `name COLLATE NOCASE` (ASCII-only case folding).
  @override
  Future<List<Party>> list() async =>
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
    return _items[party.id] = party;
  }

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
    return _items[id] = Party(id: current.id, name: trimmed);
  }

  @override
  Future<void> merge({required PartyId source, required PartyId target}) async {
    if (!_items.containsKey(target)) throw StateError('Party no longer exists');
    _interactions?._reassign(source, target);
    _items.remove(source);
  }

  @override
  Future<void> delete(PartyId id) async {
    _interactions?._removeParty(id);
    _items.remove(id);
  }
}

class MemoryInteractionRepository implements InteractionRepository {
  MemoryInteractionRepository([this.parties]);

  /// Optional party lookup so [recent] can return names.
  PartyRepository? parties;
  final Map<InteractionId, Interaction> _items = {};
  @override
  Future<Interaction?> get(InteractionId id) async => _items[id];
  @override
  Future<Interaction> save(Interaction value) async => _items[value.id] = value;
  @override
  Future<void> saveAll(List<Interaction> values) async {
    for (final value in values) {
      _items[value.id] = value;
    }
  }

  /// Matches summary, party name, contact name and references like SQLite,
  /// ranked by exact reference, then exact party/contact/summary, then newest
  /// and ID.
  @override
  Future<List<Interaction>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final words = _words(q);
    final ranked = <(int, Interaction)>[];
    for (final item in _items.values) {
      final party = (await parties?.get(item.partyId))?.name.toLowerCase();
      final summary = item.summary.toLowerCase();
      final contact = item.contactName?.toLowerCase();
      final references = item.referenceNumbers.map((r) => r.toLowerCase());
      final summaryWords = _words(summary);
      final matches =
          summary.contains(q) ||
          (party?.contains(q) ?? false) ||
          (contact?.contains(q) ?? false) ||
          references.any((r) => r.contains(q)) ||
          (words.isNotEmpty &&
              words.every((w) => summaryWords.any((s) => s.startsWith(w))));
      if (!matches) continue;
      final rank = references.contains(q)
          ? 0
          : party == q || contact == q || summary == q
          ? 1
          : 2;
      ranked.add((rank, item));
    }
    ranked.sort((a, b) {
      final byRank = a.$1.compareTo(b.$1);
      if (byRank != 0) return byRank;
      final byTime = b.$2.timestamp.compareTo(a.$2.timestamp);
      return byTime != 0 ? byTime : a.$2.id.compareTo(b.$2.id);
    });
    return [for (final (_, item) in ranked) item];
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
  Future<List<Interaction>> all() async =>
      _items.values.toList()..sort((a, b) => -_newestFirst(a, b));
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
    for (final party in parties) {
      await store.restore(party);
    }
    await saveAll(interactions);
  }

  void _reassign(PartyId source, PartyId target) {
    for (final item in _items.values.toList()) {
      if (item.partyId == source) {
        _items[item.id] = item.copyWith(partyId: target);
      }
    }
  }

  void _removeParty(PartyId id) =>
      _items.removeWhere((_, item) => item.partyId == id);
}
