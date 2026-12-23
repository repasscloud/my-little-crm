# GitHub Actions: paused

Since 17 December 2026 every job that builds or tests the app is commented out,
to save minutes. Everything is done on the Mac instead. Only two still run:
**Auto Close Milestones**, which builds nothing, and **Windows release build**,
which `scripts/github-release.sh` starts for each release.

- **Pushing to `main` checks nothing**, and **a `release` commit publishes
  nothing**.
- In each paused file the original lines start with `#~ `. A `paused` job that
  never runs takes their place, because GitHub rejects a workflow without jobs.

## Instead, on the Mac

| Instead of | Run |
| --- | --- |
| Flutter validation | the checks below, before every push |
| Release, Android | [ANDROID-RELEASE.md](ANDROID-RELEASE.md), section 4 |
| Release, Mac, iPhone and iPad | [APPLE-RELEASE.md](APPLE-RELEASE.md) |
| Release, publishing on GitHub and Homebrew | `scripts/github-release.sh vX.Y.Z` ([GITHUB-RELEASE.md](GITHUB-RELEASE.md)) |
| Release, web demo | `scripts/web-demo.sh deploy` ([WEB-DEMO.md](WEB-DEMO.md)) |
| Release, Windows | `scripts/github-release.sh vX.Y.Z` starts `windows-release.yml` ([GITHUB-RELEASE.md](GITHUB-RELEASE.md)) |

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
tool/licences/android-libraries.sh build/android-libraries.txt
dart run tool/licences/check.dart --gradle build/android-libraries.txt
```

## Turn it back on

All of it:

```bash
sed -i '' -e '/# paused$/d' -e 's/^#~ //' .github/workflows/*.yml
```

For one workflow, name its file instead of `*.yml`. Check `git diff`, then
commit and push. From then on a `release` commit publishes again.
