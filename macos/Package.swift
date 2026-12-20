// swift-tools-version:6.1
import PackageDescription

// The Mac app is built from this package by scripts/bundle.sh. The iPhone, iPad and Watch apps, in
// ../ios, use its libraries: the core, the parts that the apps share, and the widgets.
let extensionSafe: [SwiftSetting] = [.unsafeFlags(["-application-extension"])]

let package = Package(
    name: "FivePM",
    platforms: [.macOS(.v14), .iOS(.v17), .watchOS(.v10)],
    products: [
        .library(name: "FivePMCore", targets: ["FivePMCore"]),
        .library(name: "FivePMKit", targets: ["FivePMKit"]),
        .library(name: "FivePMWidgetUI", targets: ["FivePMWidgetUI"]),
    ],
    targets: [
        /// The countdown and the settings, for the apps and the widgets.
        .target(name: "FivePMCore", swiftSettings: extensionSafe),
        /// What the apps share and the widgets don't: iCloud sync, notifications and the day's arc.
        .target(name: "FivePMKit", dependencies: ["FivePMCore"]),
        /// The widgets, without the bundle that each platform lists them in.
        .target(name: "FivePMWidgetUI", dependencies: ["FivePMCore"], swiftSettings: extensionSafe),
        .executableTarget(
            name: "FivePM",
            dependencies: ["FivePMCore", "FivePMKit", "FivePMWidgetUI"]
        ),
        .executableTarget(
            name: "FivePMWidget",
            dependencies: ["FivePMCore", "FivePMWidgetUI"],
            swiftSettings: extensionSafe,
            linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]
        ),
        .testTarget(name: "FivePMCoreTests", dependencies: ["FivePMCore"]),
        .testTarget(name: "FivePMWidgetUITests", dependencies: ["FivePMWidgetUI"]),
    ]
)
