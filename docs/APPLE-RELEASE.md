# Apple releases

Every step runs on the Mac, in this order. Nothing is public until the last
step of each part. Certificates, keys and passwords: [APPLE-SETUP.md](APPLE-SETUP.md).

Run everything from the project folder:

```bash
cd ~/Developer/my-little-crm
```

Before starting:

- Everything is committed, and `flutter analyze` and `flutter test` pass.
- Every upload to App Store Connect needs a higher build number: `+N` in
  `pubspec.yaml`. Mac and iPhone can share one.

## 1. iPhone and iPad

1. Build and sign. Xcode makes the profile:

   ```bash
   PATH="/usr/bin:$PATH" flutter build ipa --release
   ```

   The `PATH` part makes Xcode use Apple's `rsync`. With Homebrew's, the export
   fails with `exportArchive Copy failed`.

2. Ask Apple to check it. This publishes nothing:

   ```bash
   xcrun altool --validate-app build/ios/ipa/*.ipa --platform ios --api-key "$APP_STORE_CONNECT_KEY_ID" --api-issuer "$APP_STORE_CONNECT_ISSUER_ID"
   ```

3. Upload it:

   ```bash
   xcrun altool --upload-app -f build/ios/ipa/*.ipa --platform ios --api-key "$APP_STORE_CONNECT_KEY_ID" --api-issuer "$APP_STORE_CONNECT_ISSUER_ID"
   ```

4. Wait for Apple's email, then test it in **TestFlight**.
5. In App Store Connect, attach the build to the version and press **Submit for
   Review**.

## 2. Mac app and DMG (RePass Cloud website)

1. Build, sign with Developer ID and have Apple notarize the app. macOS is
   arm64 only:

   ```bash
   scripts/build-macos.sh
   ```

   If Apple is slow, finish later with `scripts/macos-notary-finish.sh`. The
   result is `dist/macos/My Little CRM.app`.

2. Put the app and an Applications shortcut in a DMG:

   ```bash
   VERSION=$(sed -nE 's/^version: *([0-9.]+).*/\1/p' pubspec.yaml)
   DMG="dist/macos/my-little-crm-$VERSION-macos.dmg"
   rm -rf dist/macos/dmg && mkdir dist/macos/dmg
   ditto "dist/macos/My Little CRM.app" "dist/macos/dmg/My Little CRM.app"
   ln -s /Applications dist/macos/dmg/Applications
   hdiutil create -volname "My Little CRM" -srcfolder dist/macos/dmg -ov -format UDZO "$DMG"
   rm -rf dist/macos/dmg
   ```

3. Sign the DMG, then have Apple notarize it too (same terminal window, as it
   uses `$DMG`):

   ```bash
   codesign --timestamp --sign "Developer ID Application" "$DMG"
   xcrun notarytool submit "$DMG" --keychain-profile repasscloud-notary --wait
   xcrun stapler staple "$DMG"
   ```

4. Check it. It must say `accepted` and `Notarized Developer ID`:

   ```bash
   spctl --assess --type open --context context:primary-signature --verbose=4 "$DMG"
   (cd dist/macos && shasum -a 256 "$(basename "$DMG")" > "$(basename "$DMG").sha256")
   ```

5. Open the DMG, install from it and try the app. Then upload the DMG and its
   `.sha256` to the website or the GitHub release.

## 3. Mac App Store

Uses the build from part 2, so do that first. `scripts/build-macos.sh` leaves
the unsigned app in `build/macos`.

1. Sign a copy for the store and make the package:

   ```bash
   rm -rf dist/app-store && mkdir -p dist/app-store
   ditto "build/macos/Build/Products/Release/My Little CRM.app" "dist/app-store/My Little CRM.app"
   scripts/sign-macos.sh "dist/app-store/My Little CRM.app" app-store ~/.apple-keys/My_Little_CRM_Mac_App_Store.provisionprofile
   productbuild --component "dist/app-store/My Little CRM.app" /Applications --sign "3rd Party Mac Developer Installer" dist/app-store/my-little-crm.pkg
   pkgutil --check-signature dist/app-store/my-little-crm.pkg
   ```

2. Ask Apple to check it. This publishes nothing:

   ```bash
   xcrun altool --validate-app dist/app-store/my-little-crm.pkg --platform macos --api-key "$APP_STORE_CONNECT_KEY_ID" --api-issuer "$APP_STORE_CONNECT_ISSUER_ID"
   ```

3. Upload it:

   ```bash
   xcrun altool --upload-app -f dist/app-store/my-little-crm.pkg --platform macos --api-key "$APP_STORE_CONNECT_KEY_ID" --api-issuer "$APP_STORE_CONNECT_ISSUER_ID"
   ```

4. Test it in TestFlight, then **Submit for Review** in App Store Connect.

The store and DMG versions share one bundle ID, so they share records. Before
the first store launch, test replacing each with the other, using a copy of your
data. Keep update checks (#26) out of the store build, and follow Apple's
in-app purchase rules for paid features (#49).

## 4. Tidy up

Extra copies make the Mac list several My Little CRM apps. Once everything is
uploaded, keep the `.dmg` and remove the rest:

```bash
rm -rf build/macos build/ios dist/app-store "dist/macos/My Little CRM.app"
```

## What has been tried

On 17 December 2026 both kinds of signing, the store package and the signed DMG
were made on this Mac. The `.ipa` was built and
its signature checked. Notarizing the DMG and anything sent to App Store Connect
have not been run yet. The ZIP was notarized in November
2026.
