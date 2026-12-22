# Releasing

5pm ships through the App Store only, as one app for the Mac, iPhone, iPad and Apple Watch. The Watch app travels inside the iPhone app, and can be installed without it.

Push a signed version tag, such as `v2.0.0`. GitHub Actions builds both apps, signs them with the App Store certificates and sends them to App Store Connect, where they become TestFlight builds. They appear there as the plain version, such as 2.0.0, with the number of commits as their build: a tag such as `v2.0.0-beta.1` gives TestFlight builds of 2.0.0 too. Nothing is submitted for App Store review automatically: that is done by hand in App Store Connect.

The TestFlight workflow can also be started by hand from the Actions tab. Apple refuses a build number twice, so a second run on the same commit skips the build and upload on each platform whose build App Store Connect already has, and only sends that build to the testers. If a build uploaded but did not reach the testers, re-run the failed job, or start the workflow by hand with its version and build number. App Store Connect can take 15 minutes to list a build after its upload: a re-run before that uploads again, and fails. A re-run uses the workflow from its tag, so a fix to the workflow only reaches later tags.

## iCloud schema

TestFlight and App Store builds use CloudKit's Production environment, where iCloud refuses any record field it doesn't know. Builds from Xcode use Development, which creates a new field the first time it is saved. A release that saves a new field to iCloud therefore needs it in Production first, or its saves fail with "Cannot create or modify field … in production schema", as in #32.

Before tagging such a release, in the [CloudKit Console](https://icloud.developer.apple.com) open CloudKit Database, container `iCloud.com.joanfabregat.5pm`:

1. If a build from Xcode hasn't saved the field yet, add it under Record Types, in Development, with the type the code uses (the settings record's fields are encrypted: `encryptedValues` means Encrypted String, Encrypted Timestamp…), and save.
2. Click Deploy Schema Changes, check that it lists only the new fields, and deploy.

A field deployed to Production can't be removed or renamed later.

## Signing

The workflow has one job per platform, and runs one step per script.

- **Mac:** `macos/scripts/bundle.sh` builds and signs the app, and `package.sh` packages it. Release builds embed the provisioning profiles in `macos/Resources`, which let them use iCloud to sync settings. Local builds get an ad hoc signature and hide that option.
- **iPhone and iPad:** `ios/scripts/archive.sh` archives the app with Xcode and signs it with the profiles in `ios/Profiles`: one for the app, one for its widgets, and the same two for the Watch. Builds from Xcode sign themselves with the development team.
- **Both:**
  - each platform's `upload.sh` sends the app to App Store Connect;
  - `macos/scripts/testflight.sh` waits for Apple to process the build, adds it to the external TestFlight groups and submits it to Beta App Review. Apple reviews one build of each version at a time, so it first expires any older build of the same version and platform that is still waiting for review, or in review: that withdraws the review, and its testers get the new build instead.

The certificates live in the repository's secrets. The Apple Distribution certificate signs both apps. `macos/scripts/store-certificates.sh` makes new ones when they expire.
