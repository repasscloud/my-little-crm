import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../core/clock.dart';
import '../../domain/ledger.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import 'app_database.dart';

class LocalInteractionRepository implements InteractionRepository {
  LocalInteractionRepository(
    this._database, {
    this.clock = const SystemClock(),
  });
  final AppDatabase _database;

  /// The import time for parties without a `createdAt` (#76).
  final Clock clock;
  @override
  Future<Interaction?> get(InteractionId id) => _database.getInteraction(id);
  @override
  Future<Interaction> save(Interaction value) =>
      _database.saveInteraction(value);
  @override
  Future<void> saveAll(List<Interaction> values) =>
      _database.saveInteractions(values);
  @override
  Future<List<SearchEntry>> search(
    String query, {
    int? limit = 50,
    SearchCursor? after,
  }) => _database.searchEntries(query, limit: limit, after: after);
  @override
  Future<List<Interaction>> forParty(PartyId partyId) =>
      _database.interactionsForParty(partyId);
  @override
  Future<List<Interaction>> openFollowUps() => _database.openFollowUps();
  @override
  Future<bool> setFollowUpStatus(
    InteractionId id, {
    required FollowUp expected,
    required FollowUpStatus status,
    required DateTime at,
  }) => _database.setFollowUpStatus(
    id,
    expected: expected,
    status: status,
    at: at,
  );
  @override
  Future<List<InteractionEntry>> recent({
    int limit = 50,
    RecentCursor? after,
  }) => _database.recentInteractions(limit: limit, after: after);
  @override
  Future<int> countForParty(PartyId partyId) =>
      _database.countInteractions(partyId: partyId);
  @override
  Future<int> count() => _database.countInteractions();
  @override
  Future<List<Interaction>> all() => _database.allInteractions();
  @override
  Future<void> delete(InteractionId id) => _database.deleteInteraction(id);
  @override
  Future<void> importAll({
    required List<Party> parties,
    required List<Interaction> interactions,
  }) => _database.importLedger(
    parties: withPartyDates(parties, interactions, clock.now()),
    interactions: interactions,
  );

  @override
  Future<Interaction> update(Interaction value) =>
      _database.updateInteraction(value);

  @override
  Future<Interaction> saveWithParty(
    String partyName,
    Interaction Function(Party party) build, {
    required DateTime partyCreatedAt,
    bool mustExist = false,
  }) => _database.saveWithParty(
    Party(
      id: const Uuid().v4(),
      name: partyName.trim(),
      createdAt: partyCreatedAt,
    ),
    build,
    mustExist: mustExist,
  );

  @override
  Future<bool> completeFollowUp(InteractionId id, {required DateTime at}) =>
      _database.completeFollowUp(id, at: at);

  @override
  Future<List<Interaction>> completedFollowUps({
    DateTime? since,
    int limit = 20,
  }) => _database.completedFollowUps(since: since, limit: limit);

  @override
  Future<(List<Party>, List<Interaction>)> snapshot() => _database.snapshot();

  @override
  Future<void> putAttachmentContent(AttachmentId id, Uint8List bytes) =>
      _database.putAttachmentContent(id, bytes);

  @override
  Future<Uint8List?> attachmentContent(AttachmentId id) =>
      _database.attachmentContent(id);

  @override
  Future<int> purgeAttachmentContents() => _database.purgeAttachmentContents();
}
