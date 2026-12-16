import 'dart:typed_data';

typedef PartyId = String;
typedef InteractionId = String;
typedef AttachmentId = String;

enum CommunicationMethod { phone, email, sms, letter, chat, other }

enum FollowUpStatus { open, completed }

/// The one place a method's name is turned into text for people (#85): the
/// editor, lists, search and both PDFs. JSON and the database keep [Enum.name].
extension CommunicationMethodLabel on CommunicationMethod {
  String get label => switch (this) {
    CommunicationMethod.phone => 'Phone',
    CommunicationMethod.email => 'Email',
    CommunicationMethod.sms => 'SMS',
    CommunicationMethod.letter => 'Letter',
    CommunicationMethod.chat => 'Chat',
    CommunicationMethod.other => 'Other',
  };
}

/// Which methods have a phone number or an email address to note down.
extension ContactAddressMethod on CommunicationMethod {
  bool get usesPhoneNumber =>
      this == CommunicationMethod.phone || this == CommunicationMethod.sms;
  bool get usesEmailAddress => this == CommunicationMethod.email;
}

/// [text] as contact addresses are stored and looked up for search:
/// lower-cased, and for a phone number only its digits and `+`, so
/// "021555" finds "(021) 555-123".
String foldContactAddress(String text) {
  final folded = text.trim().toLowerCase();
  return RegExp(r'^[\d\s+().\-/]*\d[\d\s+().\-/]*$').hasMatch(folded)
      ? folded.replaceAll(RegExp(r'[^\d+]'), '')
      : folded;
}

/// A follow-up status as text for people (#85); storage keeps [Enum.name].
extension FollowUpStatusLabel on FollowUpStatus {
  String get label => switch (this) {
    FollowUpStatus.open => 'Open',
    FollowUpStatus.completed => 'Completed',
  };
}

/// Where an open follow-up sits relative to "now" (#34).
enum FollowUpUrgency { overdue, today, upcoming }

class Party {
  const Party({required this.id, required this.name, this.createdAt});
  final PartyId id;
  final String name;

  /// When the party was first recorded. Null only for a party read from a
  /// version 1 export written before this field existed (#76); stores fill it
  /// in on import.
  final DateTime? createdAt;

  Party copyWith({String? name, DateTime? createdAt}) => Party(
    id: id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
  );
}

/// A party with its interaction count and latest interaction time, as the
/// party list shows them (#88). [lastContact] is null for an empty party.
class PartySummary {
  const PartySummary({
    required this.party,
    required this.interactionCount,
    this.lastContact,
  });
  final Party party;
  final int interactionCount;
  final DateTime? lastContact;
}

class FollowUp {
  /// [completedAt] is kept only for a completed follow-up; an open one never
  /// has it.
  const FollowUp({
    required this.dueAt,
    this.status = FollowUpStatus.open,
    this.hasTime = false,
    DateTime? completedAt,
  }) : completedAt = status == FollowUpStatus.completed ? completedAt : null;

  /// For a day-only follow-up ([hasTime] false) this is local midnight at the
  /// start of the due day; the item is treated as due at the end of that day.
  final DateTime dueAt;
  final FollowUpStatus status;
  final bool hasTime;

  /// When it was marked completed (#101). Null while open, and for
  /// follow-ups completed before schema 5 recorded it: no time is invented
  /// for those.
  final DateTime? completedAt;

  FollowUp complete(DateTime at) => FollowUp(
    dueAt: dueAt,
    status: FollowUpStatus.completed,
    hasTime: hasTime,
    completedAt: at,
  );

  FollowUp reopen() =>
      FollowUp(dueAt: dueAt, status: FollowUpStatus.open, hasTime: hasTime);

  /// Same due instant, time flag and status.
  bool sameAs(FollowUp other) =>
      dueAt.isAtSameMomentAs(other.dueAt) &&
      hasTime == other.hasTime &&
      status == other.status;

  /// The moment the follow-up becomes overdue.
  DateTime get effectiveDueAt {
    if (hasTime) return dueAt;
    final local = dueAt.toLocal();
    return DateTime(local.year, local.month, local.day + 1);
  }

  FollowUpUrgency urgency(DateTime now) {
    final localNow = now.toLocal();
    if (!effectiveDueAt.isAfter(localNow)) return FollowUpUrgency.overdue;
    final due = dueAt.toLocal();
    final sameDay =
        due.year == localNow.year &&
        due.month == localNow.month &&
        due.day == localNow.day;
    return sameDay ? FollowUpUrgency.today : FollowUpUrgency.upcoming;
  }
}

/// A file kept with an interaction. Only its description: the contents are
/// read with `CrmService.attachmentContent` when they are needed.
class Attachment {
  const Attachment({
    required this.id,
    required this.name,
    required this.size,
    required this.addedAt,
  });

  /// The largest file that can be attached.
  static const maxBytes = 25 * 1024 * 1024;

  final AttachmentId id;

  /// The original file name, with its extension and without a path.
  final String name;

  /// Length of the contents in bytes.
  final int size;
  final DateTime addedAt;
}

/// A file picked for an interaction that has not been saved yet.
class NewAttachment {
  const NewAttachment({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;
}

/// Thrown when a file is larger than [Attachment.maxBytes].
class AttachmentTooLarge implements Exception {
  const AttachmentTooLarge(this.name);
  final String name;
  @override
  String toString() => '"$name" is larger than 25 MB';
}

class Interaction {
  const Interaction({
    required this.id,
    required this.partyId,
    required this.summary,
    required this.timestamp,
    required this.createdAt,
    this.method = CommunicationMethod.phone,
    this.contactName,
    this.contactAddress,
    this.referenceNumbers = const [],
    this.commitment,
    this.followUp,
    this.attachments = const [],
  });
  final InteractionId id;
  final PartyId partyId;
  final String summary;
  final DateTime timestamp;
  final DateTime createdAt;
  final CommunicationMethod method;
  final String? contactName;

  /// The phone number (phone, SMS) or email address (email) used, see
  /// [ContactAddressMethod].
  final String? contactAddress;
  final List<String> referenceNumbers;
  final String? commitment;
  final FollowUp? followUp;

  /// Files kept with this interaction, oldest first.
  final List<Attachment> attachments;

  /// When the follow-up was completed, if it is and that was recorded.
  DateTime? get followUpCompletedAt => followUp?.completedAt;

  Interaction copyWith({
    PartyId? partyId,
    String? summary,
    DateTime? createdAt,
    FollowUp? followUp,
  }) => Interaction(
    id: id,
    partyId: partyId ?? this.partyId,
    summary: summary ?? this.summary,
    timestamp: timestamp,
    createdAt: createdAt ?? this.createdAt,
    method: method,
    contactName: contactName,
    contactAddress: contactAddress,
    referenceNumbers: referenceNumbers,
    commitment: commitment,
    followUp: followUp ?? this.followUp,
    attachments: attachments,
  );
}

/// An interaction together with its party, as shown in the home list.
class InteractionEntry {
  const InteractionEntry({required this.party, required this.interaction});
  final Party party;
  final Interaction interaction;
}

/// Keyset position for paging the newest-first interaction list.
class RecentCursor {
  const RecentCursor({required this.timestamp, required this.id});
  RecentCursor.after(Interaction last)
    : timestamp = last.timestamp,
      id = last.id;
  final DateTime timestamp;
  final InteractionId id;
}

/// A search match joined with its party, so result rows never look the party
/// up one at a time (#69). [rank] is 0 for an exact reference match, 1 for an
/// exact party, contact or summary match and 2 for any other match.
class SearchEntry extends InteractionEntry {
  const SearchEntry({
    required super.party,
    required super.interaction,
    required this.rank,
  });
  final int rank;
}

/// Keyset position for paging search results, which are ordered by rank,
/// then newest first, then by ID so ties never repeat or skip across pages.
class SearchCursor {
  const SearchCursor({
    required this.rank,
    required this.timestamp,
    required this.id,
  });
  SearchCursor.after(SearchEntry last)
    : rank = last.rank,
      timestamp = last.interaction.timestamp,
      id = last.interaction.id;
  final int rank;
  final DateTime timestamp;
  final InteractionId id;
}

class CreateInteractionCommand {
  const CreateInteractionCommand({
    required this.partyName,
    required this.summary,
    this.followUpDueAt,
    this.followUpHasTime = false,
    this.timestamp,
    this.method = CommunicationMethod.phone,
    this.contactName,
    this.contactAddress,
    this.referenceNumbers = const [],
    this.commitment,
    this.newAttachments = const [],
  });
  final String partyName;
  final String summary;
  final DateTime? followUpDueAt;
  final bool followUpHasTime;
  final DateTime? timestamp;
  final CommunicationMethod method;
  final String? contactName;
  final String? contactAddress;
  final List<String> referenceNumbers;
  final String? commitment;
  final List<NewAttachment> newAttachments;
}

class UpdateInteractionCommand {
  const UpdateInteractionCommand({
    required this.interaction,
    required this.summary,
    this.targetPartyName,
    this.keepAttachments,
    this.newAttachments = const [],
  });
  final Interaction interaction;
  final String summary;

  /// When set, the interaction moves to this party (found or created by name).
  /// The interaction ID and creation timestamp are kept (#33).
  final String? targetPartyName;

  /// The attachments to keep; any other is removed. Null keeps them all.
  final Set<AttachmentId>? keepAttachments;

  /// Files to add.
  final List<NewAttachment> newAttachments;
}

/// Everything a party delete removed, so it can be undone (#81).
class PartyArchive {
  const PartyArchive({required this.party, required this.interactions});
  final Party party;

  /// Every interaction the party had, with references and follow-ups.
  final List<Interaction> interactions;
}

/// What a merge changed, so it can be undone (#81): the removed [source]
/// party and exactly the interactions that moved to [target].
class MergeRecord {
  const MergeRecord({
    required this.source,
    required this.target,
    required this.moved,
  });
  final Party source;
  final PartyId target;
  final List<InteractionId> moved;
}

/// Undo refused because a party with the same (Unicode-folded) name or ID
/// exists again.
String undoNameClashMessage(String name) =>
    'Can\'t undo: a party named "$name" exists now.';

/// The [StateError] for [undoNameClashMessage].
class UndoNameClash extends StateError {
  UndoNameClash(this.name) : super(undoNameClashMessage(name));
  final String name;
}

/// Undo refused because records it would restore or move back have changed.
const undoChangedMessage =
    'Can\'t undo: some of these records have changed since.';

/// An edit refused because the interaction was deleted in the meantime
/// (#103). Saving it would bring the deleted record back.
const interactionGoneMessage =
    'This interaction was deleted, so the change was not saved.';

/// An attachment whose contents are not in this ledger, for example an undo
/// after another ledger was restored.
const attachmentMissingMessage = 'An attached file is no longer available.';

/// Why an import was refused: imports only go into an empty ledger.
const ledgerNotEmptyMessage =
    'Import only works on an empty ledger. Delete existing records first.';

/// Thrown when a follow-up changed or was deleted before it could be
/// completed or reopened; nothing was changed.
class FollowUpConflict implements Exception {
  const FollowUpConflict();
  @override
  String toString() =>
      'This follow-up was changed or deleted in the meantime. '
      'Nothing was changed.';
}

/// Thrown when a rename would collide with another party's name.
class PartyNameConflict implements Exception {
  const PartyNameConflict(this.existing);
  final Party existing;
  @override
  String toString() => 'A party named "${existing.name}" already exists';
}
