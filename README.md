<p align="center">
  <img src="assets/countdown-mark.svg" width="112" alt="Countdown hourglass mark">
</p>

<p align="center">Countdown</p>

<p align="center">A small, quiet countdown for your Mac menu bar.</p>

Countdown opens to a first-run setup window with a sidebar for Overview, Setup, Settings, and About. After setup, the countdown stays in the menu bar as well. Click its hourglass and remaining-time label for a compact progress view.

### Features

- Remaining time in weeks and days, days, weeks, or months and days
- Percentage passed and left, with a progress bar
- Editable start and target dates
- System, light, dark, and midnight appearances
- Apple Silicon and Intel support
- Settings saved locally on your Mac

### Install

1. Download the latest `CountdownBar.dmg` from the [latest GitHub release](https://github.com/madebygus/countdown-bar/releases/latest/download/CountdownBar.dmg).
2. Open the downloaded disk image.
3. In the window that opens, drag `CountdownBar.app` onto the `Applications` folder shortcut.
4. Eject the Countdown disk image, then open Countdown from Applications.
5. The setup window opens automatically. Choose start and target dates, format, and appearance, then select Start countdown.
6. Use the sidebar to revisit settings or see the progress overview. The countdown also appears in the menu bar.

The app is ad hoc signed and is not notarized with an Apple Developer ID. If macOS blocks the first launch, Control-click Countdown in Applications, choose Open, then confirm Open in the dialog.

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
