import Foundation
import Testing
import SwiftData
import UIKit
@testable import ColorfulToad

/// Icons the user adds from Photos or Files.
struct CustomIconTests {
    private func tempFolder() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("icons-\(UUID())", isDirectory: true)
    }

    private func pngData(width: CGFloat, height: CGFloat) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }.pngData()!
    }

    @Test func addedIconIsSmallAndListed() throws {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let name = try CustomIcons.add(pngData(width: 1000, height: 500), in: folder)
        #expect(CustomIcons.isCustom(name))
        #expect(CustomIcons.all(in: folder) == [name])
        let image = try #require(CustomIcons.image(named: name, in: folder))
        #expect(image.size.width * image.scale == 256)
        #expect(image.size.height * image.scale == 128)
    }

    @Test func smallImagesAreNotEnlarged() {
        let image = UIImage(data: pngData(width: 40, height: 20))!
        let result = CustomIcons.downscaled(image, maxSide: 256)
        #expect(result.size == CGSize(width: 40, height: 20))
    }

    @Test func deleteRemovesTheFile() throws {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let name = try CustomIcons.add(pngData(width: 64, height: 64), in: folder)
        CustomIcons.delete(name, in: folder)
        #expect(CustomIcons.all(in: folder).isEmpty)
        #expect(CustomIcons.image(named: name, in: folder) == nil)
    }

    @Test func rejectsNonImagesAndForeignNames() {
        #expect(throws: (any Error).self) { try CustomIcons.add(Data("hello".utf8), in: tempFolder()) }
        #expect(!CustomIcons.isCustom("star.fill"))
        #expect(CustomIcons.fileURL(for: "custom:../../secret") == nil)
        #expect(CustomIcons.fileURL(for: "star.fill") == nil)
    }
}

/// 0.29.1: own pictures fill 85 % of the shape at 100 %, scaled-up ones keep their look.
struct CustomIconSizeTests {
    @Test func picturesFillEightyFivePercent() {
        #expect(abs(0.42 * 1.2 * CustomIcons.pictureBoost - 0.85) < 0.0001)
    }

    @Test func scaledUpPicturesKeepTheirSize() {
        let adjusted = CustomIconSizeMigration.adjusted(2.5)
        #expect(abs(adjusted * CustomIcons.pictureBoost - 2.5) < 0.0001) // about 148 %
        #expect(CustomIconSizeMigration.adjusted(1) == 1)    // gets the new, bigger default
        #expect(CustomIconSizeMigration.adjusted(0.7) == 0.7)
        #expect(CustomIconSizeMigration.adjusted(1.2) == 1)  // never below 100 %
    }

    @Test func migrationOnlyTouchesOwnPicturesOnce() throws {
        let container = try ModelContainer(for: ListEntry.self, TextComponent.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let picture = ListEntry(title: "Picture", sortIndex: 0)
        picture.iconName = CustomIcons.prefix + UUID().uuidString
        picture.iconScale = 2.5
        let symbol = ListEntry(title: "Symbol", sortIndex: 1)
        symbol.iconScale = 2.5
        context.insert(picture)
        context.insert(symbol)
        let defaults = UserDefaults(suiteName: "CustomIconSizeTests-\(UUID().uuidString)")!
        CustomIconSizeMigration.migrateIfNeeded(context: context, defaults: defaults)
        CustomIconSizeMigration.migrateIfNeeded(context: context, defaults: defaults)
        #expect(abs(picture.iconScale - 2.5 / CustomIcons.pictureBoost) < 0.0001)
        #expect(symbol.iconScale == 2.5)
    }
}

/// The GitHub logo that GitHub components start with (0.39.1).
struct BuiltInIconTests {
    @Test func githubLogoIsBuiltIn() {
        #expect(BuiltInIcons.isBuiltIn(BuiltInIcons.github))
        #expect(BuiltInIcons.assetName(BuiltInIcons.github) == "GitHubLogo")
        #expect(!CustomIcons.isCustom(BuiltInIcons.github))
        #expect(!BuiltInIcons.isBuiltIn("star.fill"))
    }

    @Test func searchFindsTheLogo() {
        #expect(BuiltInIcons.matching("") == [BuiltInIcons.github])
        #expect(BuiltInIcons.matching("Git") == [BuiltInIcons.github])
        #expect(BuiltInIcons.matching("logo") == [BuiltInIcons.github])
        #expect(BuiltInIcons.matching("star").isEmpty)
    }
}
