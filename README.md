<div align="center">
  <img src="assets/icon.png" alt="" width="128">
  <h1>5pm: Workday Countdown</h1>
  <p>A tiny Mac app that counts down to the end of your day.</p>

  ![macOS 14 or later](https://img.shields.io/badge/macOS-14%2B-7A3B69?logo=apple)
  ![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
  [![MIT license](https://img.shields.io/github/license/joanfabregat/5pm?color=7A3B69)](LICENSE)

  **Coming soon to the Mac App Store** · **[Join the beta on TestFlight](https://testflight.apple.com/join/tJTzCSKw)**

  <img src="assets/screenshot.png" alt="The 5pm window, its five widgets and the menu bar timer, all counting down to 5:00 PM" width="800">
</div>

## Features

- **Window or menu bar:** a little Liquid Glass window that can stay on top, a timer in the menu bar, or both.
- **Five widgets:** Sunset, Sun Path, Timer Dial, Hour Dots and a plain Countdown.
- **Menu bar timer your way:** choose the icon and the time format, or only show an icon that follows your day. It can turn orange in the last hour.
- **Overtime:** after the target, the timer goes negative until midnight. Or let it start counting to tomorrow.
- **Notifications:** at the target, and 5 to 60 minutes before.
- **Any target:** every quarter hour of the day, in 12-hour or 24-hour time like the rest of your Mac. Type it or use the arrow keys.
- **Working days:** pick the days that count. On the others, the menu bar timer dims and notifications stay quiet.
- **iCloud sync:** your times, notifications and menu bar settings follow you from Mac to Mac.

<div align="center">
  <img src="assets/settings.png" alt="The settings, with a choice between a window and the menu bar only" width="420">
</div>

## Install

5pm is coming to the Mac App Store, which will be the only place to get it. Until then, [join the beta on TestFlight](https://testflight.apple.com/join/tJTzCSKw): install Apple's TestFlight app from the Mac App Store, then open the link on your Mac. It needs macOS 14 or later, on Apple silicon or Intel. Liquid Glass needs macOS 26.

To add a widget, right-click the desktop, choose **Edit Widgets** and search for "5pm".

## Building from source

The Mac app is in [`macos`](macos), written in Swift with SwiftUI, AppKit and WidgetKit. It builds with the Command Line Tools, without Xcode:

```bash
macos/scripts/test.sh      # Run the tests
macos/scripts/bundle.sh    # Build macos/build/5pm.app
```

The iPhone and iPad app is in [`ios`](ios). It needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen), which makes its Xcode project:

```bash
cd ios && xcodegen && open FivePM.xcodeproj
```

| Folder | Contents |
|---|---|
| `macos/Sources/FivePMCore` | The countdown and the settings, shared by the apps and the widgets |
| `macos/Sources/FivePMKit` | iCloud sync, notifications and views that both apps share |
| `macos/Sources/FivePMWidgetUI` | The widgets, for both platforms |
| `macos/Sources/FivePM` | The Mac app |
| `macos/Sources/FivePMWidget` | The Mac widget extension |
| `ios/FivePM` | The iPhone and iPad app |
| `ios/FivePMWidget` | The iPhone and iPad widget extension |

How releases are built and published is described in [RELEASING.md](.github/RELEASING.md).

## Feedback

[Open an issue](https://github.com/joanfabregat/5pm/issues/new/choose) to report a bug or suggest a feature. Pull requests from outside are not accepted.

## Privacy

5pm collects no data. Your settings stay on your devices and in your own iCloud. See the [privacy policy](https://5pm.joanfabregat.com/privacy).

## License

[MIT](LICENSE). The font is [Space Grotesk](https://github.com/floriankarsten/space-grotesk), under the SIL Open Font License. The app lists the open-source software it includes under About 5pm › Acknowledgements.
