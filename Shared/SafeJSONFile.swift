import Foundation

/// Reads and writes JSON files that hold data the user can't get back (widget designs, habit
/// statuses), so that a file that can't be read is never silently replaced by an empty one.
enum SafeJSONFile {
    /// The version before the last save, used when the file itself is damaged.
    static func backupURL(for url: URL) -> URL { url.appendingPathExtension("backup") }
    /// A damaged file, kept before it is overwritten.
    static func damagedURL(for url: URL) -> URL { url.appendingPathExtension("damaged") }

    /// The file's content. `empty` if there is no file yet; the backup if the file is damaged.
    /// Throws if the file exists but can't be read right now (e.g. the iPhone is still locked
    /// after a restart), so callers don't mistake that for "nothing saved".
    static func read<Value: Decodable>(from url: URL, empty: Value) throws -> Value {
        guard FileManager.default.fileExists(atPath: url.path) else { return empty }
        let data = try Data(contentsOf: url)
        if let value = try? JSONDecoder().decode(Value.self, from: data) { return value }
        guard let backup = try? Data(contentsOf: backupURL(for: url)) else { return empty }
        return (try? JSONDecoder().decode(Value.self, from: backup)) ?? empty
    }

    /// Saves `value` and keeps the previous version. Throws without changing anything if a file
    /// exists but can't be read right now.
    static func write<Value: Codable>(_ value: Value, to url: URL) throws {
        let data = try JSONEncoder().encode(value)
        if FileManager.default.fileExists(atPath: url.path) {
            let previous = try Data(contentsOf: url)
            let isIntact = (try? JSONDecoder().decode(Value.self, from: previous)) != nil
            let copy = isIntact ? backupURL(for: url) : damagedURL(for: url)
            try? previous.write(to: copy, options: .atomic)
        }
        try data.write(to: url, options: .atomic)
    }
}
