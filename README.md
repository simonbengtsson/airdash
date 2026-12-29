# AirDash File Sharing

Transfer photos and files to any device.

### Get the app

- [Apple App Store (iOS & macOS)](https://apps.apple.com/se/app/airdash-file-sharing/id1596599922)
- [Homebrew (macOS)](https://formulae.brew.sh/cask/airdash)
- [Google Play (Android)](https://play.google.com/store/apps/details?id=io.flown.airdash)
- [Microsoft Store (Windows)](https://apps.microsoft.com/store/detail/airdash/9NL9K7CSG30T)
- [Snap Store (Linux)](https://snapcraft.io/airdash)

### Analytics

- [Analytics Dashboard](https://mixpanel.com/p/XKeBKcwzQ5HjuUxuxHv934)

### Key features

- Support for all major platforms and app stores (iOS, macOS, Windows, Linux and Android)
- Free forever to send any number of files of any size
- Maximum privacy and security by fully encrypting files and transferring them directly between devices
- Quickly start transfers using native mobile share sheet and drag and drop on desktop
- Send files anywhere (no need to be on the same network or nearby)
- Automatically uses the best and fastest connection available (wifi, mobile internet, ethernet etc)

### Key technologies

- Flutter (iOS, macOS, Android, Linux and Windows apps)
- WebRTC (file and data transfers, with TURN servers from Cloudflare)
- Firebase Firestore (WebRTC signaling and config storage)
- Firebase Functions (device pairing and config automation)
- Firebase Hosting (website and static files hosting)
- App Store Connect API and Microsoft Store submission API (release automation)
- Mixpanel (web and app analytics)
- Sentry (app monitoring and error tracking)

### Run project

- Create a firebase project (https://console.firebase.google.com) and enable firestore and anonymous authentication
- Upgrade the project to the Blaze (pay as you go) plan, which Firebase requires for deploying functions
- Create a .env file by duplicating the .env.sample file
- Replace the firebase project id and web API key in the .env file with the ones for your project (firebase console -> project settings)
- Run `dart tools/scripts.dart app_env` to get a env.dart file
- Deploy the pairing backend function by `cd functions && npm i && npx firebase deploy --only functions:pairing`
- Deploy the firestore rules by `npx firebase deploy --only firestore:rules` (from the functions folder). Without them signaling fails with PERMISSION_DENIED errors
- Run app using editor or `flutter run`

By default a Google STUN server is used to connect peers. To enable TURN servers as well, create a TURN key at https://developers.cloudflare.com/realtime/turn/, add it to a functions/.env file (see functions/.env-sample) and deploy the updateIceServers backend function with `npx firebase deploy --only functions:updateIceServers`. It refreshes the TURN credentials in Firestore every 6 hours.

### Contribute

Contributions are very much welcome on everything from bug reports to feature development. If you
want to change something major write an issue about it first to ensure it will be considered for
merge.

### Publish guide (for contributors)

Prepare

- Update libraries
- flutter pub get
- Update changelog.md and version in pubspec.yaml and snapcraft.yaml
- git commit -am vX.X.X
- git tag "vX.X.X"
- git push && git push -f --tags

Build Windows, Linux and Android (GitHub Actions)

- Pushing the vX.X.X tag runs the "Build" workflow (.github/workflows/build.yml), which builds Windows, Linux and Android
  - Run it manually with gh workflow run build.yml (or from the Actions tab), add -f platforms=windows, linux or android to build only one
  - Requires the APP_ENV_JSON repo secret (the map from lib/env.dart)
  - Android also requires ANDROID_KEYSTORE_BASE64 (base64 -i android/upload-keystore.jks) and ANDROID_KEY_PROPERTIES (contents of android/key.properties)
- Wait for it to finish: gh run watch
- Download the files straight into release/:
  - RUN_ID=$(gh run list --workflow build.yml -L 1 --json databaseId -q '.[0].databaseId')
  - gh run download $RUN_ID -n airdash-msix -D release
  - gh run download $RUN_ID -n airdash-snap -D release
  - gh run download $RUN_ID -n airdash-aab -D release
  - Gives release/airdash.msix, release/airdash.snap and release/airdash.aab

Build iOS and macOS (Xcode Cloud)

- Xcode Cloud workflows (one per app, set up in Xcode -> Product -> Xcode Cloud) build on vX.X.X tags, sign and upload to App Store Connect
  - ios/ci_scripts/ci_post_clone.sh and macos/ci_scripts/ci_post_clone.sh run tools/xcode_cloud_setup.sh, which installs Flutter (same FLUTTER_VERSION as build.yml), creates lib/env.dart and runs flutter build --config-only
  - Requires the APP_ENV_JSON secret environment variable in each workflow
- Follow the builds in App Store Connect -> Xcode Cloud (or Xcode -> Report navigator -> Cloud)

iOS

- Submit the uploaded build for review in App Store Connect
- Local build instead: flutter build ipa and distribute with Transporter

macOS

- Submit the uploaded build for review in App Store Connect
- Direct download dmg: download the notarized app from the Xcode Cloud build (Developer ID workflow) to release/AirDash.app, then npx appdmg appdmg.json release/airdash.dmg
- Local build instead: flutter build macos, Archive -> Distribute -> Direct Distribution, then mkdir -p release && npx appdmg appdmg.json release/airdash.dmg

Android

- Upload release/airdash.aab -> open https://play.google.com/console/u/0/developers/6822011924129869646/app/4975414306006741094/tracks/production
- App Bundle Explorer -> Download signed apk -> release/airdash.apk
- Local build instead: flutter build appbundle && mkdir -p release && cp build/app/outputs/bundle/release/app-release.aab release/airdash.aab

Windows

- Create new update with airdash.msix -> open https://partner.microsoft.com/en-us/dashboard/products/9NL9K7CSG30T

Linux (Snap Store)

- snapcraft upload --release=stable release/airdash.snap

Create Github release

- open https://github.com/simonbengtsson/airdash/releases/new
- Attach
  - release/airdash.apk
  - release/airdash.dmg
  - release/airdash.msix
  - release/airdash.snap
