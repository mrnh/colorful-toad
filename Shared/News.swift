import Foundation
import SwiftUI

/// The mark in front of each headline.
enum NewsBullet: String, Codable, CaseIterable, Identifiable, Sendable {
    case none, dot, dash

    var id: Self { self }

    var displayName: String {
        switch self {
        case .none: "None"
        case .dot: "•"
        case .dash: "–"
        }
    }

    /// `nil` for none.
    var symbol: String? {
        switch self {
        case .none: nil
        case .dot: "•"
        case .dash: "–"
        }
    }
}

/// Settings of a news component, besides the text style.
struct NewsOptions: Codable, Hashable, Sendable {
    static let countRange = 1...3

    /// How many top headlines are shown, one per line.
    var count = 3
    var bullet: NewsBullet = .dot
    /// Long headlines wrap onto more lines; otherwise they're cut off with "…".
    var wrapsLines = false

    init() {}

    private enum CodingKeys: String, CodingKey { case count, bullet, wrapsLines }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        count = (try? c.decodeIfPresent(Int.self, forKey: .count)) ?? 3
        bullet = (try? c.decodeIfPresent(NewsBullet.self, forKey: .bullet)) ?? .dot
        wrapsLines = (try? c.decodeIfPresent(Bool.self, forKey: .wrapsLines)) ?? false
    }

    static func decoded(from json: String) -> NewsOptions {
        guard let data = json.data(using: .utf8),
              let options = try? JSONDecoder().decode(NewsOptions.self, from: data) else { return NewsOptions() }
        return options
    }

    var json: String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

/// One headline and the article it opens.
struct NewsHeadline: Codable, Hashable, Sendable {
    var title: String
    var url: URL?
}

/// The last top stories, cached in the App Group.
struct NewsStatus: Codable, Equatable, Sendable {
    /// Last successful check; `nil` before the first one.
    var checkedAt: Date?
    /// The most recent check failed (offline, or tagesschau changed its interface).
    var lastCheckFailed = false
    /// In the editors' order: the first is the top story.
    var headlines: [NewsHeadline] = []
}

/// Reads the top stories of the tagesschau homepage (https://www.tagesschau.de/api2u/homepage/),
/// ranked by its editors. Documented by the community at https://github.com/bundesAPI/tagesschau-api:
/// private, non-commercial use only, at most 60 requests an hour.
enum TagesschauNews {
    static let homepageURL = URL(string: "https://www.tagesschau.de/api2u/homepage/")!

    enum FetchError: Error { case badResponse, noNews }

    /// `{"news": [{"title": "…", "shareURL": "https://…", "detailsweb": "…", …}], "regional": […]}`.
    /// Items without a title are skipped; the link is `shareURL`, else `detailsweb`.
    static func parse(_ data: Data) throws -> [NewsHeadline] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let news = root["news"] as? [[String: Any]] else { throw FetchError.badResponse }
        let headlines = news.compactMap { item -> NewsHeadline? in
            guard let title = (item["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !title.isEmpty else { return nil }
            let link = [item["shareURL"], item["detailsweb"]]
                .compactMap { $0 as? String }
                .compactMap(URL.init(string:))
                .first { $0.scheme == "https" }
            return NewsHeadline(title: title, url: link)
        }
        guard !headlines.isEmpty else { throw FetchError.noNews }
        return headlines
    }

    static func fetch(session: URLSession = .shared) async throws -> [NewsHeadline] {
        var request = URLRequest(url: homepageURL)
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw FetchError.badResponse }
        return try parse(data)
    }
}

enum NewsStorage {
    static let fileName = "news.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> NewsStatus {
        guard let data = try? Data(contentsOf: url) else { return NewsStatus() }
        return (try? JSONDecoder().decode(NewsStatus.self, from: data)) ?? NewsStatus()
    }

    static func save(_ status: NewsStatus, to url: URL = defaultURL) throws {
        try JSONEncoder().encode(status).write(to: url, options: .atomic)
    }
}

/// Fetches the headlines every 15 minutes at most (the app, the widget and taps share the
/// cache, which keeps well under tagesschau's 60 requests an hour).
enum NewsUpdater {
    static let refreshMinutes = 15

    static func needsUpdate(_ status: NewsStatus, now: Date) -> Bool {
        guard let checkedAt = status.checkedAt, !status.lastCheckFailed else { return true }
        return now.timeIntervalSince(checkedAt) >= TimeInterval(refreshMinutes * 60) - 60
    }

    /// Checks if due (or with `force`). On errors the last headlines stay.
    static func update(
        _ status: NewsStatus, force: Bool = false, now: Date = .now,
        fetch: () async throws -> [NewsHeadline] = { try await TagesschauNews.fetch() }
    ) async -> NewsStatus {
        guard force || needsUpdate(status, now: now) else { return status }
        var result = status
        do {
            result.headlines = Array(try await fetch().prefix(10))
            result.checkedAt = now
            result.lastCheckFailed = false
        } catch {
            result.lastCheckFailed = true
        }
        return result
    }
}

private struct OpensLinksKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// On the home screen, headlines open their article. In the app they don't (the list's
    /// widget cards are buttons themselves).
    var opensLinks: Bool {
        get { self[OpensLinksKey.self] }
        set { self[OpensLinksKey.self] = newValue }
    }
}

/// A news tile: the top headlines, one per line, nothing else. On the home screen a tap on a
/// headline opens the article (medium and large widgets; iOS opens the app for small ones).
struct NewsTileContent: View {
    let text: TextSnapshot
    @Environment(\.widgetComponents) private var components
    @Environment(\.widgetTextScale) private var textScale
    @Environment(\.opensLinks) private var opensLinks

    static let placeholder = "No headlines yet"

    var body: some View {
        let options = text.news ?? NewsOptions()
        let count = min(max(options.count, 1), 3)
        let headlines = Array(components.news.headlines.prefix(count))
        VStack(alignment: text.alignment.horizontalAlignment, spacing: 1 + text.lineSpacing * textScale) {
            if headlines.isEmpty {
                StyledText(style: style(Self.placeholder, italic: true), lineLimit: 1)
            }
            ForEach(Array(headlines.enumerated()), id: \.offset) { _, headline in
                if opensLinks, let url = headline.url {
                    Link(destination: url) { line(headline.title, options: options) }
                } else {
                    line(headline.title, options: options)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The bullet, then the headline; wrapped lines start under the headline, not the bullet.
    private func line(_ title: String, options: NewsOptions) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3 * textScale) {
            if let symbol = options.bullet.symbol {
                StyledText(style: style(symbol), lineLimit: 1)
            }
            StyledText(style: style(title), lineLimit: options.wrapsLines ? nil : 1)
        }
    }

    private func style(_ line: String, italic: Bool = false) -> TextStyle {
        var style = text.style
        style.text = line
        if italic { style.isItalic = true }
        return style
    }
}

/// Opens Apple's Calendar app. `calshow:` is not documented by Apple but widely used: the
/// number is seconds since 1 January 2001 (`timeIntervalSinceReferenceDate`), and Calendar
/// shows that day.
enum CalendarLink {
    static let scheme = "calshow"

    static func url(for date: Date) -> URL? {
        URL(string: "\(scheme):\(Int(date.timeIntervalSinceReferenceDate))")
    }
}

/// Links a widget hands to the app instead of opening them itself (so far a guess: iOS may
/// open them directly). The app passes these on to Calendar or Safari.
enum WidgetLinkForwarding {
    static func shouldForward(_ url: URL) -> Bool {
        url.scheme == CalendarLink.scheme || url.scheme == "https"
    }
}
