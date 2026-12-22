# Releasing

5pm ships through the App Store only, as one app for the Mac, iPhone, iPad and Apple Watch. The Watch app travels inside the iPhone app, and can be installed without it.

Push a signed version tag, such as `v2.0.0`. GitHub Actions builds both apps, signs them with the App Store certificates and sends them to App Store Connect, where they become TestFlight builds. They appear there as the plain version, such as 2.0.0, with the number of commits as their build: a tag such as `v2.0.0-beta.1` gives TestFlight builds of 2.0.0 too. Nothing is submitted for App Store review automatically: that is done by hand in App Store Connect.

The tests run on a Mac of their own while two others build. Neither build is uploaded until the tests have passed: a build that is ready first waits for them, for up to half an hour.

The TestFlight workflow can also be started by hand from the Actions tab. Apple refuses a build number twice, so a second run on the same commit skips the build and upload on each platform whose build App Store Connect already has, and only sends that build to the testers. App Store Connect can take 15 minutes to list a build after its upload: a re-run of a build job before that uploads again, and fails.

If something fails, fix the cause and re-run the failed jobs from the run's page:

- **The tests, or a build:** nothing was sent to the testers for that platform. If the tests failed, neither platform was uploaded.
- **Sending to the testers:** the build is already at Apple, so only this job runs again, and uploads nothing. Starting the workflow by hand with the version and build number does the same for both platforms, without testing or building anything.

A re-run uses the workflow from its tag, so a fix to the workflow only reaches later tags.

## iCloud schema

TestFlight and App Store builds use CloudKit's Production environment, where iCloud refuses any record field it doesn't know. Builds from Xcode use Development, which creates a new field the first time it is saved. A release that saves a new field to iCloud therefore needs it in Production first, or its saves fail with "Cannot create or modify field … in production schema", as in #32.

Before tagging such a release, in the [CloudKit Console](https://icloud.developer.apple.com) open CloudKit Database, container `iCloud.com.joanfabregat.5pm`:

1. If a build from Xcode hasn't saved the field yet, add it under Record Types, in Development, with the type the code uses (the settings record's fields are encrypted: `encryptedValues` means Encrypted String, Encrypted Timestamp…), and save.
2. Click Deploy Schema Changes, check that it lists only the new fields, and deploy.

A field deployed to Production can't be removed or renamed later.

## Signing

The workflow has one build job per platform, which runs one step per script, and one job per platform that sends the build to the testers.

- **Mac:** `macos/scripts/bundle.sh` builds and signs the app, and `package.sh` packages it. Release builds embed the provisioning profiles in `macos/Resources`, which let them use iCloud to sync settings. Local builds get an ad hoc signature and hide that option.
- **iPhone and iPad:** `ios/scripts/archive.sh` archives the app with Xcode and signs it with the profiles in `ios/Profiles`: one for the app, one for its widgets, and the same two for the Watch. Builds from Xcode sign themselves with the development team.
- **Both:**
  - `macos/scripts/wait-for-job.sh` holds the upload back until the tests have passed;
  - each platform's `upload.sh` sends the app to App Store Connect;
  - `macos/scripts/testflight.sh` waits for Apple to process the build, adds it to the external TestFlight groups and submits it to Beta App Review. It runs on Linux, because Apple can take long and GitHub runs only a few Macs at once. Apple reviews one build of each version at a time, so it first expires any older build of the same version and platform that is still waiting for review, or in review: that withdraws the review, and its testers get the new build instead.

The certificates live in the repository's secrets. The Apple Distribution certificate signs both apps. `macos/scripts/store-certificates.sh` makes new ones when they expire.
