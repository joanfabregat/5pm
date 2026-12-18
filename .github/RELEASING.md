# Releasing

5pm ships through the Mac App Store only.

Push a signed version tag, such as `v2.0.0`. GitHub Actions builds the app, signs it with the App Store certificates and sends it to App Store Connect, where it becomes a TestFlight build. It appears there as the plain version, such as 2.0.0, with the number of commits as its build: a tag such as `v2.0.0-beta.1` is a TestFlight build of 2.0.0 too. Nothing is submitted for App Store review automatically: that is done by hand in App Store Connect.

The TestFlight workflow can also be started by hand from the Actions tab. Apple refuses a build number twice, so a tag on the same commit as such a run fails to upload.

## Signing

`macos/scripts/store.sh` builds the app with `macos/scripts/bundle.sh`, then packages and uploads it. Release builds embed the provisioning profiles in `macos/Resources`, which let them use iCloud to sync settings. Local builds get an ad hoc signature and hide that option.

The certificates live in the repository's secrets. `macos/scripts/store-certificates.sh` makes new ones when they expire.
