// swift-tools-version:6.1
import PackageDescription

let package = Package(
    name: "FivePM",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "FivePMCore", swiftSettings: [.unsafeFlags(["-application-extension"])]),
        .executableTarget(
            name: "FivePM",
            dependencies: ["FivePMCore"]
        ),
        .executableTarget(
            name: "FivePMWidget",
            dependencies: ["FivePMCore"],
            swiftSettings: [.unsafeFlags(["-application-extension"])],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]
        ),
        .testTarget(name: "FivePMCoreTests", dependencies: ["FivePMCore"]),
        .testTarget(name: "FivePMWidgetTests", dependencies: ["FivePMWidget"]),
    ]
)
