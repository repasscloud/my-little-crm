# Apple setup (one-off)

What to create at Apple and store in GitHub so My Little CRM can ship as:

- **macOS self-install**: notarized ZIP on GitHub Releases (arm64 only)
- **macOS App Store**
- **iOS / iPadOS App Store** (one app for both; see [section 7](#7-ios-and-ipados))

For day-to-day releases see [APPLE-RELEASE.md](APPLE-RELEASE.md).

| | Value |
| --- | --- |
| Team ID | `S4B6L5VAFG` |
| Bundle ID (all Apple platforms) | `com.repasscloud.mylittlecrm` |
| GitHub environment | `apple-release` |

> The repository is **public**. Never commit a `.p12`, `.p8`, profile or
> password. Keep them in `~/.apple-keys` and back them up in a password manager.
> Menu names on Apple's sites change; look for the closest match.

```bash
mkdir -p ~/.apple-keys && chmod 700 ~/.apple-keys
```

## 1. Protect the GitHub environment

Do this **first**. If a workflow runs before the environment exists, GitHub
creates it with no protection. Run in the repository folder:

```bash
gh api --method PUT 'repos/{owner}/{repo}/environments/apple-release' --input - <<JSON
{
  "reviewers": [{"type": "User", "id": $(gh api user -q .id)}],
  "prevent_self_review": false,
  "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}
}
JSON

gh api --method POST 'repos/{owner}/{repo}/environments/apple-release/deployment-branch-policies' -f name=main
```

Jobs that use Apple secrets now run only from `main`, after you approve them.
Check with `gh api 'repos/{owner}/{repo}/environments/apple-release'`.

## 2. Register the bundle ID

1. Open [Identifiers](https://developer.apple.com/account/resources/identifiers/list)
   and pick the RePass Cloud team.
2. If `com.repasscloud.mylittlecrm` is listed, use it (Xcode may have registered it).
3. Otherwise **+** → **App IDs** → **App**, description `My Little CRM`,
   **Explicit** bundle ID `com.repasscloud.mylittlecrm`. No extra capabilities
   are needed: App Sandbox is an entitlement, not a capability here.

One App ID covers macOS, iOS and iPadOS.

## 3. Certificates

Developer ID certificates may need the team's Account Holder.

| Certificate | For | Status on 2026-11-25 |
| --- | --- | --- |
| Developer ID Application | macOS self-install | in your keychain |
| Apple Distribution | macOS and iOS App Store apps | **create** |
| Mac Installer Distribution | macOS App Store `.pkg` | **create** |

The Developer ID *Installer* certificate you have isn't used.

1. **Keychain Access → Certificate Assistant → Request a Certificate From a
   Certificate Authority**. Enter your email, choose **Saved to disk**.
2. In [Certificates](https://developer.apple.com/account/resources/certificates/list),
   **+** → **Apple Distribution** → upload the request → download → double-click
   to install in the **login** keychain.
3. Repeat for **Mac Installer Distribution** (shows as
   `3rd Party Mac Developer Installer`).
4. Check that all three are listed:

   ```bash
   security find-identity -v | grep -E 'Developer ID Application|Apple Distribution|3rd Party Mac Developer Installer'
   ```

If Apple Distribution already exists and its private key is on another Mac,
export it there. Don't revoke a certificate until you know what uses it.

### Export each as a `.p12`

In **Keychain Access → login → My Certificates**, for each certificate:
right-click → **Export** → `.p12`, with a strong password. Each must have a
private key under it (expand the arrow). Save as:

- `~/.apple-keys/developer-id.p12`
- `~/.apple-keys/apple-distribution.p12`
- `~/.apple-keys/mac-installer.p12`

## 4. macOS App Store profile

In [Profiles](https://developer.apple.com/account/resources/profiles/list):
**+** → **Mac App Store Connect** (Distribution) → App ID
`com.repasscloud.mylittlecrm` → profile type **Mac** → the Apple Distribution
certificate → name `My Little CRM Mac App Store` → download to
`~/.apple-keys/mac-store.provisionprofile`.

It must be regenerated when the certificate is renewed. The self-install build
needs no profile.

## 5. App Store Connect

### API key

[Users and Access → Integrations → App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api)
→ **Team Keys** → **+**, name `github-actions`, role **App Manager**. Download
the `.p8` (**only possible once**) into `~/.apple-keys`, keeping its name
`AuthKey_<KEY_ID>.p8`. Note the **Key ID** and **Issuer ID**. This key does both
notarization and uploads, so CI needs no app-specific password.

### App record

1. [Apps](https://appstoreconnect.apple.com/apps) → **+** → **New App**.
2. Tick **macOS** and **iOS**. Name `My Little CRM` (must be unique in the
   store), your language, the bundle ID above, SKU `mylittlecrm`.
3. One record with both platforms and the same bundle ID makes a **universal
   purchase**. Each platform still has its own builds, screenshots and review.

### Listing (before the first review)

- **App Privacy**: answer from what the app really does. The app collects no
  data.
- **Privacy policy URL**: `https://repasscloud.com/legal/my-little-crm-privacy/`
- **Support URL**: `https://repasscloud.com/contact/`
- **Marketing URL** (optional): `https://repasscloud.com/products/my-little-crm/`
- Description, keywords, category (the Mac build declares Productivity), age
  rating, price and availability, copyright.
- **Screenshots**: ready in [`docs/app-store/screenshots`](app-store/screenshots),
  with fictional data only. Remake them with `tool/store_listing/app_store.sh`.

  | Folder | Upload as | Pixels |
  | --- | --- | --- |
  | `iphone-large` | iPhone, Dynamic Island (large) | 1320 × 2868 |
  | `iphone-medium` | iPhone, Dynamic Island (medium) | 1206 × 2622 |
  | `ipad-13` | iPad 13-inch | 2064 × 2752 |
  | `mac` | Mac | 2880 × 1800 |

  Apple will also require iPhone Duo screenshots from April 2027.
- **Export compliance**: answer when a build is processed. To skip the question
  later, add `ITSAppUsesNonExemptEncryption` to the Info.plist once you have
  confirmed the answer.
- **App Review notes**: offline app, no account needed.
- **Business → Agreements**: accept any pending agreement.

## 6. Add the GitHub secrets

```bash
E=apple-release; K=~/.apple-keys
KEY_ID=ABC123DEFG     # your Key ID

base64 -i $K/developer-id.p12          | gh secret set APPLE_DEVELOPER_ID_P12_BASE64 --env $E
base64 -i $K/apple-distribution.p12    | gh secret set APPLE_DISTRIBUTION_P12_BASE64 --env $E
base64 -i $K/mac-installer.p12         | gh secret set APPLE_INSTALLER_P12_BASE64 --env $E
base64 -i $K/mac-store.provisionprofile | gh secret set APPLE_STORE_PROFILE_BASE64 --env $E
base64 -i $K/AuthKey_$KEY_ID.p8        | gh secret set APPLE_API_KEY_P8_BASE64 --env $E
gh secret set APPLE_API_KEY_ID --env $E --body "$KEY_ID"
```

Then one at a time; each prompts, so nothing lands in shell history:

```bash
gh secret set APPLE_API_ISSUER_ID --env apple-release
```

```bash
gh secret set APPLE_DEVELOPER_ID_P12_PASSWORD --env apple-release
```

```bash
gh secret set APPLE_DISTRIBUTION_P12_PASSWORD --env apple-release
```

```bash
gh secret set APPLE_INSTALLER_P12_PASSWORD --env apple-release
```

| Needed for | Secrets |
| --- | --- |
| Self-install | `APPLE_DEVELOPER_ID_P12_*`, `APPLE_API_*` |
| macOS App Store | `APPLE_DISTRIBUTION_P12_*`, `APPLE_INSTALLER_P12_*`, `APPLE_STORE_PROFILE_BASE64`, `APPLE_API_*` |

Check with `gh secret list --env apple-release` (10 secrets). Remove one with
`gh secret delete NAME --env apple-release`. Don't also add them at repository
level: those skip the approval.

## 7. iOS and iPadOS

iPhone and iPad are one build (`TARGETED_DEVICE_FAMILY = "1,2"`), iOS 15.0 or
later, sharing the bundle ID, App ID, Apple Distribution certificate, API key
and app record above. There is no self-install version: use TestFlight and the
App Store. No CI workflow builds iOS yet, so releases are from your Mac.

### Before the first upload

- **Icon**: the iOS icons are opaque, on white. Keep them without an alpha
  channel, which App Store uploads reject.
- **Test on a real iPhone and iPad**, including rotation, and exporting and
  sharing files.
- If validation asks for a privacy manifest, add
  `ios/Runner/PrivacyInfo.xcprivacy` with the reasons it lists.

### Signing

1. **Xcode → Settings → Accounts**: sign in with the Apple ID on the RePass Cloud team.
2. Open `ios/Runner.xcworkspace` → **Runner → Signing & Capabilities**: keep
   **Automatically manage signing** and team `S4B6L5VAFG`. Xcode creates the
   iOS App Store profile itself when exporting.

For CI later, you'd also need an **App Store Connect** (iOS) profile for the
same App ID and Apple Distribution certificate, as its own secret. The macOS
profile doesn't work for iOS.

### Build and upload

```bash
flutter build ipa --release
export API_PRIVATE_KEYS_DIR=~/.apple-keys
xcrun altool --validate-app -f build/ios/ipa/*.ipa --type ios --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>
xcrun altool --upload-app   -f build/ios/ipa/*.ipa --type ios --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>
```

Or drop the `.ipa` into Apple's **Transporter** app. After processing, test it in
**TestFlight**, then attach the build to a version and **Submit for Review**.

## Renewing

| Item | When it expires or leaks |
| --- | --- |
| Certificate | create a new one, export it, reset its two secrets; regenerate the profile (Apple Distribution) |
| Profile | regenerate, reset `APPLE_STORE_PROFILE_BASE64` |
| API key | revoke it in App Store Connect, create another, reset the three `APPLE_API_*` secrets |

Notarized downloads already released keep working after Developer ID expires,
but **revoking** Developer ID can stop them opening.
