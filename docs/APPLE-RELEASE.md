# Apple releases

One-off setup is in [APPLE-SETUP.md](APPLE-SETUP.md); iOS is
[there too](APPLE-SETUP.md#7-ios-and-ipados).

Xcode only ad-hoc signs macOS Release builds, so building needs no certificate.
`scripts/sign-macos.sh` then re-signs that build for a channel. macOS is arm64
only.

## Self-install

1. Publish as usual (see [ANDROID-RELEASE.md](ANDROID-RELEASE.md#4a-automated-release-all-platforms)).
   Android and Windows publish without waiting for macOS.
2. Approve `apple-release` on the Release run. It signs the app, submits it to
   Apple and keeps the exact ZIP, its SHA-256 and the submission ID as the
   `macos-notary` artifact.
3. Staple it and add it to the release. Approve this one too:

   ```bash
   gh run list --workflow release.yml
   gh workflow run macos-finish.yml -f run_id=<run id>
   ```

   If Apple is still processing it fails with a message; run it again later.
   Never rebuild while waiting: the ticket only fits the submitted app.

Artifacts expire (90 days by default). If the signing job fails, use **Re-run
failed jobs**; re-running everything stops because the release exists.

## macOS App Store

Uses the same build, from the same run:

```bash
gh workflow run macos-app-store.yml -f run_id=<run id>                 # sign and validate
gh workflow run macos-app-store.yml -f run_id=<run id> -f upload=true  # also upload
```

Test it in TestFlight, then press **Submit for Review** in App Store Connect.
Every upload needs a higher build number (`+N` in `pubspec.yaml`).

Because both channels share one bundle ID, they share sandbox data. Before the
first store launch, test replacing each version with the other, using a copy of
your data.

Keep update checks (#26) out of the store build, and follow Apple's in-app
purchase rules for paid features (#49). Since both channels currently use one
binary, adding either will need a separate build per channel.

## Local build

```bash
scripts/build-macos.sh           # build, sign, submit, wait up to 10 minutes
scripts/macos-notary-finish.sh   # carry on later if Apple was slow
```

Uses the `repasscloud-notary` keychain profile and leaves the result in `dist/macos`.
