# iOS TestFlight and App Store

Snippet's iOS app is `com.arthur.snippet`, display name **Snippet**. The
version and build number come from `version:` in `pubspec.yaml` (`1.0.7+14`
is version 1.0.7, build 14). The minimum iOS version is **15.0**, which is
what the current Firebase iOS SDK requires. The app is **iPhone-only**
(portrait). iPad runs the scaled iPhone app. The share sheet still passes a
popover anchor so that scaled iPad run does not crash.

Nothing here uploads a build. Arthur builds on his Mac.

## One-time setup, in order

1. **Apple Developer Program.** Enroll at
   [developer.apple.com/programs](https://developer.apple.com/programs/)
   and wait until the membership is active. Use the Apple ID that should own
   the app.

2. **App ID.** In Certificates, Identifiers & Profiles, register an App ID
   with bundle ID `com.arthur.snippet`. Enable the **Sign in with Apple**
   capability. The repo already has `ios/Runner/Runner.entitlements` with
   that capability.

3. **App Store Connect app.** Create the app with bundle ID
   `com.arthur.snippet`, name Snippet, and a SKU such as `snippet`.
   Add the Apple ID as an internal TestFlight user.

4. **Xcode signing.** On the Mac, install Xcode and Flutter, then open
   `ios/Runner.xcworkspace` (not the `.xcodeproj`). Select the Runner target,
   Signing & Capabilities, the developer team, and Automatic signing. Xcode
   writes `DEVELOPMENT_TEAM` into the project; commit that. It is not a
   secret. Confirm Sign in with Apple is listed and that the provisioning
   profile includes it. Do not commit `.p8`, `.p12`, or `.mobileprovision`
   files.

5. **Firebase iOS app.** The iOS app is already registered in Firebase
   project `snippet-79ab2` (`firebase.json`, bundle `com.arthur.snippet`).
   Download `GoogleService-Info.plist` for that app and put it at
   `ios/Runner/GoogleService-Info.plist`. Also keep `lib/firebase_options.dart`
   on the Mac (`flutterfire configure`, or copy the existing file). Both are
   gitignored. Do not create a second iOS app.

6. **Google sign-in URL scheme.** It is `REVERSED_CLIENT_ID` inside
   `GoogleService-Info.plist`. The committed `Info.plist` contains
   `$(GOOGLE_REVERSED_CLIENT_ID)` and must not contain the real value.
   Generate it (this also runs before `flutter build ipa` and as an Xcode
   pre-action):

   ```bash
   ios/scripts/google_sign_in_url_scheme.sh
   ```

   That writes gitignored `ios/Flutter/GoogleSignIn.xcconfig`. If Google
   sign-in opens and never returns to Snippet, run the script and build again.

7. **Firebase Authentication → Apple.** Enable the Apple provider.
   For an iPhone-only app, leave Services ID, Team ID, Key ID, and the
   private key empty. Firebase uses the native Apple sheet and the bundle
   ID. Also leave Email/Password, Google, and Anonymous enabled.
   A Services ID and a Sign in with Apple key (`.p8`) are needed only if
   Android or the web should offer Sign in with Apple later. Create those
   in the Apple Developer account (Identifiers → Services ID, Keys → Sign
   in with Apple), then paste them into the Firebase Apple provider. Do not
   commit the key.

8. **App Store Connect API key.** Users and Access → Integrations → App
   Store Connect API. Create a team key with App Manager access. Download
   the `.p8` once (Apple will not show it again) and store it at
   `~/.config/snippet/AuthKey.p8` with mode `600`. Note the Key ID and the
   Issuer ID. Never commit the key.

   ```bash
   mkdir -p ~/.config/snippet
   mv ~/Downloads/AuthKey_XXXXXXXXXX.p8 ~/.config/snippet/AuthKey.p8
   chmod 600 ~/.config/snippet/AuthKey.p8
   export SNIPPET_ASC_KEY_ID=XXXXXXXXXX
   export SNIPPET_ASC_ISSUER_ID=the-issuer-uuid
   # optional; this path is the default
   export SNIPPET_ASC_KEY_PATH=$HOME/.config/snippet/AuthKey.p8
   ```

   `APP_STORE_CONNECT_API_KEY_KEY_ID`,
   `APP_STORE_CONNECT_API_KEY_ISSUER_ID`, and
   `APP_STORE_CONNECT_API_KEY_KEY_FILEPATH` are accepted as fallbacks.

9. **On the iPhone, before the first TestFlight upload.** Run from Xcode
   or `flutter run` and check:
   - Continue with Apple and Continue with Google, and Not now
   - Save a card, then View (opens Photos)
   - Share
   - Profile → Delete account and data (confirm with Apple, Google, or the
     password). The saved cards and the Firebase user are removed.

   The required-update screen stays Android-only. iOS does not read
   `min_android_build`.

10. **App privacy.** App Store Connect privacy answers should match
    `ios/Runner/PrivacyInfo.xcprivacy` and [privacy-policy.md](privacy-policy.md):
    name, email, user ID, and saved cards (linked to the account, not used
    for tracking), plus a device ID for Remote Config (not linked).
    Encryption is exempt (`ITSAppUsesNonExemptEncryption` is false) because
    the app only uses HTTPS. Photos access is add-only, to save cards.

## Each release

Bump `version:` in `pubspec.yaml` so the `+build` is higher than every
build already uploaded. Commit. Then, from the repo root:

```bash
.claude/skills/release-closed-test/release-ios.sh
```

That runs `flutter test`, builds the IPA with `flutter build ipa --release`,
and uploads it to TestFlight. The lane does not submit the build for App
Store review. After processing, install it from the TestFlight app.

```bash
.claude/skills/release-closed-test/release-ios.sh --dry-run
```

`--dry-run` still builds the IPA, then validates it with `xcrun altool` and
does not upload. Other flags: `--skip-build`, `--skip-tests`, `--allow-dirty`.
The script refuses uncommitted changes under `lib`, `pubspec.yaml`,
`android/app`, `ios`, and `assets/fonts`.

Check the key without building:

```bash
cd ios && LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 fastlane check_key
```

Run fastlane from `ios/`, never the repo root. From the root it offers to
create an empty `./fastlane/` and then fails on the iOS project.

Prerequisites: `brew install fastlane`, Xcode signed in to the team above,
and the env vars from step 8. `release-ios.sh` sets
`LANG=en_US.UTF-8`.

## What this machine could not verify

A Linux checkout cannot compile or sign the iOS app. Still to do on the Mac:
archive in Xcode, install on the iPhone, and confirm Apple sign-in, Google
sign-in (the URL scheme), Photos → View, the share sheet, and account
deletion against the live Firebase project.
