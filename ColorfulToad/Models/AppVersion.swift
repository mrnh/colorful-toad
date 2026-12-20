import Foundation

enum AppVersion {
    /// "Version 0.6.1 (17)", read from the app's Info.plist.
    static var label: String {
        label(from: Bundle.main.infoDictionary ?? [:])
    }

    static func label(from info: [String: Any]) -> String {
        let version = info["CFBundleShortVersionString"] as? String ?? "?"
        guard let build = info["CFBundleVersion"] as? String else { return "Version \(version)" }
        return "Version \(version) (\(build))"
    }
}
