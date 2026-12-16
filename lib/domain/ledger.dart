import 'dart:convert';

import 'models.dart';

/// Every party and interaction, as written by "Export everything" (#37).
///
/// The JSON format is versioned by [formatVersion] and is **not encrypted**.
class LedgerSnapshot {
  const LedgerSnapshot({
    required this.generatedAt,
    required this.parties,
    required this.interactions,
  });

  static const format = 'my-little-crm-ledger';
  static const formatVersion = 1;

  final DateTime generatedAt;
  final List<Party> parties;
  final List<Interaction> interactions;

  String toJson() => const JsonEncoder.withIndent('  ').convert({
    'format': format,
    'formatVersion': formatVersion,
    'encrypted': false,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'parties': [
      for (final p in parties)
        {
          'id': p.id,
          'name': p.name,
          // Optional (#76): older readers ignore it; older files lack it.
          if (p.createdAt != null)
            'createdAt': p.createdAt!.toUtc().toIso8601String(),
        },
    ],
    'interactions': [for (final i in interactions) interactionToJson(i)],
  });

  /// Parses and validates an export. Every problem is reported as a
  /// [FormatException] whose message can be shown to the person importing,
  /// before anything is confirmed or written (#63, #77).
  static LedgerSnapshot fromJson(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw const FormatException('This file is not valid JSON.');
    }
    if (decoded is! Map<String, Object?> || decoded['format'] != format) {
      throw const FormatException(
        'This file is not a My Little CRM "Export everything" file.',
      );
    }
    final version = decoded['formatVersion'];
    if (version is int && version > formatVersion) {
      throw const FormatException(
        'This export was made by a newer version of My Little CRM.',
      );
    }
    if (version is! int || version < 1) {
      throw const FormatException(
        'This export has an unsupported format version.',
      );
    }
    final ledger = LedgerSnapshot(
      generatedAt: _date(decoded['generatedAt'], '"generatedAt"'),
      parties: [
        for (final (index, p) in _list(decoded['parties'], '"parties"').indexed)
          _partyFromJson(_map(p, 'party ${index + 1}'), 'party ${index + 1}'),
      ],
      interactions: [
        for (final (index, i) in _list(
          decoded['interactions'],
          '"interactions"',
        ).indexed)
          interactionFromJson(
            _map(i, 'interaction ${index + 1}'),
            'interaction ${index + 1}',
          ),
      ],
    );
    validateLedger(parties: ledger.parties, interactions: ledger.interactions);
    return ledger;
  }

  static Never _damaged(String detail) => throw FormatException(
    'This export file is incomplete or damaged: $detail.',
  );

  static T _field<T>(Map<String, Object?> json, String key, String where) {
    final value = json[key];
    return value is T ? value : _damaged('$where has no valid "$key"');
  }

  static List<Object?> _list(Object? value, String what) =>
      value is List<Object?> ? value : _damaged('$what is missing');

  static Map<String, Object?> _map(Object? value, String what) =>
      value is Map<String, Object?> ? value : _damaged('$what is not a record');

  static DateTime _date(Object? value, String what) {
    final parsed = value is String ? DateTime.tryParse(value) : null;
    return parsed?.toUtc() ?? _damaged('$what is not a valid date');
  }

  static T _enum<T extends Enum>(List<T> values, Object? name, String what) =>
      values.where((v) => v.name == name).firstOrNull ??
      _damaged('$what is not recognised');

  static Party _partyFromJson(Map<String, Object?> json, String where) => Party(
    id: _field<String>(json, 'id', where),
    name: _field<String>(json, 'name', where),
    createdAt: json['createdAt'] == null
        ? null
        : _date(json['createdAt'], 'the "createdAt" of $where'),
  );

  static Interaction interactionFromJson(
    Map<String, Object?> json, [
    String where = 'the interaction',
  ]) {
    final followUp = _field<Map<String, Object?>?>(json, 'followUp', where);
    return Interaction(
      id: _field<String>(json, 'id', where),
      partyId: _field<String>(json, 'partyId', where),
      timestamp: _date(json['timestamp'], 'the "timestamp" of $where'),
      createdAt: _date(json['createdAt'], 'the "createdAt" of $where'),
      method: _enum(
        CommunicationMethod.values,
        json['method'],
        'the "method" of $where',
      ),
      contactName: _field<String?>(json, 'contactName', where),
      // Optional: absent from older exports.
      contactAddress: _field<String?>(json, 'contactAddress', where),
      summary: _field<String>(json, 'summary', where),
      referenceNumbers: [
        for (final r in _field<List<Object?>>(json, 'referenceNumbers', where))
          r is String ? r : _damaged('$where has a reference that is not text'),
      ],
      commitment: _field<String?>(json, 'commitment', where),
      followUp: followUp == null
          ? null
          : FollowUp(
              dueAt: _date(followUp['dueAt'], 'the follow-up date of $where'),
              hasTime: _field<bool?>(followUp, 'hasTime', where) ?? false,
              status: _enum(
                FollowUpStatus.values,
                followUp['status'],
                'the follow-up status of $where',
              ),
              // Optional (#101): absent from older exports, and dropped for
              // an open follow-up.
              completedAt: followUp['completedAt'] == null
                  ? null
                  : _date(
                      followUp['completedAt'],
                      'the follow-up completion time of $where',
                    ),
            ),
    );
  }

  static Map<String, Object?> interactionToJson(Interaction i) => {
    'id': i.id,
    'partyId': i.partyId,
    'timestamp': i.timestamp.toUtc().toIso8601String(),
    'createdAt': i.createdAt.toUtc().toIso8601String(),
    'method': i.method.name,
    'contactName': i.contactName,
    if (i.contactAddress != null) 'contactAddress': i.contactAddress,
    'summary': i.summary,
    'referenceNumbers': i.referenceNumbers,
    'commitment': i.commitment,
    'followUp': i.followUp == null
        ? null
        : {
            'dueAt': i.followUp!.dueAt.toUtc().toIso8601String(),
            'hasTime': i.followUp!.hasTime,
            'status': i.followUp!.status.name,
            if (i.followUpCompletedAt case final at?)
              'completedAt': at.toUtc().toIso8601String(),
          },
    // Names and sizes only, for reference: the files themselves are in
    // backups, not in exports. Importing ignores them.
    if (i.attachments.isNotEmpty)
      'attachments': [
        for (final a in i.attachments) {'name': a.name, 'size': a.size},
      ],
  };
}

/// Fills in a missing [Party.createdAt] (#76) for import: the earliest
/// `createdAt` among the party's interactions, otherwise [importedAt].
List<Party> withPartyDates(
  List<Party> parties,
  List<Interaction> interactions,
  DateTime importedAt,
) {
  if (parties.every((p) => p.createdAt != null)) return parties;
  final earliest = <PartyId, DateTime>{};
  for (final item in interactions) {
    final known = earliest[item.partyId];
    if (known == null || item.createdAt.isBefore(known)) {
      earliest[item.partyId] = item.createdAt;
    }
  }
  return [
    for (final p in parties)
      p.createdAt != null
          ? p
          : p.copyWith(createdAt: earliest[p.id] ?? importedAt),
  ];
}

/// Checks the integrity a ledger needs before it is imported, so a bad file is
/// refused before anything is written rather than half-applied or silently
/// collapsed (#63, #77). Throws a [FormatException] naming the first problem.
///
/// Party names must differ by more than letter case under the same Unicode
/// fold used for lookups (`name.toLowerCase()`, stored as `name_search`).
void validateLedger({
  required List<Party> parties,
  required List<Interaction> interactions,
}) {
  Never refuse(String detail) =>
      throw FormatException('This export can\'t be imported: $detail.');

  final partyIds = <PartyId>{};
  final names = <String, Party>{};
  for (final party in parties) {
    if (party.id.trim().isEmpty) refuse('a party has a blank ID');
    if (!partyIds.add(party.id)) {
      refuse('two parties share the ID "${party.id}"');
    }
    if (party.name.trim().isEmpty) refuse('party "${party.id}" has no name');
    final clash = names[party.name.toLowerCase()];
    if (clash != null) {
      refuse(
        'the parties "${clash.name}" and "${party.name}" have the same name '
        'apart from letter case. Rename one of them in the original ledger '
        'and export again',
      );
    }
    names[party.name.toLowerCase()] = party;
  }
  final interactionIds = <InteractionId>{};
  for (final item in interactions) {
    if (item.id.trim().isEmpty) refuse('an interaction has a blank ID');
    if (!interactionIds.add(item.id)) {
      refuse('two interactions share the ID "${item.id}"');
    }
    if (!partyIds.contains(item.partyId)) {
      refuse(
        'interaction "${item.id}" belongs to a missing party "${item.partyId}"',
      );
    }
    if (item.summary.trim().isEmpty) {
      refuse('interaction "${item.id}" has no summary');
    }
    final references = <String>{};
    for (final reference in item.referenceNumbers) {
      if (!references.add(reference)) {
        refuse(
          'interaction "${item.id}" lists the reference "$reference" twice',
        );
      }
    }
  }
}
