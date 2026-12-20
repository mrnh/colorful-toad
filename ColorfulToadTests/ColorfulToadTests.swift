import Foundation
import Testing
@testable import ColorfulToad

struct ColorfulToadTests {
    /// The app version must follow MAJOR.MINOR.PATCH (see CHANGELOG.md).
    /// In a hosted unit test, Bundle.main is the app itself.
    @Test func marketingVersionIsSemantic() throws {
        let version = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
        #expect(version.wholeMatch(of: #/\d+\.\d+\.\d+/#) != nil)
    }
}

struct AppVersionTests {
    @Test func labelShowsVersionAndBuild() {
        #expect(AppVersion.label(from: ["CFBundleShortVersionString": "1.2.3", "CFBundleVersion": "42"]) == "Version 1.2.3 (42)")
        #expect(AppVersion.label(from: ["CFBundleShortVersionString": "1.2.3"]) == "Version 1.2.3")
        #expect(AppVersion.label(from: [:]) == "Version ?")
    }

    @Test func appLabelMatchesBundle() {
        #expect(AppVersion.label.hasPrefix("Version "))
    }
}
