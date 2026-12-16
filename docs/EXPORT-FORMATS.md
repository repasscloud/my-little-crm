# Export formats

My Little CRM writes three kinds of export. None of them is encrypted.

| Export | Suggested file name | Importable |
| --- | --- | --- |
| Export everything (JSON) | `my-little-crm-export-YYYY-MM-DD.json` | Yes, into an empty ledger |
| Export everything (PDF) | `my-little-crm-report-YYYY-MM-DD.pdf` | No |
| One party's history (JSON) | `<party-slug>-history-YYYY-MM-DD.json` | No |
| One party's history (PDF) | `<party-slug>-history-YYYY-MM-DD.pdf` | No |

`YYYY-MM-DD` is the **local** calendar day when the export was made, taken
from the app's clock. Before #86 the full exports used the UTC day.

## Party slug

The party name, made safe as a file name on Windows, macOS, Linux, Android and
iOS (`lib/features/export/export_file_names.dart`):

- Letters in any script, combining marks and digits are kept and lower-cased
  (`Renée — Énergie` becomes `renée-énergie`, `東京保険` stays `東京保険`).
- Every other run of characters (spaces, punctuation, emoji, control
  characters and the reserved `< > : " / \ | ? *`) becomes one `-`. No `-`
  is left at either end, so there is no leading or trailing dot or space.
- At most 48 code points, so the whole name stays under 255 bytes.
- If nothing is left (for example a name made only of emoji), `party` is used.

## Export everything (JSON)

```json
{
  "format": "my-little-crm-ledger",
  "formatVersion": 1,
  "encrypted": false,
  "generatedAt": "2026-11-16T02:15:00.000Z",
  "parties": [{"id": "…", "name": "BrightSure Insurance"}],
  "interactions": [<interaction>, …]
}
```

An interaction with attached files has an `attachments` list of names and
sizes in bytes. The files themselves are not in the export, and an import
ignores the list. Use a backup (docs/BACKUP-RESTORE.md) to keep the files.

## One party's history (JSON)

Since #86 every interaction is written with the same serializer as Export
everything (`LedgerSnapshot.interactionToJson`), so a follow-up's `hasTime`
is kept. The file has its own `format` so it is never mistaken for a full
export, and it keeps `schemaVersion: 1` from the first version of this file
for readers that check it.

```json
{
  "format": "my-little-crm-party-history",
  "formatVersion": 1,
  "schemaVersion": 1,
  "encrypted": false,
  "generatedAt": "2026-11-16T02:15:00.000Z",
  "party": {"id": "…", "name": "BrightSure Insurance"},
  "interactions": [<interaction>, …]
}
```

Interactions are oldest first. Files made before #86 have only
`schemaVersion`, `generatedAt`, `party` and `interactions`, and their
follow-ups have no `hasTime`; read a missing `hasTime` as `false` (day only),
as the importer does.

## Interaction

```json
{
  "id": "…",
  "partyId": "…",
  "timestamp": "2026-11-10T03:45:00.000Z",
  "createdAt": "2026-11-10T03:46:00.000Z",
  "method": "sms",
  "contactName": "Priya",
  "contactAddress": "021 555 123",
  "summary": "Agreed a call back at a set time",
  "referenceNumbers": ["BS-1"],
  "commitment": "Call back with the quote",
  "followUp": {
    "dueAt": "2026-11-20T04:30:00.000Z",
    "hasTime": true,
    "status": "open"
  }
}
```

- Times are ISO 8601 in UTC. A day-only follow-up (`hasTime: false`) stores
  local midnight at the start of the due day.
- `method` is one of `phone`, `email`, `sms`, `letter`, `chat`, `other`, and
  `status` is `open` or `completed`. These stored names never change; the app
  shows them as Phone, Email, SMS, Letter, Chat, Other, Open and Completed
  (#85).
- `contactName`, `commitment` and `followUp` may be `null`.
- `contactAddress` is the phone number (`phone`, `sms`) or email address
  (`email`). It is left out when there is none, and older exports lack it.

## PDF reports

PDFs are readable reports, not data files. Interaction headings and
follow-up dates use the device locale and local time (for example
`Tue, 10 Nov 2026 14:15 - SMS`), falling back to US English when the bundled
font cannot draw the locale's characters. `Record` (the interaction ID) and
`Created` (ISO 8601 UTC) stay machine-precise so a printed entry can be
matched to a JSON export.
