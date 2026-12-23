# My Little CRM

My Little CRM is a little CRM tool for home users who want to keep track of
their communications: who they spoke with and what was said.

## Why My Little CRM?

Important conversations and details can be scattered across services and
companies. Keeping your own record gives you something to refer back to and
helps you stay ahead.

## What it’s for

Use My Little CRM to keep track of:

- Who you communicated with
- What you discussed

My Little CRM is intended for personal, at-home use.

## Development

This Flutter application targets Windows, macOS, Linux, Android, and iOS. It
is local-first: the core app does not need an account or a network connection.
See [platform notes](#platform-notes) for what each platform supports.

```sh
flutter pub get
flutter run -d macos # or ios, android, windows, linux
```

Install Flutter stable with its matching Dart SDK, then run `flutter doctor` and
install the toolchains it identifies for the host platform. Use `flutter devices`
to choose a device ID. Windows builds require Windows and Visual Studio C++ tools;
Linux builds require Linux and the desktop GTK toolchain; Apple builds require
macOS and Xcode; Android builds require the Android SDK. The web build is a
disposable demo with sample data, not a release target: see [browser demo](docs/WEB-DEMO.md),
including [how to publish it](docs/WEB-DEMO.md#publish).

To pick a target without looking up IDs, use the run helper. With no argument it
lists running devices, launchable emulators and (on macOS) shut-down iOS simulators;
with a name or ID it boots the simulator/emulator if needed and runs the app there.
Matching is case-insensitive, and extra arguments are passed to `flutter run`.

```sh
scripts/run.sh                    # macOS / Linux (zsh)
scripts/run.sh "iPhone 18 Pro"
scripts/run.sh macos --release
scripts/run.sh chrome             # the in-memory browser demo
scripts/web-demo.sh               # release Wasm demo at http://localhost:8080
scripts/web-demo.sh package       # zip the demo to upload to a web server
```

```powershell
.\scripts\run.ps1                 # Windows
.\scripts\run.ps1 windows
.\scripts\run.ps1 "swoovr-pixel"
```

These helpers, `flutter run` and `flutter build` always sign Android builds with
the debug key. Only release builds use the release key.

**To publish a release** for Android, macOS and Windows, bump the version in
`pubspec.yaml`, add a matching `CHANGELOG.md` section, then push a commit whose
whole message is `release` to `main`:

```sh
git commit --allow-empty -m release && git push origin main
```

> **Paused since 17 December 2026.** GitHub Actions builds and publishes nothing
> for now: see [GITHUB-ACTIONS.md](docs/GITHUB-ACTIONS.md).

GitHub Actions (`release.yml`) builds all three platforms and creates release
`v<version>`. It holds the signing secrets, notarizes macOS and publishes the
web demo. It doesn't run `flutter analyze` or the tests itself: `Flutter
validation` has already run them on that commit's pull request and on `main`.

**To release locally** (signed APK + Google Play AAB), use `frk` from
[flutter-release-kit](https://github.com/repasscloud/flutter-release-kit).
It's the same tool and the same steps as in every other app. It reads
[`release.yaml`](release.yaml), runs `flutter analyze` and `flutter test`
first, builds and checks the signed files in `dist/vX.Y.Z/`, and makes the
release commit and tag. It never pushes or uploads anything: you push, and you
upload the AAB to Google Play by hand.

```sh
frk release v1.2.0 android --no-bump --dry-run   # rehearse
frk release v1.2.0 android --no-bump             # dist/v1.2.0/ + tag
git push origin main v1.2.0
```

`--no-bump` keeps the build number in `pubspec.yaml`, so Android has the same one
as the App Store.

See the [release guide](docs/ANDROID-RELEASE.md) and flutter-release-kit's
[RELEASING.md](https://github.com/repasscloud/flutter-release-kit/blob/main/doc/RELEASING.md).

## Stage 1 workflow

- **Record** a company or person, communication method, date, summary, and
  optional contact, references, commitment and follow-up. Parties group
  interactions into newest-first histories.
- **Search** notes, names, contacts and references. Results load as you
  scroll, and multi-word searches match records containing every word.
- **Follow-ups** are grouped into overdue, due today and upcoming, and the
  counts stay current as deadlines pass. Complete one (with **Undo**), tap it
  to open its record, and reopen it from **Recently completed**.
- **Reminders**: each open follow-up can notify you on Android, iOS and macOS,
  even with no network. You can hide the details shown in reminders (see
  [Privacy](#privacy)).
- **Parties**: filter the list, see each party's interaction count and last
  contact, and rename, merge or delete a party, with **Undo** for merge and
  delete. Interactions can be moved to another party or deleted (with undo).
- **Export** a party's history, or everything, as PDF or JSON through the
  native save dialog. **Export everything** (top-right menu) writes one
  versioned JSON file, which can be imported into an empty ledger on a new
  device. Imports are checked before anything is written.
- **Back up and restore** the whole ledger as one `.crmbackup` file
  ([guide](docs/BACKUP-RESTORE.md)). A restore is checked before it replaces
  anything, and the current ledger is kept until the restore has succeeded.
- **Attach files**, up to 25 MB each, to an interaction, and open them in the
  device's own apps.
- **Seven languages**: English, German, Spanish, French, Italian, Korean and
  Portuguese. The app follows the device's language, or the one you choose in
  **More options > Settings** ([details](docs/LOCALIZATION.md)).
- **Light and dark themes** follow the system, or the one you choose in
  **Settings**. On tablets, desktop windows,
  Split View and folding phones, the app uses a navigation rail and shows
  lists and details side by side when they fit, keeping your place and any
  unsaved edit when the window changes size.
- **Desktop keyboard shortcuts** for adding, searching and switching sections
  ([list](docs/KEYBOARD-SHORTCUTS.md)). Closing an edited interaction asks
  before discarding your changes.

### Privacy

Exports (PDF and JSON) and `.crmbackup` backups are **not encrypted** and
contain readable personal records: keep them in a location you trust. The
destination you pick in the save dialog may itself be a cloud provider.

The primary SQLite database stays in the application's support directory
([where it lives](docs/PLATFORM-SETTINGS.md#where-the-database-lives)). Before
a database upgrade, the app saves a copy beside it
([details](docs/PLATFORM-SETTINGS.md#copies-made-before-a-schema-upgrade)).
Core recording, search, follow-ups, reminders, export and backup work offline
without an account, and the app sends nothing over the network.

Reminders show the party name and a short summary. To keep those off your
lock screen, open **More options > Settings** and turn off **Show details in
reminders**. Reminders then say only "Follow-up due", and tapping one still
opens the record.

Stage 1 does not yet include app-entry PIN/biometrics, encrypted backups,
recovery kits, calendar export, or cloud sync.

Attached files are stored in the app's own database, up to 25 MB each.
Opening one hands a temporary copy to another app on the device; changes made
there are not saved back. The app deletes those copies the next time it starts.
Backups include attached files; the JSON and PDF exports list their names only.
Android automatic cloud backup and device-transfer extraction of app storage
are disabled. Other operating-system backup behavior remains controlled by the
platform and its user settings. Device security protects the current local
database; app-level encryption follows in a separate security stage.

### Platform notes

| Platform | Reminders | Notes |
| --- | --- | --- |
| Android | Yes. Android 13+ asks for notification permission the first time a follow-up needs a reminder. Delivery is inexact and can be a few minutes late, or later with some vendors' battery savers. | Reminders come back after a restart or app update. |
| iOS / iPadOS | Yes. Asks for permission the first time a follow-up needs a reminder. iOS keeps up to 64 pending notifications, so only the soonest 60 are scheduled at once. | iPhone Duo: the closed (outer) display is supported, with navigation in the system's side column, checked in the simulator. The open posture is not verified yet ([details](docs/IPHONE-DUO.md)). |
| macOS | Yes. Asks for permission the first time a follow-up needs a reminder. | Apple Silicon only. Keyboard shortcuts use ⌘. |
| Windows | No | Keyboard shortcuts use Ctrl. |
| Linux | No | Keyboard shortcuts use Ctrl. |
| Web demo | No | Throwaway sample data; no backup or restore. Only Esc is a shortcut, so the browser keeps its own. |

Reminders have been checked with builds, automated tests and an iOS simulator
smoke test, not yet on real devices. Platform folders and builds alone do not
establish acceptance on every operating system. See [Stage 1 review evidence](docs/delivery/STAGE-1-REVIEW.md)
for corrections, migration behavior, and remaining platform-acceptance limits.

## Documentation

- [Platform settings](docs/PLATFORM-SETTINGS.md): app identity, where the
  database lives, upgrade copies, reminders and their permissions
- [Languages and how to add one](docs/LOCALIZATION.md#adding-a-language): where
  the translations are, and every file a new language needs
- [Backup and restore](docs/BACKUP-RESTORE.md): the `.crmbackup` format and
  how restore checks a file
- [Export formats](docs/EXPORT-FORMATS.md): the JSON exports
- [Keyboard shortcuts](docs/KEYBOARD-SHORTCUTS.md)
- [iPhone Duo](docs/IPHONE-DUO.md): what the app supports and what was tested
- [Running on simulators and phones](docs/RUNNING-ON-DEVICES.md): ready-to-paste
  commands
- [Browser demo](docs/WEB-DEMO.md)
- [Dependencies](docs/DEPENDENCIES.md)
- Releasing: [Android](docs/ANDROID-RELEASE.md), [Apple](docs/APPLE-RELEASE.md),
  [GitHub and Homebrew](docs/GITHUB-RELEASE.md),
  [Apple setup](docs/APPLE-SETUP.md), [Play Store listing](docs/play-store/README.md)
- [YouTube videos](docs/YOUTUBE.md): how to make them, and the titles, descriptions and tags
- [Stage 1 review evidence](docs/delivery/STAGE-1-REVIEW.md)

## Verification

```sh
flutter analyze
flutter test
flutter test integration_test/core_journey_test.dart -d macos
flutter build macos --debug
```

## Continuous integration

> **Paused since 17 December 2026.** GitHub Actions builds and publishes nothing
> for now: see [GITHUB-ACTIONS.md](docs/GITHUB-ACTIONS.md).

The `Flutter validation` workflow runs on every pull request and on every push
to `main`. Configure branch protection to require its checks before merging:

- `Flutter validation / Analyze and unit tests` (format check, `flutter analyze`, `flutter test`)
- `Flutter validation / macOS integration`
- `Flutter validation / Linux integration`
- `Flutter validation / Web demo (Wasm)` (uploads the demo site as an artifact)

The `Platform matrix` workflow is the wider, unsigned check: Windows, macOS,
Linux, an Android emulator (API 34 and 35) and an iOS simulator each build the
app and run the integration journey. It's manual, so it doesn't slow every
pull request. Run it from the Actions tab or with
`gh workflow run platform-matrix.yml --ref main`, or add the `platform-matrix`
label to a pull request. It uses no secrets and publishes nothing.

The large-ledger benchmark is not part of CI; run it with
`flutter test tool/benchmark/ledger_benchmark_test.dart`.

Use an emulator or disposable test device for the integration journey. It creates
a temporary SQLite database, records three interactions (including one through the editor), searches a partial case
number, completes a follow-up, reopens the database, and verifies all three records
remain in the party history. Replace `macos` with an available supported target
to repeat acceptance there. Platform folders alone do not establish acceptance
on all five operating systems.
