# Platform settings: app identity, copyright and versions

Where each OS platform keeps the app's name, ID, company, copyright, version,
icon and data location, and which tests break if you change them.

`flutter create` only puts these values into the native project files once.
After that, Flutter does **not** keep them in sync, so a rename has to be
made in every file listed below.

`test/platform/platform_identity_test.dart` checks the values in this guide.
It runs in CI as part of `flutter test`. If you change a value on purpose,
update the matching constant at the top of that test.

## Shared values

| Setting | Value | Used by |
| --- | --- | --- |
| App ID | `com.repasscloud.mylittlecrm` | macOS, iOS, Android, Linux |
| Native test target ID | `com.repasscloud.mylittlecrm.RunnerTests` | macOS, iOS |
| Display name | `My Little CRM` | all platforms, plus `lib/app.dart` |
| Company | `RePass Cloud Pty Ltd` | macOS copyright, Windows file properties |
| Binary / package name | `my_little_crm` | `pubspec.yaml`, Windows/Linux executable, Dart imports |
| Version | `pubspec.yaml` → `version:` | all platforms (see [Versions](#versions)) |

> **Changing the app ID or company moves the user's data.** The database is
> stored at `getApplicationSupportDirectory()/crm.sqlite`
> (`lib/data/local/app_database.dart:24`), and every platform builds that
> folder from these settings. After a change, the app opens with an empty
> database, and the old file stays in the old folder. Any change after release
> needs a migration that copies the old file across.
>
> | Platform | Data folder is built from |
> | --- | --- |
> | macOS | bundle ID: `~/Library/Containers/<bundle id>/Data/Library/Application Support/<bundle id>/` |
> | iOS | bundle ID: a new ID is a different app with its own sandbox |
> | Android | `applicationId`: `/data/data/<applicationId>/` |
> | Windows | `Runner.rc` `CompanyName` and `ProductName`: `%APPDATA%\<CompanyName>\<ProductName>\` |
> | Linux | `APPLICATION_ID`: `~/.local/share/<APPLICATION_ID>/` |

## macOS

| What | File | Key / line |
| --- | --- | --- |
| App name (menu bar, Finder, About panel, `.app` name) | `macos/Runner/Configs/AppInfo.xcconfig` | `PRODUCT_NAME` (line 8) |
| Bundle ID | `macos/Runner/Configs/AppInfo.xcconfig` | `PRODUCT_BUNDLE_IDENTIFIER` (line 11) |
| Copyright, first line (About panel) | `macos/Runner/Configs/AppInfo.xcconfig` | `PRODUCT_COPYRIGHT` (line 14) |
| Copyright, second line | `macos/Runner/Info.plist` | `NSHumanReadableCopyright` (line 26) |
| Native test bundle ID | `macos/Runner.xcodeproj/project.pbxproj` | `PRODUCT_BUNDLE_IDENTIFIER = …RunnerTests` (Debug/Release/Profile) |
| Native test host | `macos/Runner.xcodeproj/project.pbxproj` | `TEST_HOST` (3 places). Must match `PRODUCT_NAME` |
| Minimum macOS | `macos/Runner.xcodeproj/project.pbxproj` | `MACOSX_DEPLOYMENT_TARGET` (currently 12.0) |
| Sandbox / permissions | `macos/Runner/DebugProfile.entitlements`, `macos/Runner/Release.entitlements` | sandbox, user-selected file read/write |
| Icon | `macos/Runner/Assets.xcassets/AppIcon.appiconset/` | PNGs + `Contents.json` |

### Copyright on two lines

An `.xcconfig` file can't hold a newline, and `\n` in it is passed through
literally. So the first line stays in `PRODUCT_COPYRIGHT`, and `Info.plist`
adds an XML newline (`&#10;`) before the second line:

```xml
<key>NSHumanReadableCopyright</key>
<string>$(PRODUCT_COPYRIGHT)&#10;All rights reserved.</string>
```

The About panel then shows:

```
Copyright © 2026 RePass Cloud Pty Ltd.
All rights reserved.
```

To check a build: `plutil -p "build/macos/Build/Products/Debug/My Little CRM.app/Contents/Info.plist" | grep -A1 Copyright`

### Renaming the app

`PRODUCT_NAME` sets both the `.app` folder name and the executable name.
`TEST_HOST` in `project.pbxproj` has both names hard-coded, so update all
three `TEST_HOST` lines whenever `PRODUCT_NAME` changes. If you don't, the
native tests fail with *"Could not find test host for RunnerTests"*. (This
happened after the PR #9 rename, and #19 fixes it.)

## iOS

| What | File | Key / line |
| --- | --- | --- |
| Home-screen name | `ios/Runner/Info.plist` | `CFBundleDisplayName` (line 10) |
| Short bundle name (internal, rarely shown) | `ios/Runner/Info.plist` | `CFBundleName` (line 18): `my_little_crm` |
| Bundle ID | `ios/Runner.xcodeproj/project.pbxproj` | `PRODUCT_BUNDLE_IDENTIFIER` (Runner: Debug/Release/Profile) |
| Native test bundle ID | `ios/Runner.xcodeproj/project.pbxproj` | `PRODUCT_BUNDLE_IDENTIFIER = …RunnerTests` (3 places) |
| Signing team | `ios/Runner.xcodeproj/project.pbxproj` | `DEVELOPMENT_TEAM` (3 places) |
| Minimum iOS | `ios/Runner.xcodeproj/project.pbxproj` | `IPHONEOS_DEPLOYMENT_TARGET` (currently 15.0) |
| Icon / launch screen | `ios/Runner/Assets.xcassets/`, `ios/Runner/Base.lproj/LaunchScreen.storyboard` | |

iOS has no About panel, so no copyright is set. The App Store copyright is
entered in App Store Connect. iOS's `TEST_HOST` points at `Runner.app` and
doesn't depend on the display name.

## Android

| What | File | Key / line |
| --- | --- | --- |
| Launcher name | `android/app/src/main/AndroidManifest.xml` | `android:label` (line 6) |
| App ID (Play Store identity) | `android/app/build.gradle.kts` | `applicationId` (line 19) |
| Kotlin namespace | `android/app/build.gradle.kts` | `namespace` (line 8) |
| Main activity | `android/app/src/main/kotlin/com/repasscloud/mylittlecrm/MainActivity.kt` | `package` line and folder path must match `namespace` |
| SDK levels | `android/app/build.gradle.kts` | `compileSdk`, `minSdk`, `targetSdk` (lines 9, 22, 23; default to Flutter's) |
| Release signing | `android/app/build.gradle.kts` | `signingConfig` (line 36): **still the debug key, so set this before publishing** |
| Backup rules | `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/xml/data_extraction_rules.xml` | backup is off on purpose |
| Icon | `android/app/src/main/res/mipmap-*/ic_launcher.png` | |

To change the namespace, move `MainActivity.kt` to the matching folder and
update its `package` line. Otherwise the app crashes on launch with
`ClassNotFoundException`.

Android has no copyright field. The Play listing holds it.

## Windows

Windows reads these from the executable's version resource (Explorer →
Properties → Details).

| What | File | Key / line |
| --- | --- | --- |
| Company | `windows/runner/Runner.rc` | `CompanyName` (line 92) |
| Description (Task Manager name) | `windows/runner/Runner.rc` | `FileDescription` (line 93) |
| Copyright | `windows/runner/Runner.rc` | `LegalCopyright` (line 96): one line only |
| Product name | `windows/runner/Runner.rc` | `ProductName` (line 98) |
| Internal / file name | `windows/runner/Runner.rc` | `InternalName`, `OriginalFilename` (lines 95, 97). Must match `BINARY_NAME` |
| Executable name | `windows/CMakeLists.txt` | `BINARY_NAME` (line 7) |
| Window title | `windows/runner/main.cpp` | `window.Create(L"…")` (line 30) |
| Icon | `windows/runner/resources/app_icon.ico` | referenced at `Runner.rc` line 55 |

`Runner.rc` is saved in code page 1252, so it uses `(C)` instead of `©`.
`CompanyName` + `ProductName` also set the data folder (see the warning above).

## Linux

| What | File | Key / line |
| --- | --- | --- |
| App ID (GTK / desktop file ID) | `linux/CMakeLists.txt` | `APPLICATION_ID` (line 10) |
| Executable name | `linux/CMakeLists.txt` | `BINARY_NAME` (line 7) |
| Window title | `linux/runner/my_application.cc` | `gtk_header_bar_set_title` (line 48), `gtk_window_set_title` (line 52) |

## Flutter / Dart side

| What | File | Key / line |
| --- | --- | --- |
| Package name (Dart imports) | `pubspec.yaml` | `name:` (line 1). Renaming it changes every `package:my_little_crm/…` import |
| Version | `pubspec.yaml` | `version:` (line 19) |
| Task-switcher / web title | `lib/app.dart` | `MaterialApp(title:)` (line 19) |
| Home app-bar title | `lib/app.dart` | line 91 |

## Versions

Set the version once in `pubspec.yaml` as `version: <name>+<build>`, for
example `1.0.0+15`, or override it per build with
`--build-name` / `--build-number`.

| Platform | `<name>` becomes | `<build>` becomes |
| --- | --- | --- |
| macOS / iOS | `CFBundleShortVersionString` | `CFBundleVersion` |
| Android | `versionName` | `versionCode` |
| Windows | `FileVersion` / `ProductVersion` major.minor.patch | build part |
| Linux | — | — |

## Where the database lives

The live ledger is one SQLite file, `crm.sqlite`, in the app's private
Application Support directory. `defaultDatabasePath()` in
`lib/data/local/database_opener_io.dart` resolves it at run time with
`path_provider`'s `getApplicationSupportDirectory()`; nothing is hardcoded and
nothing is stored inside the app bundle, so the file survives app updates and
new release builds (reviewed in #54).

| Platform | Resolved folder | Comes from |
| --- | --- | --- |
| macOS (App Sandbox) | `~/Library/Containers/com.repasscloud.mylittlecrm/Data/Library/Application Support/com.repasscloud.mylittlecrm/` | bundle ID |
| iOS | `<app container>/Library/Application Support/` | app container |
| Android | `/data/data/com.repasscloud.mylittlecrm/files/` | `applicationId` |
| Windows | `%APPDATA%\RePass Cloud Pty Ltd\My Little CRM\` (Roaming) | `CompanyName` + `ProductName` in `Runner.rc` |
| Linux | `$XDG_DATA_HOME/com.repasscloud.mylittlecrm/` (default `~/.local/share/…`) | `APPLICATION_ID` |

Local preferences (language, appearance, reminder details, whether the
first-open intro has been seen; #109) live beside it in `settings.json`, a small JSON
object written by `JsonFileSettingsStore`
(`lib/data/local/settings_store_io.dart`). Each save writes `settings.json.tmp`
and renames it over the old file, so an interrupted save keeps the previous
settings. Saves run one at a time. Changes made during a save are
coalesced into one save of the latest value. If a save fails, the Settings
dialog says the setting lasts only until the app closes. A missing or unreadable file gives the defaults rather than an
error, and keys an older version does not know are kept when it saves.
Preferences are not part of the ledger, so exports and imports leave them
alone. The demo and the web build keep them in memory only.

The ID values in the right-hand column are **part of the database path**.
Renaming one moves where the app looks, so existing users would see an
empty ledger. A rename needs a migration that copies the old file first.

macOS sandbox entitlements (`macos/Runner/*.entitlements`) are
`app-sandbox` plus `files.user-selected.read-write`, which the native save and
open pickers use for exports and imports. Debug/Profile also has `allow-jit`
and `network.server`, which Flutter needs for hot reload and debugging. There are no
temporary exceptions, so the Release entitlements are acceptable for Mac App
Store review. `test/platform/storage_location_test.dart` guards the file name,
the resolver and the entitlements.

Data persistence across updates depends on the update being the *same app* to
the OS: the same bundle ID / applicationId and, on Android, the same signing
key. On macOS, GitHub release builds are currently ad-hoc signed
(`CODE_SIGN_IDENTITY = "-"`). The container keeps the data, but macOS 14+
can ask the user to allow an app with a different signature to access it.
Developer ID or Mac App Store signing with a fixed Team ID avoids this.

### Copies made before a schema upgrade

When an app update raises the database schema version, `AppDatabase.open`
first writes a backup in the same folder (#80):

```
crm.sqlite.pre-v<old version>-<UTC yyyyMMddTHHmmssSSS>Z.bak
```

- **The backup is one self-contained SQLite file.** It is written with
  `VACUUM INTO`, so it includes anything still in a `crm.sqlite-wal` file.
  There are never `.bak-wal` or `.bak-shm` files to keep with it. On SQLite
  older than 3.27 (Android 7–10), `crm.sqlite` and its WAL are copied with
  no connection open, and the copied WAL is folded into the copy, which must
  pass `integrity_check`. `crm.sqlite` itself is not written to, and the
  result is still one file.
- **No write is in progress.** The version check and `VACUUM INTO` run on a
  short read-only connection, which is closed before the upgrade opens the
  file for writing.
- **A failed backup stops the upgrade.** The backup is written under a
  temporary name and renamed only when it is complete. If writing fails, the
  partial file is deleted, the upgrade does not run, and `crm.sqlite` is
  untouched. The app shows its startup error with **Try again** (#72).
- **Only the newest 3 backups are kept.** Older ones are deleted after a
  successful backup.
- **Only native files are backed up.** The web build and the demo use
  in-memory databases and never write backups.

To restore a backup:

1. Quit the app.
2. Move `crm.sqlite` out of the folder, together with any `crm.sqlite-wal`
   and `crm.sqlite-shm` files. Leaving an old `-wal` or `-shm` file behind
   would mix it with the restored file.
3. Copy the `.bak` file to `crm.sqlite`.

The next launch upgrades the restored file again, writing a new backup first.

`test/data/pre_migration_backup_test.dart` covers this on schema 1, 2 and 3
fixture files, including a WAL-mode file and these restore steps followed
literally.

## Follow-up reminders (local notifications)

Open follow-ups get one local notification each (#43), scheduled on the
device with [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications).
No server or push service is involved. The code is in `lib/features/reminders/`.

**When a reminder fires**

- Timed follow-ups fire at their due time.
- All-day follow-ups fire at 09:00 local time on the due day
  (`allDayReminderHour`). If that time has already passed (for example, an
  all-day follow-up added for today in the afternoon), no reminder is
  scheduled for it.
- At most 60 reminders are scheduled at once: the soonest ones. iOS keeps only
  64 pending notifications per app, and some Samsung devices cap alarms at
  500. The rest are scheduled as earlier ones fire or are completed. While
  the window is full, a one-shot timer reconciles one second after its
  earliest reminder fires, which lets the next one in. The window moves only
  while the app is running. While it is closed, it moves at the next launch
  or resume, so with more than 60 future reminders, the ones past the cutoff
  may not fire until the app is opened again. Overdue reminders that are
  still pending (see below) count toward iOS's 64, so the future window
  shrinks until they are delivered.

**How reminders stay in step with records.** `ReminderReconciler` compares the
open follow-ups with the platform's pending notifications at startup, after
every change, and when the app resumes. It schedules new reminders,
reschedules changed ones and cancels completed, deleted or rescheduled ones.

- A pending reminder is never cancelled just because its time has passed.
  Android schedules inexactly, so it may not have been delivered yet. It
  stays until the platform delivers it (a delivered one-shot notification
  leaves the pending list), unless its follow-up is completed, deleted or
  moved to another time, or it is more than 24 hours overdue
  (`overdueReminderGrace`). The 24-hour limit stops an entry that will never
  fire from holding a slot for ever.
- While undelivered overdue entries take room, the window can shrink to
  nothing. The reconciler then checks again within 5 minutes
  (`constrainedRetryInterval`) instead of waiting for the next due time, so
  freed slots are reused promptly. A reminder that this run held back for
  lack of room until its time passed was never scheduled, so it cannot have
  been delivered. It fires 5 seconds after the next reconcile that has room
  (`lateReminderDelay`), within the 24 hours. Only held-back reminders are
  tracked, in memory, so nothing fires twice. The trade-off: one held back by
  a run that has since been closed is not fired late.

- Notification ids are a 31-bit FNV-1a hash of the interaction UUID.
- If two UUIDs hash to the same id, the next free id is taken, visiting
  interactions in id order.
- The payload holds the interaction id, the fire time (all-day reminders also
  carry the time-zone name) and a hash of the text, so any change is detected.

**Time zones.** The device zone comes from `flutter_timezone` and is applied
with the `timezone` package. It is re-read on resume. If the zone changed,
all-day reminders are rescheduled to 09:00 in the new zone. Timed reminders
stay at the same instant.

**Opening a record from a reminder.** Tapping a reminder opens the party
history with that interaction highlighted. This works whether the app is
running or was launched by the notification (`getNotificationAppLaunchDetails`).

**Privacy: what shows on the lock screen.** A reminder shows only the party
name (up to 60 characters) and the summary (up to 120). It never shows the
contact name, reference numbers or commitment. Even so, party names and
summaries can be sensitive:

- **Android:** the channel uses `NotificationVisibility.private`, so a secure
  lock screen shows only that a notification exists.
- **iOS and macOS:** what the lock screen shows follows the system's
  "Show Previews" setting, which defaults to *When Unlocked*.

**Settings > Show details in reminders** (in the More options menu; on by
default, #109) turns the details off. Reminders then say only "Follow-up due"
and "Open My Little CRM to see details.". The payload still holds the
interaction id, so a tap still opens the record. Changing the setting
reconciles at once and reschedules every pending reminder with the new text.
Notifications already delivered, and overdue ones still waiting for Android to
deliver them, keep the text they were scheduled with. People who want no
reminders at all can turn them off in the system settings.

**Permissions.** The app never asks at launch. It asks once per session, the
first time a saved follow-up needs a reminder.

- If notifications are not allowed, the Follow-ups screen shows a hint with
  three buttons: **Allow notifications** (asks again), **Settings** (opens the
  app's notification settings) and **Not now** (hides the hint for the
  session).
- Denial never blocks anything. Follow-ups work as before.
- The OS limits repeat prompts: iOS asks only once, and Android stops asking
  after two denials. After that, **Settings** is the way back.

| Platform | Reminders | Setup and limits |
| --- | --- | --- |
| Android | Yes | Android 13+ asks for `POST_NOTIFICATIONS` (declared by the plugin). `RECEIVE_BOOT_COMPLETED` and the plugin's `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` (in `AndroidManifest.xml`) reschedule after a reboot or an app update. Scheduling is **inexact** (`inexactAllowWhileIdle`), so no `SCHEDULE_EXACT_ALARM` permission is needed; a reminder can arrive some minutes late. Some vendors' battery savers (Xiaomi, Huawei and others) can delay or drop reminders while the app is not running. The plugin needs `compileSdk = 37` and core library desugaring (`android/app/build.gradle.kts`). |
| iOS | Yes | `AppDelegate.swift` sets the `UNUserNotificationCenter` delegate, so reminders show in the foreground and taps reach the app. Pending notifications are capped at 64 per app (see above). The simulator has no way to grant notification permission from the command line. |
| macOS | Yes | The plugin sets the notification delegate itself. No entitlement is needed: notifications work in the App Sandbox. |
| Windows | No (does nothing) | The plugin supports Windows toasts, but managing scheduled ones without MSIX package identity needs extra setup (`groupName`, a GUID). It has not been verified here, so reminders are off. The plugin's native code still compiles into the Windows build. |
| Linux | No (does nothing) | The plugin cannot schedule notifications on Linux (there is no scheduler API), and it cannot report a launch from a notification. |
| Web and demo | No (does nothing) | The demo (`DEMO_MODE`, and every web build) uses `NoopReminderScheduler`: it never asks for permission or schedules anything. Browsers cannot schedule notifications anyway. |

`integration_test/reminders_native_test.dart` is a manual smoke test of the
native scheduler. Run it only on a disposable iOS simulator or Android
emulator, never against the macOS app, because that is the real app's
notification identity.

### Schema versions

| Version | Adds |
| --- | --- |
| 1 | Parties, interactions, references and full-text search |
| 2 | Unicode-folded `*_search` columns and their indexes |
| 3 | Fixed-width UTC timestamps |
| 4 | `follow_up_has_time` and the home-list and follow-up indexes |
| 5 | `follow_up_completed_at` and the `interactions_follow_up_completed` index (#101) |
| 6 | `attachments` (name, size, order) and `attachment_chunks` (contents) |
| 7 | `contact_address` and `contact_address_search` |

**Schema 7:** `contact_address` is the phone number or email address an
interaction used, as typed. `contact_address_search` is the same in lower
case, and for a phone number only its digits and `+`, so search finds it
however it is spaced. Older interactions keep NULL in both.

**Schema 6:** attachment contents are stored in 512 KB pieces, because
Android cannot read a row larger than about 2 MB. `attachment_chunks` has no
foreign key on purpose: deleting an interaction keeps its contents so that
Undo works. Contents that nothing uses are removed when the app next starts.

**Schema 5:** `follow_up_completed_at` is the fixed-width UTC time a
follow-up was marked completed.
- Follow-ups already completed when the upgrade runs keep NULL. Their
  completion time was never recorded, so none is invented. They still show
  as completed, but a time-window query such as "Recently completed" leaves
  them out.
- Completing a follow-up records the time from the app's clock.
- Editing a completed follow-up, including its date, keeps the recorded
  time, because it stays completed. The editor keeps the status.
- Reopening a follow-up or removing it clears the time. An open follow-up
  never has one.
- Exports carry the time as an optional `followUp.completedAt`. Older
  exports without it still import. App versions up to 1.1.1 ignore fields
  they don't know, so they import new exports without the time.

`test/data/follow_up_completed_at_test.dart` upgrades schema 1 to 4 fixtures
to 5. It also checks that a failed schema-5 step leaves a usable schema-4
file and the pre-migration copy.

## Tests and CI tied to these settings

| Test | What it depends on | Update when |
| --- | --- | --- |
| `test/platform/platform_identity_test.dart` | every value in this guide | you change an app ID, display name, company or binary name: update the constants at the top |
| `test/platform/storage_location_test.dart` | database file name and resolver, macOS entitlements | you move the database or change entitlements (needs a data migration) |
| `test/app_test.dart` | `'My Little CRM'` app-bar text in `lib/app.dart` | the in-app title changes |
| `macos/RunnerTests` (XCTest) | `TEST_HOST` → `PRODUCT_NAME`; test bundle ID | `PRODUCT_NAME` or the bundle ID changes |
| `ios/RunnerTests` (XCTest) | test bundle ID | the bundle ID changes |
| `integration_test/core_journey_test.dart` (CI: *macOS integration*) | builds and launches the macOS app | the macOS project stops building |
| Every Dart test | `package:my_little_crm/` imports | `pubspec.yaml` `name:` changes |

Run them:

```sh
flutter analyze && flutter test                                    # includes the platform identity checks
flutter test integration_test/core_journey_test.dart -d macos     # what CI runs on macOS
cd macos && xcodebuild test -workspace Runner.xcworkspace \
  -scheme Runner -destination 'platform=macOS' -only-testing:RunnerTests
```

## Rename checklist

1. Change the app ID in macOS `AppInfo.xcconfig`, both `project.pbxproj`
   files (app + `RunnerTests`), Android `build.gradle.kts` (`applicationId` +
   `namespace`, then move `MainActivity.kt`) and Linux `CMakeLists.txt`.
2. Change the display name in macOS `PRODUCT_NAME` (and the macOS `TEST_HOST` ×3),
   iOS `CFBundleDisplayName`, Android `android:label`, Windows `Runner.rc`
   `FileDescription`/`ProductName` + `main.cpp`, Linux `my_application.cc`, and `lib/app.dart`.
3. Change the company / copyright in macOS `PRODUCT_COPYRIGHT` and Windows
   `CompanyName`/`LegalCopyright`.
4. Update the constants in `test/platform/platform_identity_test.dart`.
5. Run the commands above, and plan a data migration if the app is already
   installed anywhere (see the warning at the top).
