# GitHub release and Homebrew

Made on the Mac with `scripts/github-release.sh`. Only the Windows build runs on
GitHub Actions.

## Each release

1. Build Android and make the tag ([ANDROID-RELEASE.md](ANDROID-RELEASE.md),
   section 4), then push both:

   ```bash
   frk release v1.2.0 android --no-bump
   git push origin main v1.2.0
   ```

2. Publish everything:

   ```bash
   scripts/github-release.sh v1.2.0
   ```

It builds, signs and notarizes the macOS app and the branded DMG, unless
`dist/macos` already has them for this version and build. Then it uploads the
files to a draft release, publishes it, downloads every public file to check it,
and last pushes the cask to the `dev` branch of
[homebrew-tap](https://github.com/repasscloud/homebrew-tap). The tap's CI checks
the cask and promotes it to `main`.

To take it in steps:

| Command | What it does |
| --- | --- |
| `scripts/github-release.sh v1.2.0 --local` | Rehearse: collect and check the files, send nothing |
| `scripts/github-release.sh v1.2.0 --draft` | Do everything up to publishing, so you can check the draft |
| `scripts/github-release.sh v1.2.0 --publish` | Publish that draft unchanged, then update Homebrew |

If a run fails before publishing, fix the problem and run it again: the draft is
reused. If it fails after publishing, run it with `--publish` to finish.

## What is published

| File | For |
| --- | --- |
| `my-little-crm-X.Y.Z-macos.dmg` | People downloading the Mac app. Apple silicon only |
| `my-little-crm-X.Y.Z-macos.zip` | Homebrew: the same app |
| `my-little-crm-X.Y.Z-android.apk` | Installing on Android without Google Play |
| `my-little-crm-X.Y.Z-windows-x64-setup.exe` | Installing on Windows |
| `my-little-crm-X.Y.Z-windows-x64.zip` | Windows without installing: unzip and run |

Each has a `.sha256`. The Google Play bundle (`.aab`) is not published. The notes
are the version's `CHANGELOG.md` section and a table of downloads.

**Windows** can't be built on a Mac, so the script starts
[`windows-release.yml`](../.github/workflows/windows-release.yml) on GitHub, which
builds from the tag, checks that the app installs, opens and uninstalls, and runs
the integration journey. The script then downloads the files to
`dist/vX.Y.Z/windows`; delete that folder to build them again.

The installer is made by Inno Setup from `scripts/windows/installer.iss`. It
installs for the current user, so it needs no administrator, and uninstalling
keeps the records. **It is not code signed yet**: until it is, SmartScreen may warn
people, and the release notes say so.

## The cask

It comes from `scripts/cask.sh`, so change it there and not in `homebrew-tap`.

```bash
brew install --cask repasscloud/tap/my-little-crm
```

Uninstalling keeps the records. `brew uninstall --zap` moves them to the Trash
too, including those of the App Store version, which shares them.
