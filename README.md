<div align="center">
  <img src="assets/icon.png" alt="" width="128">
  <h1>5pm: Workday Countdown</h1>
  <p>A tiny Mac app that counts down to the end of your day.</p>

  [![Release](https://img.shields.io/github/v/release/joanfabregat/5pm?color=FF8A5B)](https://github.com/joanfabregat/5pm/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/joanfabregat/5pm/total?color=FF8A5B)](https://github.com/joanfabregat/5pm/releases)
  ![macOS 14 or later](https://img.shields.io/badge/macOS-14%2B-7A3B69?logo=apple)
  ![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
  [![Web app deployment](https://github.com/joanfabregat/5pm/actions/workflows/deploy.yml/badge.svg)](https://github.com/joanfabregat/5pm/actions/workflows/deploy.yml)
  [![MIT license](https://img.shields.io/github/license/joanfabregat/5pm?color=7A3B69)](LICENSE)

  **[Download for Mac](https://github.com/joanfabregat/5pm/releases/latest)** · **[Open the web version](https://5pm.fabreg.at)**

  <img src="assets/screenshot.png" alt="The 5pm window, its five widgets and the menu bar timer, all counting down to 5:00 PM" width="800">
</div>

## Features

- **Window or menu bar:** a little Liquid Glass window that can stay on top, a timer in the menu bar, or both.
- **Five widgets:** Sunset, Sun Path, Timer Dial, Hour Dots and a plain Countdown.
- **Menu bar timer your way:** choose the icon and the time format, or only show an icon that follows your day. It can turn orange in the last hour.
- **Overtime:** after the target, the timer goes negative until midnight. Or let it start counting to tomorrow.
- **Notifications:** at the target, and 5 to 60 minutes before.
- **Any target:** every half hour of the day, in 12-hour or 24-hour time like the rest of your Mac.

<div align="center">
  <img src="assets/settings.png" alt="The settings, with a choice between a window and the menu bar only" width="420">
</div>

## Install

Download the [latest release](https://github.com/joanfabregat/5pm/releases/latest) and drag 5pm to your Applications folder. It needs macOS 14 or later, on Apple silicon or Intel. Liquid Glass needs macOS 26.

To add a widget, right-click the desktop, choose **Edit Widgets** and search for "5pm".

## Development

The Mac app is in [`macos`](macos), written in Swift with SwiftUI, AppKit and WidgetKit. It builds with the Command Line Tools, without Xcode:

```bash
macos/scripts/test.sh      # Run the tests
macos/scripts/bundle.sh    # Build macos/build/5pm.app
```

The app runs in the App Sandbox. `EDITION=store macos/scripts/bundle.sh` builds the App Store edition, which is the same app without its own updater.

| Folder | Contents |
|---|---|
| `macos/Sources/FivePMCore` | The countdown and the settings, shared by the app and the widgets |
| `macos/Sources/FivePM` | The app |
| `macos/Sources/FivePMWidget` | The widgets |
| `src` | The web version, in React and TypeScript |

The web version needs Node.js 22 or later:

```bash
npm install
npm run dev
```

It is deployed to Cloudflare Pages when a version tag is pushed.

### Releases

Push a version tag, such as `v2.0.0`. GitHub Actions builds, signs and notarizes the Mac app, then publishes the release. A tag such as `v2.0.0-beta.1` makes a pre-release, which installed copies are not offered.

The same tag also sends the App Store edition to TestFlight, where it appears as the plain version, such as 2.0.0, with the number of commits as its build. Nothing is submitted for App Store review automatically. The TestFlight workflow can also be started by hand from the Actions tab; Apple refuses a build number twice, so a tag on the same commit as such a run fails to upload.

## Feedback

[Open an issue](https://github.com/joanfabregat/5pm/issues/new/choose) to report a bug or suggest a feature. Pull requests from outside are not accepted.

## License

[MIT](LICENSE). The font is [Space Grotesk](https://github.com/floriankarsten/space-grotesk), under the SIL Open Font License. The Mac app lists the open-source software it includes under About 5pm › Acknowledgements, and the web version in [licenses.txt](https://5pm.fabreg.at/licenses.txt).
