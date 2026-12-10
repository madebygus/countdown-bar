<p align="center">
  <img src="assets/countdown-mark.svg" width="112" alt="Countdown hourglass mark">
</p>

<p align="center">Countdown</p>

<p align="center">A small, quiet countdown for your Mac menu bar.</p>

Countdown opens to a first-run setup window with a sidebar for Overview, Setup, Settings, and About. After setup, the countdown stays in the menu bar as well. Click its hourglass and remaining-time label for a compact progress view.

### Features

- Remaining time in weeks and days, days, weeks, or months and days
- Percentage passed and left, with a progress bar
- Days passed and days left, with a toggle to hide the breakdown
- Split progress colors with Ocean, Forest, Sunset, and Violet palettes
- Editable start and target dates
- System, light, and dark appearance modes, with a separate Midnight theme setting
- Apple Silicon and Intel support
- Remains active in the menu bar after closing its setup window, without a Dock icon
- Settings saved locally on your Mac

### Screenshots

<p align="center"><img src="assets/v2.0-overview.jpg" width="820" alt="Countdown overview with remaining time, progress bar, and days passed and left"></p>

<p align="center"><img src="assets/v2.0-settings.jpg" width="820" alt="Countdown settings for dates, display format, appearance, progress details, and color palette"></p>

### Install

1. Download the latest `CountdownBar.dmg` from the [latest GitHub release](https://github.com/madebygus/countdown-bar/releases/latest/download/CountdownBar.dmg).
2. Open the downloaded disk image.
3. In the window that opens, drag `CountdownBar.app` onto the `Applications` folder shortcut.
4. Eject the Countdown disk image, then open Countdown from Applications.
5. The setup window opens automatically. Choose start and target dates, format, appearance mode, and whether to use the Midnight theme, then select Start countdown.
6. Use the sidebar to revisit settings or see the progress overview. The countdown also appears in the menu bar.

The v2.0.1 installer is ad hoc signed and is not notarized, so macOS may show a security warning on first launch. Future releases can be signed and notarized with the included `scripts/build-notarized-dmg.sh` workflow. It requires a Developer ID Application certificate and a `notarytool` keychain profile named `CountdownNotary` (or set `NOTARY_PROFILE`). See Verified releases below.

### Version history

See [all Countdown releases and their status](VERSIONS.md).

### Verified releases

Gatekeeper requires a Developer ID Application signature and Apple notarization for a clean first launch. To produce a verified installer:

1. Enroll in the Apple Developer Program and install a Developer ID Application certificate with its private key in your login keychain.
2. Create an App Store Connect API key with permission to submit software for notarization, then store it locally with `xcrun notarytool store-credentials CountdownNotary --key /path/to/AuthKey_ABC123.p8 --key-id ABC123 --issuer YOUR_ISSUER_ID`. Keep the private key out of Git and chat.
3. Find the full signing identity with `security find-identity -v -p codesigning`.
4. Run `DEVELOPER_ID_APPLICATION="Developer ID Application: Your Name (TEAMID)" ./scripts/build-notarized-dmg.sh`.
5. Upload the generated `outputs/CountdownBar.dmg` to a new GitHub release. The script signs with hardened runtime, notarizes and staples both the app and DMG, then validates the result.

The script cannot create the Apple certificate or notarization credentials; those are tied to the developer account.

### Build from source

Requires Xcode 15 or later and macOS 13 or later.

```sh
xcodebuild -project CountdownBar.xcodeproj \
  -scheme CountdownBar \
  -configuration Release \
  -destination 'platform=macOS' \
  build
```

The built app is in Xcode's `DerivedData/Build/Products/Release` folder.

### How progress works

The start date begins at 0% passed. Progress advances through the selected target day and reaches 100% at its end. The remaining-time display counts calendar days. “Months + days” uses 30-day months.
