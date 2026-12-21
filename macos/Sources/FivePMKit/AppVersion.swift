import Foundation

extension Bundle {
    /// The version and the build, such as "2.0.0 (175)": each beta of a version has its own build.
    public var versionAndBuild: String {
        let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
        guard let build = object(forInfoDictionaryKey: "CFBundleVersion") as? String, !build.isEmpty else { return version }
        return "\(version) (\(build))"
    }
}
