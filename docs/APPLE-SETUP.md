# Apple setup

Where everything for Apple lives, and how to make it again. My Little CRM is
signed and uploaded **from the Mac, not by GitHub**. For the steps of a release
see [APPLE-RELEASE.md](APPLE-RELEASE.md).

| | Value |
| --- | --- |
| Team | RePass Cloud Pty Limited, `S4B6L5VAFG` |
| Bundle ID (all Apple platforms) | `com.repasscloud.mylittlecrm` |

## 1. Where everything is

Set up on 17 December 2026.

| What | Where | Expires |
| --- | --- | --- |
| Apple Distribution certificate (App Store: Mac, iPhone, iPad) | login keychain; copy in `~/.apple-keys/apple-distribution.p12` | 17 Dec 2027 |
| Mac Installer Distribution certificate (Mac App Store package). Keychain name: `3rd Party Mac Developer Installer` | login keychain; copy in `~/.apple-keys/mac-installer.p12` | 17 Dec 2027 |
| Developer ID Application certificate (the DMG) | login keychain; copy in `~/.apple-keys/developer-id.p12` | 25 Dec 2027 |
| Mac App Store profile | `~/.apple-keys/My_Little_CRM_Mac_App_Store.provisionprofile` | 17 Dec 2027 |
| App Store Connect key **Flutter Release Kit (App Mgr)**, a team key with the App Manager role | `~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8`, where Apple's tools look by themselves. Don't move it | no date |
| Its Key ID and Issuer ID | `APP_STORE_CONNECT_KEY_ID` and `APP_STORE_CONNECT_ISSUER_ID` in `~/.zshrc` | |
| Notarization login | keychain profile `repasscloud-notary` | |
| iPhone and iPad profile | Xcode makes it when exporting | |

`frk` needs none of these: it doesn't sign for the App Store or upload.

### The `.p12` passwords

Each `.p12` has its own password, kept in the login keychain with the `token_`
functions in `~/.zshrc`:

| File | Keychain name |
| --- | --- |
| `developer-id.p12` | `apple:developer-id-p12` |
| `apple-distribution.p12` | `apple:apple-distribution-p12` |
| `mac-installer.p12` | `apple:mac-installer-p12` |

| To | Run |
| --- | --- |
| Save or replace one (it asks, and shows nothing) | `token_set apple:developer-id-p12` |
| List the names | `token_list apple` |
| Check one is there | `token_exists apple:developer-id-p12` |
| Print one **on screen** | `token_get apple:developer-id-p12` |
| Delete one | `token_delete apple:developer-id-p12` |

Check that a saved password opens its file, without showing it:

```bash
P12="$(token_get apple:developer-id-p12)" openssl pkcs12 -legacy -in ~/.apple-keys/developer-id.p12 -passin env:P12 -nokeys -clcerts | grep subject
```

Daily signing doesn't use the `.p12` files or their passwords. They are for
moving to another Mac, so **keep the three `.p12` files, their passwords and the
`.p8` in a password manager too**: this keychain is only on this Mac, and Apple
lets a `.p8` be downloaded only once.

On a new Mac, double-click each `.p12` and enter its password.

> The repository is **public**. Never put a certificate, key, profile or
> password in it. `.gitignore` blocks the usual file types, not a text file of
> passwords.

## 2. Register the bundle ID

1. Open [Identifiers](https://developer.apple.com/account/resources/identifiers/list)
   and pick the RePass Cloud team.
2. If `com.repasscloud.mylittlecrm` is listed, use it (Xcode may have registered it).
3. Otherwise **+** → **App IDs** → **App**, description `My Little CRM`,
   **Explicit** bundle ID `com.repasscloud.mylittlecrm`. No extra capabilities
   are needed: App Sandbox is an entitlement, not a capability here.

One App ID covers macOS, iOS and iPadOS.

## 3. Certificates

Needed again only when one expires or is lost.

1. **Keychain Access → Certificate Assistant → Request a Certificate From a
   Certificate Authority**. Email `hello@repasscloud.com`, leave CA Email empty,
   choose **Saved to disk**, and save it in `~/.apple-keys` (Cmd+Shift+G). The
   Common Name becomes the private key's name:

   | Certificate | Common Name | Save as |
   | --- | --- | --- |
   | Apple Distribution | `RePass Cloud Apple Distribution` | `AppleDistribution.certSigningRequest` |
   | Mac Installer Distribution | `RePass Cloud Mac Installer` | `MacInstaller.certSigningRequest` |

2. In [Certificates](https://developer.apple.com/account/resources/certificates/list),
   **+** → the type → upload the request → download. Don't pick **Apple
   Development**, which is next to Apple Distribution.
3. Install them:

   ```bash
   security import ~/.apple-keys/AppleDistribution.cer -k ~/Library/Keychains/login.keychain-db
   security import ~/.apple-keys/MacInstaller.cer -k ~/Library/Keychains/login.keychain-db
   ```

4. Check that all three are listed:

   ```bash
   security find-identity -v | grep -E 'Developer ID Application|Apple Distribution|3rd Party Mac Developer Installer'
   ```

5. In **Keychain Access → login → My Certificates**, right-click each new one →
   **Export** → `.p12`, with the names in section 1. Then
   `chmod 600 ~/.apple-keys/*.p12`, and save each password with `token_set`.

**Distribution Managed** on Apple's site is kept by Apple for Xcode. The
scripts can't use it; leave it there. **Developer ID Installer** (in the login
keychain, no `.p12` copy) is only for a PKG installer outside the App Store:
see "Or a PKG installer" in [APPLE-RELEASE.md](APPLE-RELEASE.md).

## 4. Mac App Store profile

In [Profiles](https://developer.apple.com/account/resources/profiles/list):
**+** → **Mac App Store Connect** (Distribution) → App ID
`com.repasscloud.mylittlecrm` → type **Mac** → the Apple Distribution
certificate → name `My Little CRM Mac App Store` → download to `~/.apple-keys`.

Make it again whenever the Apple Distribution certificate is replaced. The DMG
needs no profile.

## 5. App Store Connect

### API key

Already made: see section 1. To replace it:
[Users and Access → Integrations → App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api)
→ **Team Keys** → **+**, role **App Manager**. Download the `.p8` (**only
possible once**) into `~/.appstoreconnect/private_keys`, keeping its name, and
update the two IDs in `~/.zshrc`.

### App record

1. [Apps](https://appstoreconnect.apple.com/apps) → **+** → **New App**.
2. Tick **macOS** and **iOS**. Name `My Little CRM` (must be unique in the
   store), your language, the bundle ID above, SKU `REPASSCLOUD-MYLITTLECRM`.
3. One record with both platforms and the same bundle ID makes a **universal
   purchase**. Each platform still has its own builds, screenshots and review.

### Listing (before the first review)

- **App Privacy**: answer from what the app really does. The app collects no
  data.
- **Privacy policy URL**: `https://repasscloud.com/legal/my-little-crm-privacy/`
- **Support URL**: `https://repasscloud.com/contact/`
- **Marketing URL** (optional): `https://repasscloud.com/products/my-little-crm/`
- **All the text to paste**: [app-store/listing.md](app-store/listing.md)
- Description, keywords, category (the Mac build declares Productivity), age
  rating, price and availability, copyright.
- **Screenshots**: ready in [`docs/app-store/screenshots`](app-store/screenshots),
  with fictional data only. Remake them with `tool/store_listing/app_store.sh`.

  | Folder | Upload as | Pixels |
  | --- | --- | --- |
  | `iphone-large` | iPhone, Dynamic Island (large) | 1320 × 2868 |
  | `iphone-medium` | iPhone, Dynamic Island (medium) | 1206 × 2622 |
  | `iphone-duo-closed` | iPhone Duo, closed (outer display) | 1398 × 2034 |
  | `ipad-13` | iPad 13-inch | 2064 × 2752 |
  | `mac` | Mac | 2880 × 1800 |

  Files are named `{number}-{model}-{language}-{screen}.png`. `iphone-medium`,
  `ipad-13` and `mac` come in every language (en, de, es, fr, it, ko, pt-BR),
  with the sample records translated; the others are English.

  The app preview video, `docs/app-store/previews/iphone-medium.mp4`, is
  made by `tool/store_listing/app_preview.sh`.

  Apple will also require iPhone Duo screenshots from April 2027. Remake just
  one set with, for example, `tool/store_listing/app_store.sh iphone-medium`.
- **Export compliance**: already answered by `ITSAppUsesNonExemptEncryption` in
  both `Info.plist` files.
- **App Review notes**: offline app, no account needed.
- **Business → Agreements**: accept any pending agreement.

## 6. iPhone and iPad

One build for both (`TARGETED_DEVICE_FAMILY = "1,2"`), iOS 15.0 or later. There
is no version outside the App Store: use TestFlight.

1. **Xcode → Settings → Accounts**: sign in with the Apple ID on the RePass
   Cloud team.
2. Open `ios/Runner.xcworkspace` → **Runner → Signing & Capabilities**: keep
   **Automatically manage signing** and team `S4B6L5VAFG`.

- **Icon**: the iOS icons are opaque, on white. Keep them without an alpha
  channel, which App Store uploads reject.
- **Test on a real iPhone and iPad**, including rotation, and exporting and
  sharing files.
- If validation asks for a privacy manifest, add
  `ios/Runner/PrivacyInfo.xcprivacy` with the reasons it lists.

## 7. GitHub (not set up)

The workflows can also sign: `release.yml` and `macos-finish.yml` for a
notarized ZIP, `macos-app-store.yml` for the Mac App Store. They need an
`apple-release` environment, which **doesn't exist, on purpose**, and they are
paused ([GITHUB-ACTIONS.md](GITHUB-ACTIONS.md)). If you turn `release.yml` back
on without the environment, its **macos-notarize** job fails; Android and
Windows still publish.

To use them one day, first create the environment with yourself as required
reviewer and `main` as the only branch, and only then add these ten secrets to
it (never at repository level, which skips the approval):

- `APPLE_DEVELOPER_ID_P12_BASE64`, `APPLE_DEVELOPER_ID_P12_PASSWORD`
- `APPLE_DISTRIBUTION_P12_BASE64`, `APPLE_DISTRIBUTION_P12_PASSWORD`
- `APPLE_INSTALLER_P12_BASE64`, `APPLE_INSTALLER_P12_PASSWORD`
- `APPLE_STORE_PROFILE_BASE64`
- `APPLE_API_KEY_P8_BASE64`, `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`

## Renewing

| Item | When it expires or leaks |
| --- | --- |
| Certificate | make a new one (section 3), export it, save its password; make the profile again for Apple Distribution |
| Profile | make it again (section 4) |
| API key | revoke it in App Store Connect and make another (section 5) |

Notarized downloads already released keep working after Developer ID expires,
but **revoking** Developer ID can stop them opening.
