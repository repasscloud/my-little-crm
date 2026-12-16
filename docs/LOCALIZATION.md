# Languages

The app is translated into English (`en`, the source), German (`de`), Spanish
(`es`), French (`fr`), Italian (`it`), Korean (`ko`) and Portuguese (`pt`). It follows the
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

You only create the `.arb` file. `flutter gen-l10n` generates the `.dart` one,
so don't write that by hand. A few other places need the new code too. Using
Dutch (`nl`) as the example:

1. **Create `lib/l10n/app_nl.arb`.** Copy `app_en.arb`, change `"@@locale"` to
   `"nl"`, and translate the text on the right. Leave the names and anything in
   `{curly braces}` alone.
2. **Add it to `appLanguages`** in `lib/core/l10n.dart`. This puts it in the
   Settings menu:

   ```dart
   'nl': 'Nederlands',
   ```

3. **Tell each platform about it.** The tests don't check this step.
   - iPhone and Mac: under `CFBundleLocalizations` in both
     `ios/Runner/Info.plist` and `macos/Runner/Info.plist`, add

     ```xml
     <string>nl</string>
     ```

   - Android: in `android/app/src/main/res/xml/locales_config.xml`, add

     ```xml
     <locale android:name="nl"/>
     ```

4. **Generate and test:**

   ```sh
   flutter gen-l10n
   flutter test test/l10n_test.dart
   ```

   The test catches missing texts and placeholders, a forgotten step 2, and
   text that doesn't fit on the main screens.

Commit the `.arb` file and the generated `.dart` files together.

### Languages that need more

- **Other alphabets:** the PDF fonts cover Latin, Greek, Cyrillic and Korean
  letters (not Hanja). Chinese, Japanese, Arabic, Hebrew, Hindi or Thai would
  need another font for PDF export to work.
- **Right-to-left languages** (Arabic, Hebrew): the layout has not been tested
  that way.
- **Regional versions** (Brazilian and European Portuguese): the app supports
  one version per language, so having both needs a code change.

## The Korean PDF fonts

`assets/fonts/NotoSansKR-*.ttf` are used only for PDFs that contain Korean.
Screens use the device's own fonts. They are made from Google Fonts'
`ofl/notosanskr/NotoSansKR[wght].ttf` (version 2.004, SIL Open Font License in
`assets/fonts/OFL-NotoSansKR.txt`) with fonttools, for `wght` 400 and 700:

```
fonttools varLib.instancer NotoSansKR.ttf wght=400 --update-name-table -o full.ttf
pyftsubset full.ttf --layout-features='' --no-hinting --name-IDs='*' \
  --unicodes=U+0020-007E,U+00A0-00FF,U+2010-2027,U+2030-205E,U+20A9,U+3000-303F,U+3131-318E,U+AC00-D7A3,U+FF01-FF5E,U+FFE6 \
  --output-file=NotoSansKR-Regular.ttf
```

They hold all 11,172 modern syllables and add about 5 MB to the app. Keep
`_koreanCodePointRanges` in `history_export_service.dart` in step with them.

## Still in English

- Messages naming the exact fault in a damaged import or backup file.
- File names of exports, and the keys in JSON files.
- The demo's sample records.
