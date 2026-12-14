# Backup and restore

"Back up…" and "Restore from backup…" in the app bar's **More options**
menu save the whole ledger to one file and put it back (#44). This first
slice is **not encrypted**; passphrase encryption is #93.

The readable exports stay separate: "Export everything (JSON)" is for
moving records into an empty ledger and "Export everything (PDF)" is a
report. A backup is a copy of the database itself.

Backup and restore are native only (Android, iOS, macOS, Windows, Linux).
The web demo and `DEMO_MODE` builds keep their data in memory and say
"Backup and restore are not available in the demo."

## The `.crmbackup` file

A standard ZIP archive with exactly two entries:

| Entry | Contents |
| --- | --- |
| `manifest.json` | What the file is (below) |
| `crm.sqlite` | A consistent SQLite snapshot of the whole ledger |

```json
{
  "format": "my-little-crm-backup",
  "formatVersion": 1,
  "encrypted": false,
  "schemaVersion": 4,
  "appVersion": "1.1.2+18",
  "createdAt": "2026-12-01T09:30:00.000Z",
  "counts": {"parties": 2, "interactions": 3},
  "database": {"file": "crm.sqlite", "sha256": "<64 hex digits>"}
}
```

- `formatVersion` changes only when the container changes. A newer one is
  refused.
- `schemaVersion` is the database schema (`AppDatabase.schemaVersion`).
- `sha256` is the checksum of the `crm.sqlite` bytes.
- The counts are shown before a restore, and must match the snapshot.

Because it is a plain ZIP, the snapshot can be taken out with any unzip
tool and opened with `sqlite3` if the app is ever unavailable.

## Making a backup

The snapshot is written with `VACUUM INTO` from the app's own open
connection into a temporary file. The result is one self-contained file
with no `-wal`/`-shm` sidecars, as of a single point in time. The live
file is never copied. The temporary file is deleted once the archive has
been built. The archive is then saved with the platform's save picker.

## Restoring

Nothing live is touched until every check has passed:

1. **The file:** a readable ZIP with exactly `manifest.json` and
   `crm.sqlite`; the right `format`; a `formatVersion` and
   `schemaVersion` this app understands; the SHA-256 matches; the
   snapshot starts with the SQLite header.
2. **The confirmation:** shows the backup's date and counts. Cancelling
   changes nothing.
3. **The database, in a temporary file** (`crm.sqlite.restore-candidate`
   beside the live file, so the final step is a rename): its
   `user_version` must match the manifest. An older schema is upgraded
   there by the normal migrations, with no pre-upgrade copy, since the
   backup file itself is the original. Then:
   - `PRAGMA integrity_check` and `PRAGMA foreign_key_check` must pass.
   - **Schema:** the file must have every table, column, index and
     trigger, and the search table, that a newly created database has. The
     reference database is built in memory by the app's own schema code.
     Extra objects are allowed. The search table may be FTS5 or FTS4, and
     its FTS shadow tables are not compared.
   - **Write path:** a synthetic party and interaction (with a reference
     and a follow-up) are saved, found through search, changed and deleted
     with the app's own write code, inside a transaction that is always
     rolled back. This catches a file that has every object but a broken
     trigger.
   - The ledger is read and given the same validation as importing an
     export (#63), and the counts must match the manifest.
4. **Keep the current ledger:** `VACUUM INTO`
   `crm.sqlite.pre-restore-<yyyyMMddTHHmmssSSS>Z.bak` beside it. It is one
   self-contained file. The newest 3 are kept.
5. **Swap:** close the connection, delete any `-wal`/`-shm`/`-journal`
   sidecars, rename the candidate onto `crm.sqlite`, and reopen.
6. **Roll back on failure:** if the swap or the reopen fails, the kept
   copy is copied back over `crm.sqlite` and reopened. The error is shown
   as "Could not restore. Your ledger was not changed."

The candidate file is always removed afterwards.

### How the app refreshes

`AppDatabase` swaps its connection in place (`replaceFile`), so the
repositories and `CrmService` the app already holds keep working on the
restored file. `CrmService.restoreBackup` then bumps `revision`, the same
signal every screen already listens to after an edit. This is simpler and
safer than re-running the `AppBootstrap` open: the navigation state is kept,
no second database is open at any time, and there is no window where the
widget tree points at a closed service.

## Putting a kept copy back by hand

A `crm.sqlite.pre-restore-*.bak` file is a complete database, like the
pre-upgrade copies described in
[PLATFORM-SETTINGS.md](PLATFORM-SETTINGS.md#copies-made-before-a-schema-upgrade):

1. Quit the app.
2. In the app's data folder, move `crm.sqlite` (and any `crm.sqlite-wal`
   and `crm.sqlite-shm`) somewhere safe.
3. Copy the `.bak` file to `crm.sqlite`.
4. Start the app.

## Tests

`test/data/backup_restore_test.dart` runs on disposable temporary
databases. It covers:

- a round trip into a different ledger, giving an equal snapshot;
- corrupted, truncated and empty files, and a wrong checksum;
- a missing manifest or database, an extra entry, and a broken manifest;
- another format, a newer format or schema, and a schema or counts that
  don't match the file;
- older schemas 1 to 3, upgraded in the temporary file;
- a missing search table, trigger, column or index, and a trigger that
  writes to a missing table, each refused with the live ledger untouched;
- a SQLite file that isn't a ledger, and a ledger that fails validation;
- a failure injected mid-swap that rolls back with the original data and
  connection intact;
- a restore while the app holds the database.

`integration_test/core_journey_test.dart` repeats the round trip with the
platform's native SQLite.
