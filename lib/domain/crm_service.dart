import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/clock.dart';
import 'backup_format.dart';
import 'ledger.dart';
import 'ledger_backup.dart';
import 'models.dart';
import 'models.dart' as models show ledgerNotEmptyMessage;
import 'repositories.dart';

class CrmService {
  CrmService({
    required this.parties,
    required this.interactions,
    required this.clock,
    this.backup,
  }) {
    // In-memory interactions need the party store to show and search party
    // names, as the SQLite join does (#78).
    final items = interactions;
    if (items is MemoryInteractionRepository) items.parties ??= parties;
  }

  /// A service over linked in-memory repositories (tests and previews).
  factory CrmService.inMemory({Clock clock = const SystemClock()}) {
    final interactions = MemoryInteractionRepository();
    final parties = MemoryPartyRepository(interactions, clock);
    interactions.parties = parties;
    return CrmService(
      parties: parties,
      interactions: interactions,
      clock: clock,
    );
  }

  final PartyRepository parties;
  final InteractionRepository interactions;
  final Clock clock;

  /// Whole-ledger backup and restore; null in the demo and on the web (#44).
  final LedgerBackup? backup;

  /// Increments after every successful change, so open screens and panes can
  /// refresh (for example both histories after a move, or after an undo).
  final ValueNotifier<int> revision = ValueNotifier(0);

  void _changed() => revision.value++;

  /// Letters, chats and others have no phone number or email address.
  static String? _address(CommunicationMethod method, String? value) =>
      method.usesPhoneNumber || method.usesEmailAddress
      ? _optional(value)
      : null;

  Future<Interaction> createInteraction(
    CreateInteractionCommand command,
  ) async {
    if (command.partyName.trim().isEmpty || command.summary.trim().isEmpty) {
      throw ArgumentError('Party name and summary are required');
    }
    final now = clock.now();
    final id = const Uuid().v4();
    final attachments = await _storeAttachments(command.newAttachments);
    // Party and interaction are written together (#74): a failed save never
    // leaves a new, empty party behind.
    final saved = await interactions.saveWithParty(
      command.partyName.trim(),
      partyCreatedAt: now,
      (party) => Interaction(
        id: id,
        partyId: party.id,
        summary: command.summary.trim(),
        timestamp: command.timestamp ?? now,
        method: command.method,
        contactName: _optional(command.contactName),
        contactAddress: _address(command.method, command.contactAddress),
        referenceNumbers: _references(command.referenceNumbers),
        commitment: _optional(command.commitment),
        createdAt: now,
        followUp: command.followUpDueAt == null
            ? null
            : FollowUp(
                dueAt: command.followUpDueAt!,
                hasTime: command.followUpHasTime,
              ),
        attachments: attachments,
      ),
    );
    _changed();
    return saved;
  }

  Future<Interaction> updateInteraction(
    UpdateInteractionCommand command,
  ) async {
    if (command.summary.trim().isEmpty) {
      throw ArgumentError('A summary is required');
    }
    final target = command.targetPartyName?.trim();
    if (target != null && target.isEmpty) {
      throw ArgumentError('A party name is required');
    }
    final original = await interactions.get(command.interaction.id);
    if (original == null) throw StateError('Interaction no longer exists');
    final draft = command.interaction;
    final keep = command.keepAttachments;
    final attachments = [
      for (final a in original.attachments)
        if (keep == null || keep.contains(a.id)) a,
      ...await _storeAttachments(command.newAttachments),
    ];
    Interaction updated(PartyId partyId) => Interaction(
      id: original.id,
      partyId: partyId,
      createdAt: original.createdAt,
      timestamp: draft.timestamp,
      summary: command.summary.trim(),
      method: draft.method,
      contactName: _optional(draft.contactName),
      contactAddress: _address(draft.method, draft.contactAddress),
      referenceNumbers: _references(draft.referenceNumbers),
      commitment: _optional(draft.commitment),
      followUp: _completion(original.followUp, draft.followUp),
      attachments: attachments,
    );
    // A move resolves the target party in the same transaction (#74).
    final saved = target == null
        // Both refuse if the record was deleted since it was read (#103).
        ? await interactions.update(updated(original.partyId))
        : await interactions.saveWithParty(
            target,
            partyCreatedAt: clock.now(),
            (party) => updated(party.id),
            mustExist: true,
          );
    _changed();
    return saved;
  }

  /// Stores the contents of new files, ready to be saved with an interaction.
  /// If that save then fails, they belong to nothing and are purged at the
  /// next start. All sizes are checked before anything is written.
  Future<List<Attachment>> _storeAttachments(List<NewAttachment> files) async {
    for (final file in files) {
      if (file.bytes.length > Attachment.maxBytes) {
        throw AttachmentTooLarge(file.name);
      }
    }
    final stored = <Attachment>[];
    for (final (index, file) in files.indexed) {
      final attachment = Attachment(
        id: const Uuid().v4(),
        name: file.name,
        size: file.bytes.length,
        // Keeps the order they were added in.
        addedAt: clock.now().add(Duration(microseconds: index)),
      );
      await interactions.putAttachmentContent(attachment.id, file.bytes);
      stored.add(attachment);
    }
    return stored;
  }

  /// The contents of an attached file, or null if they are missing.
  Future<Uint8List?> attachmentContent(AttachmentId id) =>
      interactions.attachmentContent(id);

  /// The edited follow-up with its completion time (#101). It stays
  /// completed through an edit, even of its date, as the editor keeps the
  /// status, so the recorded time is kept; a reopened (or removed) follow-up
  /// has none. One completed by the edit itself is completed now.
  FollowUp? _completion(FollowUp? original, FollowUp? edited) {
    if (edited == null || edited.status != FollowUpStatus.completed) {
      return edited;
    }
    if (edited.completedAt != null) return edited;
    final wasCompleted = original?.status == FollowUpStatus.completed;
    return FollowUp(
      dueAt: edited.dueAt,
      hasTime: edited.hasTime,
      status: FollowUpStatus.completed,
      completedAt: wasCompleted ? original!.completedAt : clock.now(),
    );
  }

  /// Deletes an interaction and returns it so the caller can offer undo.
  Future<Interaction?> deleteInteraction(InteractionId id) async {
    final item = await interactions.get(id);
    if (item == null) return null;
    await interactions.delete(id);
    _changed();
    return item;
  }

  /// Puts back an interaction removed by [deleteInteraction], unchanged.
  Future<Interaction> restoreInteraction(Interaction item) async {
    if (await parties.get(item.partyId) == null) {
      throw StateError('Party no longer exists');
    }
    final saved = await interactions.save(item);
    _changed();
    return saved;
  }

  Future<Party> renameParty(PartyId id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('A party name is required');
    final party = await parties.rename(id, trimmed);
    _changed();
    return party;
  }

  /// Returns what changed, so the merge can be undone with [undoMerge].
  Future<MergeRecord> mergeParties({
    required PartyId source,
    required PartyId target,
  }) async {
    if (source == target) {
      throw ArgumentError('Cannot merge a party into itself');
    }
    final record = await parties.merge(source: source, target: target);
    _changed();
    return record;
  }

  /// Recreates the merged-away party and moves exactly its interactions back
  /// (#81). Throws a [StateError] whose message can be shown if something
  /// changed in between; then nothing is changed.
  Future<void> undoMerge(MergeRecord record) async {
    await parties.unmerge(record);
    _changed();
  }

  /// Returns everything removed, so the delete can be undone with
  /// [undoDeleteParty] (#81).
  Future<PartyArchive?> deleteParty(PartyId id) async {
    final archive = await parties.delete(id);
    _changed();
    return archive;
  }

  /// Puts back a deleted party and its interactions with their original IDs.
  /// Throws a [StateError] whose message can be shown if a conflicting party
  /// or record exists now; then nothing is changed.
  Future<void> undoDeleteParty(PartyArchive archive) async {
    await parties.restoreArchive(archive);
    _changed();
  }

  Future<int> partyInteractionCount(PartyId id) =>
      interactions.countForParty(id);

  static String? _optional(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();

  static List<String> _references(List<String> values) => values
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList(growable: false);

  Future<Interaction?> getInteraction(InteractionId id) => interactions.get(id);

  /// Completes the open follow-up of [id] in one conditional write, so a
  /// concurrent edit to the record is never overwritten by a stale copy
  /// (#74).
  ///
  /// When [expected] is given (the open follow-up as the caller saw it), it
  /// refuses with [FollowUpConflict] if the follow-up has changed since
  /// (#82). Without it, completing an already completed follow-up (or a
  /// record without one) changes nothing, and a deleted record throws
  /// [FollowUpConflict].
  Future<void> completeFollowUp(InteractionId id, {FollowUp? expected}) async {
    if (expected != null) {
      return _setFollowUpStatus(id, expected, FollowUpStatus.completed);
    }
    if (await interactions.completeFollowUp(id, at: clock.now())) {
      _changed();
    } else if (await interactions.get(id) == null) {
      throw const FollowUpConflict();
    }
  }

  /// Reopens a completed follow-up unchanged (same due date and time), for
  /// undo and the recently completed list. Refuses with [FollowUpConflict]
  /// like [completeFollowUp].
  Future<void> reopenFollowUp(InteractionId id, {FollowUp? expected}) =>
      _setFollowUpStatus(id, expected, FollowUpStatus.open);

  Future<void> _setFollowUpStatus(
    InteractionId id,
    FollowUp? expected,
    FollowUpStatus status,
  ) async {
    final from = status == FollowUpStatus.open
        ? FollowUpStatus.completed
        : FollowUpStatus.open;
    final current = expected ?? (await interactions.get(id))?.followUp;
    if (current == null || current.status != from) {
      throw const FollowUpConflict();
    }
    if (!await interactions.setFollowUpStatus(
      id,
      expected: current,
      status: status,
      at: clock.now(),
    )) {
      throw const FollowUpConflict();
    }
    _changed();
  }

  /// How far back "Recently completed" looks (#101).
  static const recentlyCompletedWindow = Duration(days: 14);

  /// Follow-ups completed within [window] of now, most recent first (#101).
  Future<List<Interaction>> recentlyCompletedFollowUps({
    Duration window = recentlyCompletedWindow,
    int limit = 20,
  }) => interactions.completedFollowUps(
    since: clock.now().subtract(window),
    limit: limit,
  );

  /// Every match, best first.
  Future<List<Interaction>> searchInteractions(String query) async => [
    for (final entry in await interactions.search(query, limit: null))
      entry.interaction,
  ];

  /// One page of matches joined with their party (the search screen, #69).
  Future<List<SearchEntry>> searchPage(
    String query, {
    int limit = 50,
    SearchCursor? after,
  }) => interactions.search(query, limit: limit, after: after);

  /// The party list: each party with its interaction count and last contact,
  /// filtered by folded name (#88).
  Future<List<PartySummary>> partySummaries({String filter = ''}) =>
      parties.summaries(filter: filter);
  Future<List<Interaction>> partyHistory(PartyId partyId) =>
      interactions.forParty(partyId);
  Future<List<Interaction>> outstandingFollowUps() =>
      interactions.openFollowUps();
  Future<List<InteractionEntry>> recentInteractions({
    int limit = 50,
    RecentCursor? after,
  }) => interactions.recent(limit: limit, after: after);

  /// Number of open follow-ups that are past due at [clock] time.
  Future<int> overdueFollowUpCount() async {
    final now = clock.now();
    return (await outstandingFollowUps())
        .where((i) => i.followUp!.urgency(now) == FollowUpUrgency.overdue)
        .length;
  }

  /// A consistent copy of the whole ledger, read in one transaction (#74).
  /// Exports format and save this copy only after the read has finished.
  Future<LedgerSnapshot> snapshot() async {
    final (parties, items) = await interactions.snapshot();
    return LedgerSnapshot(
      generatedAt: clock.now(),
      parties: parties,
      interactions: items,
    );
  }

  /// Loads a full-ledger export into an empty database, atomically. Refuses
  /// to merge into existing records. The ledger is validated here as well as
  /// in [LedgerSnapshot.fromJson], so a snapshot built in code gets the same
  /// checks; any [FormatException] means nothing was written (#63, #77).
  Future<void> importLedger(LedgerSnapshot ledger) async {
    validateLedger(parties: ledger.parties, interactions: ledger.interactions);
    await interactions.importAll(
      // Missing party dates (older v1 files) come from their interactions,
      // else the import time (#76).
      parties: withPartyDates(ledger.parties, ledger.interactions, clock.now()),
      interactions: ledger.interactions,
    );
    _changed();
  }

  /// A complete `.crmbackup` file of the live ledger (#44).
  Future<Uint8List> createBackup() =>
      (backup ?? (throw UnsupportedError(backupUnavailableMessage))).create();

  /// Reads a backup's manifest for the confirmation, checking its format,
  /// versions and checksum. Throws [BackupFormatException].
  BackupManifest inspectBackup(List<int> bytes) =>
      (backup ?? (throw UnsupportedError(backupUnavailableMessage))).inspect(
        bytes,
      );

  /// Replaces the live ledger with a validated backup, then tells every open
  /// screen to reload (#44). On failure nothing changes.
  Future<void> restoreBackup(List<int> bytes) async {
    await (backup ?? (throw UnsupportedError(backupUnavailableMessage)))
        .restore(bytes);
    _changed();
  }

  static const ledgerNotEmptyMessage = models.ledgerNotEmptyMessage;
}
