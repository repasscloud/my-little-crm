import 'package:uuid/uuid.dart';

import '../../core/clock.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import 'app_database.dart';

class LocalPartyRepository implements PartyRepository {
  LocalPartyRepository(this._database, {this.clock = const SystemClock()});
  final AppDatabase _database;

  /// Stamps new parties' `createdAt` (#76).
  final Clock clock;

  @override
  Future<Party> findOrCreate(String name) async {
    final normalized = name.trim();
    return _database.findOrCreateParty(
      Party(id: const Uuid().v4(), name: normalized, createdAt: clock.now()),
    );
  }

  @override
  Future<Party?> get(PartyId id) => _database.partyById(id);
  @override
  Future<List<Party>> list() => _database.allParties();
  @override
  Future<List<PartySummary>> summaries({String filter = ''}) =>
      _database.partySummaries(filter: filter);
  @override
  Future<Party> restore(Party party) => _database.restoreParty(
    party.createdAt == null ? party.copyWith(createdAt: clock.now()) : party,
  );
  @override
  Future<Party> rename(PartyId id, String name) =>
      _database.renameParty(id, name.trim());
  @override
  Future<MergeRecord> merge({
    required PartyId source,
    required PartyId target,
  }) => _database.mergeParties(source: source, target: target);
  @override
  Future<void> unmerge(MergeRecord record) => _database.unmergeParties(record);
  @override
  Future<PartyArchive?> delete(PartyId id) => _database.deleteParty(id);
  @override
  Future<void> restoreArchive(PartyArchive archive) =>
      _database.restorePartyArchive(archive);
}
