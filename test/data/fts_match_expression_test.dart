// Multi-word search on FTS4 without the enhanced query syntax (#118).
//
// Android's system SQLite has FTS4 but neither FTS5 nor
// SQLITE_ENABLE_FTS3_PARENTHESIS. In FTS4's standard syntax a bare `AND` is
// an ordinary word, so `"disput*" AND "prem*"` also required the word "and"
// and matched nothing. The bundled FFI SQLite has no FTS4 at all, so the
// expression is checked directly, and FTS5 behaviour through the database.
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/data/local/app_database.dart';
import 'package:my_little_crm/data/local/interaction_repository.dart';
import 'package:my_little_crm/data/local/party_repository.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';

void main() {
  group('MATCH expression', () {
    test('FTS4 joins quoted prefix terms with spaces, never a bare AND', () {
      final expression = AppDatabase.matchExpression('disput prem', fts4: true);
      expect(expression, '"disput*" "prem*"');
      // Outside quotes, AND/OR/NOT would be literal words in FTS4's
      // standard syntax.
      final unquoted = expression.replaceAll(RegExp(r'"[^"]*"'), ' ');
      expect(unquoted.trim(), isEmpty);
    });

    test('FTS5 keeps its prefix form, joined the same way', () {
      expect(
        AppDatabase.matchExpression('disput prem', fts4: false),
        '"disput"* "prem"*',
      );
    });

    test('words are split on anything but letters and digits', () {
      expect(
        AppDatabase.matchExpression('  Énergie, BS-841902 ', fts4: true),
        '"Énergie*" "BS*" "841902*"',
      );
      // Typed operators and quotes become plain quoted words.
      expect(
        AppDatabase.matchExpression('a AND "b" OR -c', fts4: true),
        '"a*" "AND*" "b*" "OR*" "c*"',
      );
      expect(AppDatabase.matchExpression(' -*" ', fts4: false), isEmpty);
    });
  });

  test('FTS5 multi-word search still needs every word, in any order', () async {
    final db = await AppDatabase.inMemory();
    addTearDown(db.close);
    final service = CrmService(
      parties: LocalPartyRepository(db),
      interactions: LocalInteractionRepository(db),
      clock: FixedClock(DateTime.utc(2026, 11, 11)),
    );
    final both = await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'Insurance',
        summary: 'Premium payment remains disputed',
      ),
    );
    await service.createInteraction(
      const CreateInteractionCommand(
        partyName: 'Insurance',
        summary: 'Premium paid on time',
      ),
    );
    expect(
      (await service.searchInteractions('disput prem')).single.id,
      both.id,
    );
    expect((await service.searchInteractions('PREM paym')).single.id, both.id);
    expect(await service.searchInteractions('disput and prem'), isEmpty);
  });
}
