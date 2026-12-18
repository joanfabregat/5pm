# Releasing

5pm ships through the App Store only, as one app for the Mac, iPhone and iPad.

Push a signed version tag, such as `v2.0.0`. GitHub Actions builds both apps, signs them with the App Store certificates and sends them to App Store Connect, where they become TestFlight builds. They appear there as the plain version, such as 2.0.0, with the number of commits as their build: a tag such as `v2.0.0-beta.1` gives TestFlight builds of 2.0.0 too. Nothing is submitted for App Store review automatically: that is done by hand in App Store Connect.

The TestFlight workflow can also be started by hand from the Actions tab. Apple refuses a build number twice, so a tag on the same commit as such a run fails to upload.

## Signing

`macos/scripts/store.sh` builds the Mac app with `macos/scripts/bundle.sh`, then packages and uploads it. Release builds embed the provisioning profiles in `macos/Resources`, which let them use iCloud to sync settings. Local builds get an ad hoc signature and hide that option.

`ios/scripts/store.sh` archives the iPhone and iPad app with Xcode, signs it with the profiles in `ios/Profiles` and uploads it. Builds from Xcode sign themselves with the development team.

The certificates live in the repository's secrets. The Apple Distribution certificate signs both apps. `macos/scripts/store-certificates.sh` makes new ones when they expire.
