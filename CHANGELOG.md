# Changelog

All notable changes to My Little CRM are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and versions follow [Semantic Versioning](https://semver.org/).

## [1.2.0] - 2026-12-15

File attachments, seven languages, reminders, backup and restore, undo
everywhere, a refreshed look that adapts to folds and split screens, and many
data-safety fixes.

### Added

- **File attachments**: **Attach files** in the interaction editor adds any
  files, up to 25 MB each. Tap one to open it in the device's app for its
  type, save a copy, or remove it. Timelines show a paperclip and the number
  of files. Files are kept inside the app's own database, so backups include
  them and undoing a delete or merge brings them back. The JSON and PDF
  exports list file names only. The web demo saves a copy instead of opening.
- **Phone number and email address**: an optional field in the interaction
  editor, a phone number for Phone and SMS and an email address for Email. It
  is shown in the party's history, found by search (however a number is
  spaced) and included in exports and backups.
- **Roomier interaction editor**: on a computer or tablet it is wider, with
  fields side by side, so the whole form shows without scrolling, and the
  notes box grows with the text. Phones get tighter spacing and more room for
  the fields, either way up. On macOS the window opens at 1100 x 800 instead
  of 800 x 600 and remembers its size and place.
- **Languages** (#92): English, Deutsch, Español, Français, Italiano, 한국어
  and Português. The app follows the device's language; choose another under
  **More options > Settings > Language**. Screens, dates, reminders and PDF
  reports are translated. The translations have not been reviewed by native
  speakers yet. See `docs/LOCALIZATION.md`.
- **RePass Cloud intro**: a two-second animation the first time the app is
  opened. A tap skips it, and it is not shown again. The demo never shows it.
- **Version and Contact support** in **More options > Settings**. Contact
  support opens a new message in the device's own email app; the app sends
  nothing itself.
- **Open Source Licences** (#127) in **More options > Settings > Legal**: a
  searchable list of the software, fonts and icons in the app, each with its
  full licence text. It works offline.
- **Korean in PDF reports**: records with Korean text can now be exported as
  PDF, whatever language the app is in. They used to be refused.
- **Follow-up reminders** (#108): each open follow-up gets a local
  notification on Android, iOS and macOS, at its due time, or at 09:00 on its
  day for all-day follow-ups. Tapping one opens the record, even when the
  notification starts the app. Everything happens on the device, with no
  server, push service or account. The app asks for notification permission
  only when a saved follow-up first needs a reminder, never at launch. If
  permission is off, the Follow-ups screen says so and offers to ask again.
  Windows, Linux, the web demo and `DEMO_MODE` don't show reminders. See
  "Follow-up reminders" in `docs/PLATFORM-SETTINGS.md`.
- **Hide details in reminders** (#121): **More options > Settings > Show
  details in reminders**. On by default. When it is off, reminders say only
  "Follow-up due", so nothing personal shows on the lock screen, and tapping
  one still opens the record. Changing it updates reminders that haven't been
  shown yet.
- **Backup and restore** (#115): **Back up…** saves the whole ledger as one
  `.crmbackup` file through the save dialog. **Restore from backup…** checks
  the file thoroughly before it replaces anything, shows the backup's date
  and counts for confirmation, keeps a copy of the current ledger, and goes
  back to that copy if anything fails. Backups are **not encrypted**; keep
  them somewhere you trust. Backups from older versions restore and are
  upgraded; backups from newer versions are refused. Not available in the
  demo. See `docs/BACKUP-RESTORE.md`.
- **Undo, open and review follow-ups** (#100): completing a follow-up offers
  **Undo**. Tapping a follow-up opens its record. A collapsible **Recently
  completed** section lists finished follow-ups, each with **Reopen**.
- **Completion time** (#122): the app now records when each follow-up was
  completed, keeps it through edits, clears it on reopen, and includes it in
  exports and backups.
- **Undo party delete and merge** (#111): deleting or merging a party offers
  **Undo**, which puts everything back exactly as it was, with the original
  record IDs.
- **Party list** (#110): a filter field, an interaction count and last-contact
  date on each party, and a way to delete a party that has no interactions.
- **Keyboard shortcuts** on desktop (#120): ⌘N / Ctrl+N adds an interaction,
  ⌘F / Ctrl+F searches, ⌘1–4 / Ctrl+1–4 switch sections, and Esc closes the
  nearest thing first. Shortcuts are listed under **More options > Keyboard
  shortcuts** and shown in tooltips. The web demo keeps the browser's own
  shortcuts and uses only Esc. See `docs/KEYBOARD-SHORTCUTS.md`.
- **Unsaved changes are protected** (#120): closing an edited interaction
  with Esc, Back, a tap outside or a swipe asks before discarding it.
- **Light and dark themes** (#117) that follow the system, or the one chosen
  under **More options > Settings > Appearance**, with clearer timelines:
  party, summary, then date and method, and follow-up states written in words
  ("Follow-up overdue (was due …)").
- **Helpful empty, loading and error states** on every screen (#117), such as
  "You're all caught up" on Follow-ups. Errors offer **Try again**.
- **iPhone Duo** (#112, #113): closed, or open on its side, the navigation, Add
  and More options stand in the system's side column, under the clock. Add is
  a coloured round button. Open flat, the interaction editor uses the width of
  the screen. Other devices are unchanged. See `docs/IPHONE-DUO.md`.
- **Split View and folds** (#105): the list and detail panes share the window
  in proportion, fall back to one pane when two won't fit, and keep content
  clear of a hinge or fold.
- While the on-screen keyboard is up, the editor shows a Save / Follow-up /
  Done bar just above it, so Save is always reachable and can't submit twice.
  On foldables that report a fold (iPhone Duo, Android), the editor stays
  above a horizontal fold or moves into one half of a vertical one (#67).

### Changed

- **The logo is in the header**, beside the name.
- **The interaction editor has room to breathe**: its boxes no longer touch or
  overlap their labels, and **Save** and **Delete** stay in view below the
  form instead of scrolling away. **Attach files** sits beside the title.
- **Database schema 7** (completion times #122, attachments, and phone numbers
  and email addresses). The first launch after updating upgrades the database
  once. Before it does, the app saves a copy beside it,
  `crm.sqlite.pre-v4-<time>Z.bak` (#106). The upgrade is all-or-nothing: if it
  fails, the old database is left as it was. The newest 3 copies are kept.
  See "Copies made before a schema upgrade" in `docs/PLATFORM-SETTINGS.md`.
- **Startup can recover** (#106): while the database opens, the app shows a
  loading screen. If it can't open, it says nothing was changed or deleted and
  offers **Try again**. It never resets the database or switches to the demo.
- **Resizing keeps your place** (#99): folding or unfolding, rotating, Split
  View and desktop window resizes keep the selected section, selection,
  search, scroll position and any half-written interaction.
- **Search is faster on large ledgers** (#107): it waits for you to stop
  typing, loads results 50 at a time as you scroll, and says when it is
  searching, found nothing or failed (with **Try again**). Long party
  histories and the party list scroll smoothly.
- **Overdue counts stay current** (#95): the overdue badge and the Follow-ups
  groups update when a deadline or midnight passes, without needing an edit.
- **PDF exports** (#96, #104): field labels such as **References:** and
  **Follow-up:** are bold, methods and statuses read as words ("Phone",
  "Completed"), and party names print at heading size again.
- **Party exports** (#104) are named `<party>-history-YYYY-MM-DD`. The
  one-party PDF is made in the background with a progress dialog. Full exports
  are dated by your local day. Export formats are described in
  `docs/EXPORT-FORMATS.md`.
- Exports now include each party's creation date (#102). Older versions
  ignore it.
- Methods and statuses read as words everywhere in the app (#85, through
  #104), and the method icon has a spoken label (#117).
- Dependencies updated within their current versions (#94); the web demo now
  uses SQLite 3.9.3's WebAssembly build.

### Fixed

- **Multi-word search on Android** returned nothing (#119). It now matches
  records containing all the words, as on other platforms.
- **Imports are checked before anything is written** (#97). A damaged or
  inconsistent file (duplicate IDs, missing parties, invalid dates, names that
  differ only in case) is refused with a specific reason and changes nothing.
  After an import, the app reports what was actually stored.
- **Saving can't half-finish** (#102): creating an interaction with a new
  party, or moving one, is saved all at once. Completing a follow-up can no
  longer overwrite an edit made at the same moment.
- An edit can no longer bring back an interaction that was deleted in the
  meantime (#111).
- Completing or reopening a follow-up that changed in the meantime is refused
  with a message instead of overwriting it (#100).
- Importing, restoring or renaming a party now keeps its original creation
  date (#102).
- One-party JSON exports lost follow-up times (#104).
- Cancelling the time after picking an interaction's date no longer loses the
  date (#120). A date in the future, or a follow-up before its interaction,
  now gets a gentle hint (#120).
- A failed "load more" on the home list no longer retries endlessly (#117).
- Text no longer overflows at 200 % text size in the method menu and
  Follow-ups headers, and the party suggestions and merge dialog fit small
  windows (#117).

### Security & privacy

- Reminders show only the party name and a short summary, never contact
  names, reference numbers or commitments. On Android a locked screen shows
  only that a notification exists. Turn details off entirely with **Show
  details in reminders** (#121).
- **New permission:** notifications, asked for only when a follow-up needs a
  reminder (#108). On Android 13 and later this is `POST_NOTIFICATIONS`. The
  app also restores reminders after a restart or update, and schedules them
  inexactly, so no exact-alarm permission is needed and a reminder can arrive a
  few minutes late.
- `.crmbackup` files, like JSON and PDF exports, are **not encrypted**
  (encryption is planned in #93).
- Errors are now logged on the device only, never sent anywhere, and the
  logs never contain record contents (#106). A test checks that the app uses
  no network APIs (#114).
- iOS and macOS builds declare that the app uses no non-exempt encryption,
  for App Store review (#98).

### Known limitations

- Reminders are not available on Windows, Linux or the web demo. With more
  than 60 upcoming reminders, later ones are scheduled as earlier ones fire
  while the app is open, or the next time it opens.
- Reminders, Split View, fold handling and the iPhone Duo layout have been
  checked in simulators and automated tests, not yet on every real device.
  The iPhone Duo open (unfolded) posture has not been verified.

### Development

- A manual platform matrix in CI builds and runs the app's journey on
  Windows, macOS, Linux, Android emulators and an iOS simulator (#98).
  `Flutter validation` now also checks formatting and runs on `main`.
- New end-to-end journeys, large-ledger time limits and demo isolation tests
  (#114).
- **App Store and Mac App Store**: 1.2.0 is the first version uploaded to App
  Store Connect, for iPhone, iPad and Mac (build 20). Signing and uploads run
  on the Mac, step by step: see `docs/APPLE-RELEASE.md` and
  `docs/APPLE-SETUP.md`.
- **Store listing**: listing text, subtitles and artwork in all seven
  languages, and screenshots for iPhone, iPad, iPhone Duo and Mac, with
  fictional sample data translated per language. `tool/store_listing/app_store.sh`
  remakes them, and `tool/store_listing/app_preview.sh` records the iPhone app
  preview video.
- `scripts/sign-macos.sh` clears the quarantine attribute from the Mac App
  Store provisioning profile, which Apple rejects (ITMS-91109), and fails if
  any file in the app keeps it.
- CI jobs that build or test the app are paused to save GitHub Actions
  minutes; run `flutter analyze` and `flutter test` locally before pushing
  (`docs/GITHUB-ACTIONS.md`).
- **Android**: the signed app bundle and APK are also build 20. They are made on
  the Mac with `frk release v1.2.0 android --no-bump`: see
  `docs/ANDROID-RELEASE.md`.
- The Google Play screenshots, featured graphic and listing text show 1.2.0.
- The web demo can be published again: its check had rejected the app's own
  licence texts.

## [1.1.2] - 2026-11-16

Try My Little CRM in a browser: a disposable WebAssembly demo.

### Added

- **Browser demo** (#30): My Little CRM now runs in a browser, compiled to
  WebAssembly (`flutter build web --release --wasm --dart-define=DEMO_MODE=true`).
  The demo uses an in-memory SQLite database seeded with sample parties,
  interactions and follow-ups. Everything works as normal, and a banner says
  that changes are discarded on refresh. Nothing is stored in the browser,
  and no backend or account is needed. See `docs/WEB-DEMO.md`.
- `DEMO_MODE` build flag: the same throwaway, seeded demo on any platform. It
  never opens the real ledger.
- `scripts/web-demo.sh` builds the demo and serves it locally with the
  hosting headers it needs. A new `Web demo (Wasm)` CI job builds it and
  uploads the static site as an artifact.
- `scripts/web-demo.sh package` zips the demo for uploading to your own web
  server (`--base-href /path/` for a sub-folder). The site includes an
  `.htaccess` for Apache/cPanel and a `_headers` file for Cloudflare Pages
  and Netlify. `docs/WEB-DEMO.md#publish` covers uploading, nginx, Caddy,
  IIS and CDN headers, and how to check the result.

### Fixed

- Running in Chrome no longer shows a blank screen (#30).
  `scripts/run.sh chrome` and `scripts/run.ps1 chrome` now start the demo
  instead of refusing web targets.
- The Cloudflare Pages demo no longer starts blank with "expected magic word
  00 61 73 6d" (#61). A bare `flutter build web` leaves out `sqlite3.wasm`, and
  Pages served `index.html` in its place. `scripts/web-demo.sh deploy` now
  builds with the demo script, refuses to upload unless `sqlite3.wasm` is real
  WebAssembly, publishes with Wrangler and checks the live site. The Release
  workflow runs it after publishing the GitHub release (`web-demo-deploy.yml`).

### Changed

- Opening the database now goes through separate native and web openers,
  so the web build never loads `dart:io`, `dart:ffi` or the native sqflite
  plugin. The PDF report uses `compute`, which falls back to the page's
  thread in browsers.

## [1.1.1] - 2026-11-16

A printable report of the whole ledger, plus maintenance.

### Added

- **Export everything as PDF**: one readable report of every party, ordered
  by name, with its full history. The report opens with a contents section,
  and each party starts on a new page. It is **not encrypted** and **cannot
  be imported**; only the JSON export can be imported. The app says so
  before saving. Large ledgers are laid out in the background with a
  progress dialog (about 11 s for 50,000 interactions). If some text can't
  be drawn in the PDF, the message names the party it is in.

### Changed

- Removed unused packages (`flutter_riverpod`, `go_router`,
  `cupertino_icons`) and updated the others to their latest compatible
  versions. `docs/DEPENDENCIES.md` lists the versions held back on purpose.
- `scripts/run.sh` and `scripts/run.ps1` now refuse web targets such as
  `chrome` with an explanation, instead of starting to a blank screen. Web
  support is planned separately.

### Verified

- The database stays in each platform's private Application Support folder,
  outside the app bundle, and the macOS app is sandboxed with no exceptions.
  Nothing moved; existing data is untouched. See "Where the database lives" in
  `docs/PLATFORM-SETTINGS.md`.

## [1.1.0] - 2026-11-16

Record management, a desktop and tablet layout, and a full export for moving
to a new device.

### Added

- **Delete** an interaction from its editor, with confirmation and **Undo**.
  Deleted records disappear from history and search.
- **Party editor**: rename a party, merge a duplicate (such as a typo) into
  another party, or delete a party. Deleting states how many interactions go
  with it. Renaming to an existing name offers to merge instead.
- **Move an interaction** to a different party by changing its party in the
  editor. It keeps its record ID and creation time.
- **Follow-ups grouped** into Overdue, Due today and Upcoming. Overdue items
  are labelled in words as well as colour, and the navigation shows an
  overdue count.
- **Optional due time** for follow-ups. Without a time, a follow-up is due by
  the end of its day.
- **Export everything** to a single versioned JSON file, and import it into an
  empty ledger on a new device. The file is **not encrypted**, and the app
  says so before saving.
- **Responsive layout**: a navigation rail on tablets and desktop windows,
  lists and details side by side on wide windows, and the editor as a dialog
  instead of a full-width sheet.

### Changed

- Dates and times follow the device locale and 12/24-hour setting, with
  "Today", "Yesterday" and "Tomorrow" for nearby days. PDF reports use full
  dates.
- The home list loads 50 interactions at a time as you scroll, instead of the
  whole ledger on every change. With 50,000 interactions, the first page now
  loads in under 1 ms rather than about 0.7 s.
- Database schema 4 adds the follow-up time and indexes for the home and
  follow-up lists. Existing data upgrades automatically. Existing follow-ups
  stay day-only.

## [1.0.0] - 2026-11-12

First public release. My Little CRM is a private, offline-first ledger of your
personal communications: who you spoke with and what was said. It needs no
account and no network connection.

### Added

- **Record interactions** with a company or person: communication method, date,
  summary, and optional contact, references, commitment and follow-up.
- **Method icons** beside each communication type in the Method picker.
- **Party histories** that group every interaction with a company or person,
  newest first.
- **Follow-ups**: an outstanding list you can complete; completed follow-ups stay
  in history, and rescheduled ones reopen correctly.
- **Search** across notes, names, contacts and references. Results open the
  matching interaction directly and stay current after edits or new entries.
- **Export** a party's full chronological history as **PDF** or **JSON** through
  the native save dialog, with full Unicode support in PDFs.
- **Local storage** in an on-device SQLite database in the app's support
  directory. All features work offline.
- Native app name and icon on Android, iOS, macOS, Windows and Linux.

### Fixed

- Search keeps working consistently across SQLite versions, including Unicode
  normalisation of names and notes.
- Party histories are kept separate when names differ only in Unicode form.
- PDF exports no longer drop characters or produce incomplete files for
  non-Latin text.

### Security & privacy

- Android automatic cloud backup and device-transfer extraction of app data are
  disabled.
- Exports are readable reports, not encrypted backups. Store them somewhere you
  trust.

### Known limitations

Not yet included: app-entry PIN or biometrics, encrypted backup and restore,
recovery kits, notifications, calendar export, attachments and cloud sync.
App-level database encryption will come in a later security release. Until
then, your device's own security protects the local database.

### Installing on Android

1. Download the `.apk` file from this release on your phone.
2. When prompted, allow your browser or file manager to install unknown apps.
3. Open the file and tap **Install**. Play Protect may warn about an unknown
   developer; this is expected for apps installed outside Google Play.

[1.2.0]: https://github.com/repasscloud/my-little-crm/releases/tag/v1.2.0
[1.1.2]: https://github.com/repasscloud/my-little-crm/releases/tag/v1.1.2
[1.1.1]: https://github.com/repasscloud/my-little-crm/releases/tag/v1.1.1
[1.1.0]: https://github.com/repasscloud/my-little-crm/releases/tag/v1.1.0
[1.0.0]: https://github.com/repasscloud/my-little-crm/releases/tag/v1.0.0
