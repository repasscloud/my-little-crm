# Languages

The app is translated into English (`en`, the source), German (`de`), Spanish
(`es`), French (`fr`), Italian (`it`) and Portuguese (`pt`). It follows the
device's language, or the one chosen under **More options > Settings >
Language**. Any other device language gets English.

The translations were written by machine and have **not been reviewed by
native speakers**.

## Where things are

| What | Where |
| --- | --- |
| Texts | `lib/l10n/app_<code>.arb` |
| Generated code (do not edit) | `lib/l10n/app_localizations*.dart` |
| `context.l10n`, language names, domain messages | `lib/core/l10n.dart` |
| Generator settings | `l10n.yaml` |

After editing an `.arb` file, run `flutter gen-l10n` and commit the result.

## Adding a language

1. Copy `app_en.arb` to `app_<code>.arb`, set `@@locale` and translate.
2. Add the code and the language's own name to `appLanguages`.
3. Add the code to `CFBundleLocalizations` in `ios/Runner/Info.plist` and
   `macos/Runner/Info.plist`, and to
   `android/app/src/main/res/xml/locales_config.xml`.
4. Run `flutter gen-l10n` and `flutter test test/l10n_test.dart`. The test
   checks that no text or placeholder is missing, opens the main screens at
   three sizes and makes a PDF. The PDF fonts cover Latin, Greek and Cyrillic
   letters only.

## Still in English

- Messages naming the exact fault in a damaged import or backup file.
- File names of exports, and the keys in JSON files.
- The demo's sample records.
