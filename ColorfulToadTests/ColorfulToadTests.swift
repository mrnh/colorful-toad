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
