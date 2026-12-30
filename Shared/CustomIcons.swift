import SwiftUI
import UIKit

/// Icons the user added from Photos or Files. Stored as PNG files in the App Group (folder
/// "icons"), so the widget can draw them too. A habit refers to one by the icon name
/// "custom:<UUID>"; catalog icons keep their SF Symbol names.
enum CustomIcons {
    static let prefix = "custom:"
    /// Longest side in pixels; enough for the largest badge on a widget, small enough for
    /// the widget's memory limit.
    static let maxPixelSide: CGFloat = 256

    static func isCustom(_ name: String) -> Bool { name.hasPrefix(prefix) }

    /// At 100 %, a catalog symbol's square takes 0.42 × 1.2 = 50.4 % of the shape's width;
    /// own pictures take 85 % (0.29.1), this much more.
    static let pictureBoost = 0.85 / (0.42 * 1.2)

    static var defaultFolder: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent("icons", isDirectory: true)
    }

    static func fileURL(for name: String, in folder: URL = defaultFolder) -> URL? {
        guard isCustom(name) else { return nil }
        let id = name.dropFirst(prefix.count)
        guard UUID(uuidString: String(id)) != nil else { return nil }
        return folder.appendingPathComponent("\(id).png")
    }

    private static let cache = NSCache<NSString, UIImage>()

    /// The picture for `name`, or `nil` if it isn't a custom icon or was deleted.
    static func image(named name: String, in folder: URL = defaultFolder) -> UIImage? {
        guard let url = fileURL(for: name, in: folder) else { return nil }
        let key = url.path as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }

    /// All custom icons, newest first.
    static func all(in folder: URL = defaultFolder) -> [String] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.creationDateKey]
        )) ?? []
        return files
            .filter { $0.pathExtension == "png" }
            .compactMap { url -> (String, Date)? in
                let id = url.deletingPathExtension().lastPathComponent
                guard UUID(uuidString: id) != nil else { return nil }
                let date = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                return (prefix + id, date)
            }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    enum AddError: Error { case notAnImage }

    /// Saves an image (any format UIKit reads: PNG, JPEG, HEIC…) and returns its icon name.
    @discardableResult
    static func add(_ data: Data, in folder: URL = defaultFolder) throws -> String {
        guard let image = UIImage(data: data) else { throw AddError.notAnImage }
        let small = downscaled(image, maxSide: maxPixelSide)
        guard let png = small.pngData() else { throw AddError.notAnImage }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = prefix + UUID().uuidString
        try png.write(to: fileURL(for: name, in: folder)!, options: .atomic)
        return name
    }

    static func delete(_ name: String, in folder: URL = defaultFolder) {
        guard let url = fileURL(for: name, in: folder) else { return }
        cache.removeObject(forKey: url.path as NSString)
        try? FileManager.default.removeItem(at: url)
    }

    /// Scaled so the longer side is at most `maxSide` pixels (never enlarged), upright.
    static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let pixelSize = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let factor = min(1, maxSide / max(pixelSize.width, pixelSize.height, 1))
        let target = CGSize(width: max(1, (pixelSize.width * factor).rounded()),
                            height: max(1, (pixelSize.height * factor).rounded()))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}

/// Logos that come with the app (Shared/BuiltInIcons.xcassets). Drawn in the icon color, like
/// SF Symbols. A habit refers to one by "asset:<image name>".
enum BuiltInIcons {
    static let prefix = "asset:"
    static let github = prefix + "GitHubLogo"
    static let all = [github]

    static func isBuiltIn(_ name: String) -> Bool { name.hasPrefix(prefix) }

    static func assetName(_ name: String) -> String { String(name.dropFirst(prefix.count)) }

    /// Shown first in the icon list; found by searching for "github" or "logo".
    static func matching(_ query: String) -> [String] {
        let query = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return all }
        return all.filter { "\(assetName($0)) github logo".lowercased().contains(query) }
    }
}

/// A habit's icon: an SF Symbol or a built-in logo in `color`, or the user's own picture in its
/// original colors.
/// `size` is the symbol's point size; a picture gets a square of about the same visual size.
struct EntryIconImage: View {
    let name: String
    let size: CGFloat
    var color: Color = .primary
    var weight: Font.Weight = .semibold

    var body: some View {
        if BuiltInIcons.isBuiltIn(name) {
            Image(BuiltInIcons.assetName(name))
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: size * 1.2, height: size * 1.2)
                .foregroundStyle(color)
                .accessibilityLabel("Logo")
        } else if CustomIcons.isCustom(name) {
            if let image = CustomIcons.image(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 1.2, height: size * 1.2)
                    .accessibilityLabel("Your icon")
            } else {
                // The picture was deleted.
                Image(systemName: "questionmark.square.dashed")
                    .font(.system(size: size, weight: weight))
                    .foregroundStyle(color)
            }
        } else {
            Image(systemName: name)
                .font(.system(size: size, weight: weight))
                .foregroundStyle(color)
        }
    }
}
