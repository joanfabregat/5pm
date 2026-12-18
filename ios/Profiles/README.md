| `5pm-watch-store.mobileprovision` | 5pm Watch App Store | `com.joanfabregat.5pm.watchkitapp` |
| `5pm-watch-widget-store.mobileprovision` | 5pm Watch Widget App Store | `com.joanfabregat.5pm.watchkitapp.widget` |
# Provisioning profiles

`scripts/archive.sh` signs releases with four App Store profiles from the Apple Developer site, saved here:

| File | Profile name | App ID |
| --- | --- | --- |
| `5pm-ios-store.mobileprovision` | 5pm iOS App Store | `com.joanfabregat.5pm` |
| `5pm-ios-widget-store.mobileprovision` | 5pm iOS Widget App Store | `com.joanfabregat.5pm.widget` |

All App IDs need the App Groups capability with `group.com.joanfabregat.5pm`. Those of the two apps, for the iPhone and
the Watch, also need iCloud (CloudKit, container `iCloud.com.joanfabregat.5pm`) and Push Notifications. The names must match `project.yml`
and `ExportOptions.plist`.
