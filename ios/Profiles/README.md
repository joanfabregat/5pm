# Provisioning profiles

`scripts/archive.sh` signs releases with two App Store profiles from the Apple Developer site, saved here:

| File | Profile name | App ID |
| --- | --- | --- |
| `5pm-ios-store.mobileprovision` | 5pm iOS App Store | `com.joanfabregat.5pm` |
| `5pm-ios-widget-store.mobileprovision` | 5pm iOS Widget App Store | `com.joanfabregat.5pm.widget` |

Both App IDs need the App Groups capability with `group.com.joanfabregat.5pm`. The app's also needs iCloud
(CloudKit, container `iCloud.com.joanfabregat.5pm`) and Push Notifications. The names must match `project.yml`
and `ExportOptions.plist`.
