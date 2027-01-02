import Foundation
import Testing
@testable import ColorfulToad

/// The news component: reading the tagesschau homepage, caching and refreshing.
struct NewsTests {
    /// Shortened answer of https://www.tagesschau.de/api2u/homepage/.
    let homepage = Data("""
    {"news":[
      {"title":"Erste Meldung","topline":"Thema","shareURL":"https://www.tagesschau.de/a-100.html","detailsweb":"https://www.tagesschau.de/a-100.html"},
      {"title":"  ","shareURL":"https://www.tagesschau.de/leer.html"},
      {"title":"Zweite Meldung","detailsweb":"https://www.tagesschau.de/b-200.html"},
      {"title":"Dritte Meldung"}
    ],"regional":[{"title":"Regional"}]}
    """.utf8)

    private func snapshot(kind: TextKind, news: NewsOptions? = nil) -> TextSnapshot {
        TextSnapshot(
            id: UUID(), name: "News", text: "", width: 20, height: 3, font: .standard, textSize: 12,
            colorHex: "", isBold: false, isItalic: false, alignment: .leading, kind: kind, news: news
        )
    }

    @Test func parsesHeadlinesInOrder() throws {
        let headlines = try TagesschauNews.parse(homepage)
        #expect(headlines.map(\.title) == ["Erste Meldung", "Zweite Meldung", "Dritte Meldung"])
        #expect(headlines[0].url == URL(string: "https://www.tagesschau.de/a-100.html"))
        // Without a share link the web link is used; without both there's none.
        #expect(headlines[1].url == URL(string: "https://www.tagesschau.de/b-200.html"))
        #expect(headlines[2].url == nil)
    }

    @Test func rejectsUnexpectedAnswers() {
        #expect(throws: (any Error).self) { try TagesschauNews.parse(Data("{}".utf8)) }
        #expect(throws: (any Error).self) { try TagesschauNews.parse(Data(#"{"news":[]}"#.utf8)) }
        #expect(throws: (any Error).self) { try TagesschauNews.parse(Data("not json".utf8)) }
    }

    @Test func refreshesEvery15Minutes() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        #expect(NewsUpdater.needsUpdate(NewsStatus(), now: now))
        let fresh = NewsStatus(checkedAt: now.addingTimeInterval(-5 * 60))
        #expect(!NewsUpdater.needsUpdate(fresh, now: now))
        let old = NewsStatus(checkedAt: now.addingTimeInterval(-15 * 60))
        #expect(NewsUpdater.needsUpdate(old, now: now))
        let failed = NewsStatus(checkedAt: now.addingTimeInterval(-60), lastCheckFailed: true)
        #expect(NewsUpdater.needsUpdate(failed, now: now))
    }

    @Test func keepsHeadlinesWhenTheCheckFails() async {
        let now = Date(timeIntervalSince1970: 1_000_000)
        let cached = NewsStatus(checkedAt: now.addingTimeInterval(-3600), headlines: [NewsHeadline(title: "Alt")])
        let failed = await NewsUpdater.update(cached, now: now) { throw URLError(.notConnectedToInternet) }
        #expect(failed.headlines.map(\.title) == ["Alt"])
        #expect(failed.lastCheckFailed)
        #expect(failed.checkedAt == cached.checkedAt)

        let updated = await NewsUpdater.update(failed, now: now) { [NewsHeadline(title: "Neu")] }
        #expect(updated.headlines.map(\.title) == ["Neu"])
        #expect(!updated.lastCheckFailed)
        #expect(updated.checkedAt == now)
    }

    @Test func storesTheStatus() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("news-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let status = NewsStatus(checkedAt: Date(timeIntervalSince1970: 1_000), headlines: [
            NewsHeadline(title: "Eins", url: URL(string: "https://www.tagesschau.de/1.html"))
        ])
        try NewsStorage.save(status, to: url)
        #expect(NewsStorage.load(from: url) == status)
    }

    @Test func optionsDefaultToThreeHeadlines() throws {
        #expect(NewsOptions.decoded(from: "").count == 3)
        #expect(NewsOptions.decoded(from: "{}").count == 3)
        // 0.37 options had only a count: dot bullet, cut off.
        let old = NewsOptions.decoded(from: #"{"count":2}"#)
        #expect(old.count == 2 && old.bullet == .dot && !old.wrapsLines)
        var options = NewsOptions()
        options.count = 1
        options.bullet = .dash
        options.wrapsLines = true
        #expect(NewsOptions.decoded(from: options.json) == options)
        #expect(NewsBullet.none.symbol == nil)
    }

    @Test func snapshotKeepsNewsOptions() throws {
        var options = NewsOptions()
        options.count = 2
        let newsSnapshot = snapshot(kind: .news, news: options)
        let decoded = try JSONDecoder().decode(TextSnapshot.self, from: JSONEncoder().encode(newsSnapshot))
        #expect(decoded.kind == .news)
        #expect(decoded.news?.count == 2)
        #expect(decoded.kind.isIntelligent)
        // Older snapshots have no news options.
        let old = try JSONDecoder().decode(TextSnapshot.self, from: JSONEncoder().encode(snapshot(kind: .text)))
        #expect(old.news == nil)
    }
}

/// The calendar tile's link to Apple's Calendar (0.42.0).
struct CalendarLinkTests {
    @Test func linkUsesSecondsSince2001() {
        let date = Date(timeIntervalSinceReferenceDate: 820_000_000.7)
        #expect(CalendarLink.url(for: date)?.absoluteString == "calshow:820000000")
        #expect(WidgetLinkForwarding.shouldForward(CalendarLink.url(for: date)!))
        #expect(WidgetLinkForwarding.shouldForward(URL(string: "https://www.tagesschau.de/a.html")!))
        #expect(!WidgetLinkForwarding.shouldForward(URL(string: "colorfultoad://x")!))
    }
}
