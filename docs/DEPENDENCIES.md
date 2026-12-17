# Dependencies

Last reviewed on 15 December 2026 with Flutter 3.47.9 / Dart 3.13.7.
Refresh with `flutter pub outdated`, then `flutter pub upgrade` for anything
inside the current constraints, raise the lower bounds in `pubspec.yaml` to
the resolved versions, and rerun `flutter analyze`, `flutter test`, the macOS
integration test and `scripts/web-demo.sh build` (the demo's `sqlite3.wasm`
follows the `sqlite3` version in `pubspec.lock`).

After any change, follow [LICENCES.md](LICENCES.md): GitHub Actions fails on a
licence nobody has reviewed.

## Direct dependencies

| Package | Used for |
| --- | --- |
| `sqflite` | SQLite on Android, iOS and macOS (`lib/data/local/app_database.dart`) |
| `sqflite_common_ffi` | SQLite on Windows and Linux, and in tests |
| `path_provider` | The Application Support folder that holds the live database and `settings.json` |
| `uuid` | Party and interaction IDs |
| `intl` | Localized dates (`lib/core/date_format.dart`) |
| `pdf` | Party-history and whole-ledger PDF reports |
| `file_picker` | Native save/open pickers for exports and imports |
| `flutter_local_notifications` | Follow-up reminders as local notifications on Android, iOS and macOS (`lib/features/reminders/`, #43) |
| `timezone` | Time-zone-aware times for scheduled reminders (`zonedSchedule` requires it) |
| `flutter_timezone` | Reads the device's IANA time zone for `timezone` |
| `iphone_duo` | iPhone Duo status bar column: side tabs, toolbar and Back on the closed outer display (#65); see `docs/IPHONE-DUO.md`. iOS-only plugin, a no-op elsewhere |
| `sqflite_common` | The shared sqflite API the app and the factories use |
| `sqflite_common_ffi_web` | SQLite in the browser for the Wasm web demo (`docs/WEB-DEMO.md`) |
| `open_filex` | Opens a temporary copy of an attached file in another app (`lib/data/local/attachment_opener_io.dart`). Its Android storage permissions are removed in the manifest: files in the app's own cache need none |
| `url_launcher` | Opens the device's email app from **Contact support** (`lib/core/support.dart`). `test/platform/offline_test.dart` allows it in that file only, for `mailto:` only |
| `flutter_localizations` | Flutter's own translated widgets and date pickers (docs/LOCALIZATION.md) |
| `archive` | The ZIP container of `.crmbackup` files (docs/BACKUP-RESTORE.md); already locked through `pdf` and `image` |
| `crypto` | SHA-256 of the backup's database snapshot; already locked through `uuid`, `pdf` and `sqlite3` |

Development only: `url_launcher_platform_interface` replaces `url_launcher`
in tests. `msix` (added for 1.2.0) can package the Windows app as an
MSIX. Nothing uses it yet: there is no `msix_config`, and the Windows
release is still a ZIP.

Removed in v1.1.1, because none of them was used: `flutter_riverpod`
(its only use was an empty `ProviderScope`), `go_router` (never imported;
the app uses `Navigator`) and `cupertino_icons` (no `CupertinoIcons` usage).
Re-add one only together with code that uses it.

`archive` and `crypto` became direct in #44. Both were already in
`pubspec.lock` as transitive dependencies, so adding them changed no
locked version and added no new package.

## Held back on purpose

These show as outdated, but they are pinned by a package or by the Flutter
SDK. Don't force them with `dependency_overrides`.

| Package (transitive) | Locked | Latest | Held back by |
| --- | --- | --- | --- |
| `cross_file` | 0.3.5+5 | 0.4.0 | `file_picker` 13.6.3 and its platform packages require `^0.3.5+4` |
| `qr` | 3.0.3 | 4.0.1 | `pdf` → `barcode` 2.2.9 requires `^3.0.0` |
| `bidi` | 2.0.13 | 3.0.0 | `pdf` 3.13.1 requires `^2.0.10` |
| `xml` | 7.1.0 | 7.2.0 | 7.2.0 requires Dart 3.14 (Flutter 3.47.9 ships Dart 3.13.7) |
| `petitparser` | 7.1.0 | 7.3.0 | 7.2.0 and later require Dart 3.14; `xml` 7.1.0 uses it |
| `material_color_utilities` | 0.13.0 | 0.13.1 | pinned by the Flutter SDK |
| `test_api` (dev) | 0.7.12 | 0.7.16 | pinned by `flutter_test` in the Flutter SDK |

They move when `file_picker`, `pdf`, `barcode` or Flutter itself (with a
newer Dart) releases a compatible update; pick them up then with `flutter pub upgrade`.

## 15 December 2026 refresh

Every direct dependency moved to the newest release inside its existing
major version, and the lower bounds in `pubspec.yaml` now match:

| Package | Was | Now | Notes from the changelog |
| --- | --- | --- | --- |
| `file_picker` | 13.3.3 | 13.6.3 | Android save over an existing file no longer leaves old content behind; late web picks no longer lost. 13.6.0 deprecates `allowedExtensions` on `saveFile()`, which the app doesn't pass |
| `sqflite` | 2.4.6 | 2.4.7 | `deleteDatabase` refuses an empty path, `openDatabase` refuses a version above 2³¹−1; optional WAL factory (unused) |
| `sqflite_common` | 2.5.17 | 2.5.18+1 | `END TRANSACTION` treated like `COMMIT`; `deleteDatabase` never deletes a directory |
| `sqflite_common_ffi` | 2.4.7 | 2.4.8 | Adds `databaseFactoryFfiWal` (unused) |
| `sqflite_common_ffi_web` | 1.2.2 | 1.3.2 | `sqlite3.wasm` now comes from the `sqlite3` 3.9.3 release; opt-in OPFS storage (unused, the demo stays in memory) |
| `uuid` | 4.6.0 | 4.7.0 | Monotonic v7 generator, faster parsing; v4 IDs unchanged |

None of them has a breaking change for this app. Transitive updates include
`sqlite3` 3.9.1 → 3.9.3, the `file_picker` platform packages, `jni`,
`http` and `dbus`.

`sqlite3` (the SQLite library behind `sqflite_common_ffi`) moved from
3.5.2 to 3.9.1 in the v1.1.1 review and to 3.9.3 in this one. The search and
migration tests, and the 50,000-interaction benchmark, cover it.
