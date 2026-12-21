<div align="center">
  <img src="assets/icon.png" alt="" width="128">
  <h1>5pm: Workday Countdown</h1>
  <p>A tiny app for Mac, iPhone, iPad and Apple Watch that counts down to the end of your day.</p>

  ![macOS 14 or later](https://img.shields.io/badge/macOS-14%2B-7A3B69?logo=apple)
  ![iOS and iPadOS 17 or later](https://img.shields.io/badge/iOS%20%26%20iPadOS-17%2B-7A3B69?logo=apple)
  ![watchOS 10 or later](https://img.shields.io/badge/watchOS-10%2B-7A3B69?logo=apple)
  ![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
  [![MIT license](https://img.shields.io/github/license/joanfabregat/5pm?color=7A3B69)](LICENSE)

  **Coming soon to the App Store** · **[Join the beta on TestFlight](https://testflight.apple.com/join/tJTzCSKw)**

  <img src="assets/screenshot.png" alt="The 5pm window, its five widgets and the menu bar timer, all counting down to 5:00 PM" width="800">
</div>

## On the Mac

- **Window or menu bar:** a little Liquid Glass window that can stay on top, a timer in the menu bar, or both.
- **Five widgets:** Sunset, Sun Path, Timer Dial, Hour Dots and a plain Countdown.
- **Menu bar timer your way:** choose the icon and the time format, or only show an icon that follows your day. It can turn orange in the last hour.
- **Overtime:** after the target, the timer goes negative until midnight. Or let it start counting to tomorrow.
- **Notifications:** at the target, and 5 to 60 minutes before. Each device has its own, so they go off only where you want them.
- **Any target:** every quarter hour of the day, in 12-hour or 24-hour time like the rest of your Mac. Type it or use the arrow keys.
- **Working days:** pick the days that count. On the others, the menu bar timer dims and notifications stay quiet.
- **iCloud sync:** your times and working days follow you between your Macs, iPhone and iPad. Macs share their menu bar settings too.
- **A short welcome:** the first time 5pm opens, it asks for your workday, the window or the menu bar, and notifications. If your settings are already in iCloud, it offers them, ready to use.

<div align="center">
  <img src="assets/settings.png" alt="The settings, with a choice between a window and the menu bar only" width="420">
</div>

## On iPhone and iPad

<div align="center">
  <img src="assets/ios.png" alt="5pm on iPhone: the Arc and Sunset designs, the welcome screen where you pick one, and the Live Activity on the Lock Screen" width="800">
</div>

- **Two designs:** Arc shows the sun on its way through your day, Sunset lets it sink into the sea.
- **Five color themes:** Golden hour, Peach, Pink dusk, Clear sky and Ember. The sky turns dark blue when your day is over.
- **Live Activity:** the time left on the Lock Screen and in the Dynamic Island. It is off until you turn it on.
- **Widgets:** the same five as on the Mac, for the Home Screen. The countdown and the dial also fit the Lock Screen.
- **A short welcome:** your workday, your design and colors, then notifications and the Live Activity. On a new iPhone or iPad, it offers the settings you already have in iCloud.
- **The rest of the Mac app:** overtime, notifications, working days and iCloud sync.

<div align="center">
  <img src="assets/ipad.png" alt="5pm on iPad in landscape, in the Arc and Sunset designs" width="800">
</div>

## On Apple Watch

- **Works on its own:** set your hours, working days and overtime on the Watch, with or without 5pm on your iPhone. When both have it, they keep each other up to date.
- **Complications:** a countdown with a bar, the sun path and a timer dial.
- **Notifications:** at the target, and 5 to 60 minutes before, set on the Watch itself. If your iPhone already sends them, the Watch app stays quiet.
- **The same look:** both designs and the five color themes, chosen on the Watch.
- **A welcome of its own:** without 5pm on your iPhone, the Watch asks for your hours, days, look and notifications, or offers your settings from iCloud. With 5pm on your iPhone, it takes the iPhone's settings and skips it.

## Install

5pm is coming to the App Store, which will be the only place to get it. Until then, [join the beta on TestFlight](https://testflight.apple.com/join/tJTzCSKw): install Apple's TestFlight app from the App Store, then open the link on your Mac, iPhone or iPad. The Watch app comes with the iPhone app. 5pm needs macOS 14 or later, on Apple silicon or Intel, iOS or iPadOS 17 or later, or watchOS 10 or later. Liquid Glass needs macOS 26.

To add a widget on the Mac, right-click the desktop, choose **Edit Widgets** and search for "5pm". On iPhone and iPad, touch and hold the Home Screen, then tap **Edit** and **Add Widget**. On Apple Watch, touch and hold the watch face, tap **Edit**, and swipe to the complications.

## Building from source

The Mac app is in [`macos`](macos), written in Swift with SwiftUI, AppKit and WidgetKit. It builds with the Command Line Tools, without Xcode:

```bash
macos/scripts/test.sh      # Run the tests
macos/scripts/bundle.sh    # Build macos/build/5pm.app
```

The iPhone, iPad and Watch apps are in [`ios`](ios). They need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen), which makes their Xcode project:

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
| `ios/FivePMWatch` | The Watch app |
| `ios/FivePMWatchWidget` | The Watch complications |
| `ios/Shared` | What the iPhone and Watch apps share |

How releases are built and published is described in [RELEASING.md](.github/RELEASING.md).

## Feedback

[Open an issue](https://github.com/joanfabregat/5pm/issues/new/choose) to report a bug or suggest a feature. Pull requests from outside are not accepted.

## Privacy

5pm collects no data. Your settings stay on your devices and in your own iCloud. See the [privacy policy](https://5pm.joanfabregat.com/privacy).

## License

[MIT](LICENSE). The font is [Space Grotesk](https://github.com/floriankarsten/space-grotesk), under the SIL Open Font License. The app lists the open-source software it includes under About 5pm › Acknowledgements.
