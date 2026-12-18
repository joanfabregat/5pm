# Releasing

Push a signed version tag, such as `v2.0.0`. GitHub Actions then:

- **Builds, signs and notarizes the Mac app** and publishes the GitHub release with its disk image, update feed and checksum. A tag such as `v2.0.0-beta.1` makes a pre-release, which installed copies are not offered.
- **Sends the App Store edition to TestFlight.** It appears there as the plain version, such as 2.0.0, with the number of commits as its build. Nothing is submitted for App Store review automatically.

The TestFlight workflow can also be started by hand from the Actions tab. Apple refuses a build number twice, so a tag on the same commit as such a run fails to upload.

## Editions

`macos/scripts/bundle.sh` builds the GitHub edition, which updates itself with Sparkle. `EDITION=store macos/scripts/bundle.sh` builds the App Store edition: the same app without its updater, and without the anonymous launch count. Both run in the App Sandbox.

Release builds embed a provisioning profile from `macos/Resources`, which lets them use iCloud to sync settings. Other builds hide that option.
