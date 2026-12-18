# Releasing

5pm ships through the App Store only, as one app for the Mac, iPhone, iPad and Apple Watch. The Watch app travels inside the iPhone app, and can be installed without it.

Push a signed version tag, such as `v2.0.0`. GitHub Actions builds both apps, signs them with the App Store certificates and sends them to App Store Connect, where they become TestFlight builds. They appear there as the plain version, such as 2.0.0, with the number of commits as their build: a tag such as `v2.0.0-beta.1` gives TestFlight builds of 2.0.0 too. Nothing is submitted for App Store review automatically: that is done by hand in App Store Connect.

The TestFlight workflow can also be started by hand from the Actions tab. Apple refuses a build number twice, so a tag on the same commit as such a run fails to upload. If a build uploaded but did not reach the testers, start the workflow by hand with its version and build number: it then skips the build and only sends that build to the testers.

## Signing

The workflow has one job per platform, and runs one step per script.

- **Mac:** `macos/scripts/bundle.sh` builds and signs the app, and `package.sh` packages it. Release builds embed the provisioning profiles in `macos/Resources`, which let them use iCloud to sync settings. Local builds get an ad hoc signature and hide that option.
- **iPhone and iPad:** `ios/scripts/archive.sh` archives the app with Xcode and signs it with the profiles in `ios/Profiles`: one for the app, one for its widgets, and the same two for the Watch. Builds from Xcode sign themselves with the development team.
- **Both:**
  - each platform's `upload.sh` sends the app to App Store Connect;
  - `macos/scripts/testflight.sh` waits for Apple to process the build, adds it to the external TestFlight groups and submits it to Beta App Review.

The certificates live in the repository's secrets. The Apple Distribution certificate signs both apps. `macos/scripts/store-certificates.sh` makes new ones when they expire.
