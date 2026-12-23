# Android release guide

How to sign, build and publish the My Little CRM Android APK so users can
download and install it directly (sideloading).

**Quick version (local):** add a `CHANGELOG.md` section, commit, then run
`frk release vX.Y.Z android --no-bump` (section 4) and
`git push origin main vX.Y.Z`.

**Quick version (CI):** bump `pubspec.yaml`, add a `CHANGELOG.md` section, commit and
push, then push a commit whose whole message is `release` to `main`. GitHub
Actions builds Android, macOS and Windows and publishes the release (see
[Automated release](#4a-automated-release-all-platforms)). Everything else here
explains the setup behind that.

## 1. Release keystore (one-off; already done)

The release key lives outside the repo at
`~/.android-keys/mylittlecrm-release.jks` (alias `mylittlecrm`). It was created
with:

```bash
mkdir -p ~/.android-keys && chmod 700 ~/.android-keys

read -s "KS_PASS?Keystore password: "; echo
export KS_PASS

keytool -genkeypair -v \
  -keystore ~/.android-keys/mylittlecrm-release.jks \
  -storetype PKCS12 \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -alias mylittlecrm \
  -dname "CN=RePass Cloud Pty Ltd, OU=Android OS, O=mylittlecrm, L=Sydney, ST=NSW, C=AU" \
  -storepass:env KS_PASS \
  -keypass:env KS_PASS

unset KS_PASS
```

> **Back up the `.jks` file and its password in a password manager.** If you
> lose either one, you can't ship updates to existing installs: Android only
> installs an update over an existing app if both are signed with the same key.
> Users would have to uninstall, and an uninstall deletes their local data.

`.gitignore` (`android/.gitignore`) excludes `*.jks`, `*.keystore` and
`key.properties`. The keystore lives outside the repo anyway, and the
passwords now live in `~/.config/flutter-release/my-little-crm/` (section 2).

To check the key:

```bash
keytool -list -v -keystore ~/.android-keys/mylittlecrm-release.jks
```

## 2. Signing settings (outside the repo)

Local releases use `frk` from
[flutter-release-kit](https://github.com/repasscloud/flutter-release-kit),
the same tool and layout as every other app. The full step-by-step guide is
its [RELEASING.md](https://github.com/repasscloud/flutter-release-kit/blob/main/doc/RELEASING.md). Settings are in [`release.yaml`](../release.yaml).

Who does what:

- **frk (on your Mac):** runs `flutter analyze` and `flutter test` (the
  `checks` in `release.yaml`), builds the signed APK and AAB with the key from
  this folder, checks the signer against the pinned certificate, writes
  `dist/vX.Y.Z/`, and makes the release tag. It never pushes or
  uploads anything.
- **GitHub Actions:** `Flutter validation` checks formatting, analysis, unit
  tests and the macOS, Linux and web builds on every pull request and push to
  `main`. `release.yml` (section 4a) builds the signed APK, the macOS app and
  the Windows app from repository secrets and publishes the GitHub release.
  `Platform matrix` is a manual, unsigned build and test on every platform. CI
  never builds the Play bundle.

The signing values live in
`~/.config/flutter-release/my-little-crm/android-signing.env`:
- the file is mode 600 and its folder is 700;
- it is never inside the repository;
- it replaces the old `android/key.properties`.

```properties
ANDROID_KEYSTORE=/Users/danijeljw/.android-keys/mylittlecrm-release.jks
ANDROID_STORE_PASSWORD=<keystore password>
ANDROID_KEY_ALIAS=mylittlecrm
ANDROID_KEY_PASSWORD=<same keystore password>
```

- A PKCS12 keystore has a single password, so the store password and the key
  password are the same value.
- Run `frk doctor --fix` to check that the key opens, that it matches the
  certificate pinned in `release.yaml` (`upload_cert_sha256`), and that both
  files are private.

## 3. Debug vs release signing

Release signing is **opt-in**. `android/app/build.gradle.kts` uses the release
key only when the build runs with `FRK_RELEASE_SIGNING=1` and the
`FRK_ANDROID_*` values. `frk release` sets them locally; the CI workflows set
them from repository secrets. Every other build uses the debug key:

| How you build | Signed with |
| --- | --- |
| `frk run <device>` / `scripts/run.sh <device>` | debug key |
| `frk build android` / `frk build --deploy <device>` | debug key |
| `flutter run --release`, `flutter build apk` | debug key |
| **`frk release vX.Y.Z android`** | **release key** (verified) |
| CI `release.yml` / `android-apk.yml` | release key (from secrets) |

If `FRK_RELEASE_SIGNING=1` is set but a value is missing, the build fails
instead of silently using the debug key.

> **Debug and release builds can't replace each other on one device.** They're
> signed with different keys, so Android won't install one over the other. If
> you install a published release on your phone, a later `frk run` on that
> phone makes Flutter uninstall it first, **which deletes the app's data**.
> Use an emulator or a separate device for development, or uninstall
> deliberately.

## 4. Build a local release with `frk release`

Before each release:

1. Add a `## [x.y.z] - YYYY-MM-DD` section to [`CHANGELOG.md`](../CHANGELOG.md).
   It's required for this app.
2. Set the version and build number, the same in `pubspec.yaml` and
   `lib/core/app_version.dart` (a test compares them).
3. Commit and push.

Then:

```bash
frk release v1.2.0 android --no-bump --dry-run   # rehearse: every check, nothing changed
frk release v1.2.0 android --no-bump             # signed APK + AAB into dist/v1.2.0/
git push origin main v1.2.0                      # frk never pushes
```

> **Always use `--no-bump` in this app** (needs flutter-release-kit 0.4.0, or its
> `dev` branch). It keeps the build number, so Android and the App Store share
> one. Without it, `frk` raises the number in `pubspec.yaml` only: the app would
> then show the old number in Settings and record it in backups.

`frk release`:

1. Requires a clean `main`.
2. Fetches tags and refuses a version that isn't higher than the last `vX.Y.Z`.
3. Requires the CHANGELOG section.
4. Opens the release key before the slow build.
5. Runs `flutter analyze` and `flutter test`.
6. With `--no-bump`, makes no commit when `pubspec.yaml` already has this
   version, and tags the current commit.
7. Builds the AAB and the APK.
8. Rejects either if it's debug-signed, if its signer isn't the pinned release
   key, or if it isn't `com.repasscloud.mylittlecrm`.
9. Writes `dist/vX.Y.Z/my-little-crm-X.Y.Z+N.aab` and `.apk`, plus
   `SHA256SUMS` and `release-record.txt`.
10. Tags `vX.Y.Z`. On any failure it creates no tag.

To publish the APK on GitHub from your Mac:

```bash
gh release create v1.2.0 dist/v1.2.0/my-little-crm-1.2.0+*.apk dist/v1.2.0/SHA256SUMS \
  --title "My Little CRM 1.2.0" \
  --notes-file <(awk '/^## \[1.2.0\]/{f=1;next} /^## \[/{f=0} f' CHANGELOG.md)
```

The release certificate is
`CN=RePass Cloud Pty Ltd, OU=Android OS, O=mylittlecrm, L=Sydney, ST=NSW, C=AU`.
Its SHA-256 fingerprint is
`E1:C8:1A:B9:B5:60:BF:9B:50:7B:B1:1A:AC:44:BB:27:E5:C0:FD:24:76:B3:8A:B6:1E:2F:C3:69:D4:E4:43:5A`.

## 4a. Automated release (all platforms)

> **Paused since 17 December 2026.** GitHub Actions builds and publishes nothing
> for now: see [GITHUB-ACTIONS.md](GITHUB-ACTIONS.md).

`.github/workflows/release.yml` runs on every push to `main` but only does
anything when the pushed head commit's message is exactly `release` (any
case). You can also start it by hand from the **Actions** tab on `main`.

Once the version bump and the `CHANGELOG.md` section are merged to `main`,
run:

```bash
scripts/release.sh --trigger         # asks before pushing
scripts/release.sh --trigger --yes   # no prompt
```

That is the same as
`git checkout main && git pull && git commit --allow-empty -m release && git push origin main`.
It doesn't build anything locally. Before pushing, it stops if any of these
is true:

- the working tree has uncommitted changes;
- `main` can't fast-forward;
- the version has no build number;
- `CHANGELOG.md` has no section for the version;
- tag or release `v<version>` already exists;
- `main` is already on a `release` commit.

If the push fails, it removes the local `release` commit. Don't combine it
with `--publish`: that creates the same `v<version>` release locally, with the
APK only, and the CI run would then refuse to run.

If you merge through a PR, the head commit is the merge commit, so use
**Squash and merge** with the title `release`, or push the `release` commit to
`main` after merging.

It:

1. Reads the version from `pubspec.yaml`, fails if release `v<version>` already
   exists, and takes the `## [<version>]` section of `CHANGELOG.md` as release
   notes (fails if there isn't one).
2. Builds in parallel, from that commit:
   - **Android**: release-signed universal APK, checked with `apksigner`
     (fails if signed with the debug key)
   - **macOS**: Apple silicon (arm64) `.app`, signed and sent to Apple for notarization
     after you approve it. It doesn't hold up the release.
   - **Windows**: x64 release folder, zipped. It's unsigned, so SmartScreen may warn.
3. Creates release `v<version>` on that commit with
   `my-little-crm-<version>-android.apk`, `-windows-x64.zip`,
   a `.sha256` for each, and the notes plus install steps. You add `-macos.zip`
   afterwards: see [APPLE-RELEASE.md](APPLE-RELEASE.md).

### One-off: add the signing key as repository secrets

The Android job needs the release keystore. Add these under **Settings →
Secrets and variables → Actions** (or with `gh`):

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the `.jks` file, base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password |
| `ANDROID_KEY_ALIAS` | `mylittlecrm` (optional; this is the default) |

```bash
base64 -i ~/.android-keys/mylittlecrm-release.jks | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_KEYSTORE_PASSWORD   # prompts for the value
gh secret set ANDROID_KEY_ALIAS --body mylittlecrm
```

The workflow writes the keystore to the runner, builds with
`FRK_RELEASE_SIGNING=1` and the `FRK_ANDROID_*` values from these secrets, then
deletes the keystore.

## 5. Google Play (app bundle)

Google Play only accepts an Android App Bundle (`.aab`), not an APK.
`frk release vX.Y.Z android` always builds both, signed with the same key. It
refuses either if the signer differs from the pinned release key. Upload
`dist/vX.Y.Z/my-little-crm-X.Y.Z+N.aab` in Play Console by hand; the
click-by-click steps are in part 6 of flutter-release-kit's
[RELEASING.md](https://github.com/repasscloud/flutter-release-kit/blob/main/doc/RELEASING.md). The automated `release`
workflow (section 4a) doesn't build the bundle.

- **Version code:** Play rejects a bundle whose build number (after `+` in
  `pubspec.yaml`) it has already received. Bump it for every upload, including
  test tracks.
- **Play App Signing (first upload only, can't be changed later):** choose
  **"Use a different key"** and upload the existing release key (Play Console
  shows the PEPK export steps). Builds from Play are then signed with the same
  certificate as the GitHub APKs. Users can move between the two and keep their
  data. With a Google-generated key, anyone who installed from GitHub has to
  uninstall first, which deletes their data.
- **Release name:** Play only shows it inside Play Console and suggests
  `<build> (<version>)`, e.g. `15 (1.0.0)`. Keep that suggestion.
- **Release notes:** at most 500 characters per language, in
  `<en-US>…</en-US>` tags. Write a short, user-facing summary of the
  `CHANGELOG.md` section. The text for this version is in
  [play-store/README.md](play-store/README.md#release-notes-500-characters-at-most).

## 6. Host it

| Option | Effort | Notes |
| --- | --- | --- |
| **GitHub Releases** (recommended) | Lowest | `gh release create` after `frk release` (section 4), or the CI release. Free, gives a permanent download link, and works with **Obtainium**, an app that auto-updates sideloaded APKs from GitHub Releases. The repo must be public, or the release assets need to be hosted somewhere public. |
| Cloudflare R2 or Pages | Low–medium | Upload the files from `dist/`. Gives you a custom domain such as `download.example.com/mylittlecrm.apk` and a landing page. Serve the file with `Content-Type: application/vnd.android.package-archive`. |
| Google Play | Highest | Needs a US$25 one-off developer account and an **AAB** (`frk release vX.Y.Z android`, see section 5) instead of an APK. New personal accounts must run a closed test with 12+ testers for 14 days. Updates and trust are handled for you. |
| F-Droid | Medium | Fits an offline, privacy-focused app, but F-Droid builds from your source under its own rules. |

## What users do to install

1. Open the download link on their phone and download the APK.
2. Allow "Install unknown apps" for their browser or file manager when Android
   asks.
3. Tap the file and choose **Install**. Play Protect may warn that the developer
   is unknown. That's normal for sideloaded apps and they can install anyway.

Without Google Play there are no automatic updates. Users re-download each
release, or use Obtainium to track the GitHub Releases page.

## Release checklist

- [ ] `CHANGELOG.md` has a section for the new version, committed on `main`
- [ ] `pubspec.yaml` and `lib/core/app_version.dart` have the right build number
- [ ] `frk release vX.Y.Z android --no-bump --dry-run` passes
- [ ] `frk release vX.Y.Z android --no-bump` succeeded (signer is the release certificate)
- [ ] `git push origin main vX.Y.Z`
- [ ] For GitHub: `gh release create` with the APK and `SHA256SUMS`
- [ ] For Google Play: `dist/vX.Y.Z/*.aab` uploaded in Play Console
- [ ] Installed over the previous release on a real device (data preserved)
