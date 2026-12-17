# Open source licences

**More options > Settings > Legal > Open Source Licences** lists what the
installed version is built with, with the full licence texts (#127). It reads
files inside the app and never uses the network.

## Where the notices come from

| Source | Covers |
| --- | --- |
| Flutter's own `NOTICES` file, made by every build | Every Dart and Flutter package in `pubspec.lock`, and the Flutter engine (Skia, ICU and so on) |
| `assets/licences/notices.json` | What Flutter leaves out: the Noto fonts, the Material icons, the extra notices in `archive` and `image`, and the Android libraries (shown on Android only) |

Flutter doesn't separate development packages, so a few that aren't in the app
(such as `msix`) are listed too.

## The check

> The GitHub job is paused ([GITHUB-ACTIONS.md](GITHUB-ACTIONS.md)). Run the check
> yourself before pushing.

The **Licences and notices** job in `flutter-validation.yml` compares the app
with `tool/licences/baseline.json`. It fails on a new package, Android library
or bundled asset, a changed licence text, a licence it can't name, and an
Android library or asset without a notice.

Run it yourself:

```sh
tool/licences/android-libraries.sh build/android-libraries.txt
dart run tool/licences/check.dart --gradle build/android-libraries.txt
```

It doesn't see native code that isn't a package, an Android library or a file
in `assets/`. Check by hand when adding a Swift package, a Windows or Linux
library, or a file in `web/`.

## When it fails

1. Read the licence of each item it names. Ask before shipping GPL, LGPL, AGPL
   or anything unusual.
2. If Flutter doesn't include the notice, put the original text in
   `assets/licences/` and add it to `notices.json`:
   - `packages`: the names shown in the list
   - `file`: the licence text
   - `attribution` (optional): shown above the text
   - `platforms` (optional): such as `["android"]`; otherwise everywhere
   - `covers` (optional): the start of the Android library names it is for
3. Accept the rest, then run the check again:

   ```sh
   dart run tool/licences/check.dart --gradle build/android-libraries.txt --update
   ```

4. Replace every `REVIEW` in `baseline.json`: with the licence's name, or for
   an asset with the notice's name (`own` for RePass Cloud's own files).
5. Read the `baseline.json` diff before committing it.

After updating `archive`, `image` or Flutter, also copy these again:

| File in `assets/licences/` | From |
| --- | --- |
| `archive-other.txt`, `image-other.txt` | `LICENSE-other.md` in the package |
| `material-icons.txt` | `bin/cache/artifacts/material_fonts/MaterialIcons_LICENSE.txt` in the Flutter SDK |
| `r8.txt` | `LICENSE` in `desugar_jdk_libs_configuration`'s `.jar` |

## To review before a release

Reviewed on 17 December 2026. This is an engineering review, not legal advice.

| What | Where it ships | Licence | To decide |
| --- | --- | --- | --- |
| `desugar_jdk_libs` 2.1.4 | Android | GPL 2.0 with the Classpath Exception | The exception lets the app keep its own licence. The library's source must still be available: the notice links to Google's repository. Confirm that is enough, or keep a copy of the 2.1.4 source to offer |
| `dbus` | Linux (compiled into other builds only if used) | MPL 2.0 | Used unmodified; its source is on pub.dev. Say where to get it if asked |
| `sqlite3.wasm` | Web demo only | SQLite is public domain | It is a prebuilt file. Confirm whether its C runtime needs a notice of its own |

Everything else is MIT, BSD, Apache 2.0, the SIL Open Font License or Creative
Commons Attribution 4.0: these ask for the notice, which the app shows.

## Platform coverage

| Platform | Notices reviewed from |
| --- | --- |
| Android | Gradle's resolved release libraries, and the built APK |
| iOS, macOS | The packages' Swift manifests (no third-party Swift packages), and the built macOS app |
| Windows, Linux | The packages and build files only. No release build was inspected |
| Web demo | The packages and `web/` only |
