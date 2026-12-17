// swift-tools-version:6.1
import PackageDescription

let package = Package(
    name: "FivePM",
    platforms: [.macOS(.v14)],
    traits: [
        .default(enabledTraits: ["Updater"]),
        // Off for the App Store, which installs updates itself. `#if Updater` in the code follows it.
        .trait(name: "Updater", description: "The app updates itself with Sparkle."),
    ],
    dependencies: [.package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.0")],
    targets: [
        .target(name: "FivePMCore", swiftSettings: [.unsafeFlags(["-application-extension"])]),
        .executableTarget(
            name: "FivePM",
            dependencies: [
                "FivePMCore",
                .product(name: "Sparkle", package: "Sparkle", condition: .when(traits: ["Updater"])),
            ],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .executableTarget(
            name: "FivePMWidget",
            dependencies: ["FivePMCore"],
            swiftSettings: [.unsafeFlags(["-application-extension"])],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]
        ),
        .testTarget(name: "FivePMCoreTests", dependencies: ["FivePMCore"]),
        .testTarget(name: "FivePMTests", dependencies: ["FivePM"]),
        .testTarget(name: "FivePMWidgetTests", dependencies: ["FivePMWidget"]),
    ]
)
