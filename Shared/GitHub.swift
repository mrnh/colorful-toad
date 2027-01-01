import Foundation

/// What the app knows about one GitHub user's contributions, cached in the App Group.
struct GitHubStatus: Codable, Equatable, Sendable {
    /// Last successful check; `nil` before the first one.
    var checkedAt: Date?
    /// The most recent check failed (offline, unknown user, GitHub changed its page).
    var lastCheckFailed = false
    /// Contribution level per day ("yyyy-MM-dd" → 0…4, 0 = none), the last year (two weeks before 0.41.0).
    var levels: [String: Int] = [:]

    /// Done if GitHub's calendar shows a contribution on `date`'s day.
    func didContribute(on date: Date, calendar: Calendar = .current) -> Bool {
        (levels[GitHubContributions.dayKey(date, calendar: calendar)] ?? 0) > 0
    }
}

/// Reads the public contribution calendar that every GitHub profile shows (the same data as
/// the green squares). It is a web page, not an official API, so it may change without notice.
enum GitHubContributions {
    /// "@Octo-Cat " → "octo-cat".
    static func normalized(_ username: String) -> String {
        var name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        while name.hasPrefix("@") { name.removeFirst() }
        return name.lowercased()
    }

    /// GitHub usernames: letters, digits and single hyphens, at most 39 characters.
    static func isValid(_ username: String) -> Bool {
        let name = normalized(username)
        guard !name.isEmpty, name.count <= 39, !name.hasPrefix("-"), !name.hasSuffix("-"), !name.contains("--") else { return false }
        return name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
    }

    static func calendarURL(for username: String) -> URL? {
        guard isValid(username) else { return nil }
        return URL(string: "https://github.com/users/\(normalized(username))/contributions")
    }

    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Day → level from the calendar's HTML: every day is a tag with `data-date` and `data-level`.
    static func parse(html: String) -> [String: Int] {
        guard let tagPattern = try? NSRegularExpression(pattern: #"<[^>]*\bdata-date="(\d{4}-\d{2}-\d{2})"[^>]*>"#),
              let levelPattern = try? NSRegularExpression(pattern: #"\bdata-level="(\d+)""#) else { return [:] }
        var levels: [String: Int] = [:]
        let range = NSRange(html.startIndex..., in: html)
        for match in tagPattern.matches(in: html, range: range) {
            guard let tagRange = Range(match.range, in: html), let dateRange = Range(match.range(at: 1), in: html) else { continue }
            let tag = String(html[tagRange])
            let tagNSRange = NSRange(tag.startIndex..., in: tag)
            guard let levelMatch = levelPattern.firstMatch(in: tag, range: tagNSRange),
                  let levelRange = Range(levelMatch.range(at: 1), in: tag),
                  let level = Int(tag[levelRange]) else { continue }
            levels[String(html[dateRange])] = level
        }
        return levels
    }

    enum FetchError: Error { case invalidUsername, badResponse, noCalendar }

    static func fetch(username: String, session: URLSession = .shared) async throws -> [String: Int] {
        guard let url = calendarURL(for: username) else { throw FetchError.invalidUsername }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw FetchError.badResponse }
        let levels = parse(html: String(decoding: data, as: UTF8.self))
        guard !levels.isEmpty else { throw FetchError.noCalendar }
        return levels
    }

    /// Days kept: a year, for the streak (the profile page shows about a year).
    static let keptDays = 370

    /// Only the last `days` days are kept.
    static func recent(_ levels: [String: Int], days: Int = keptDays, now: Date = .now, calendar: Calendar = .current) -> [String: Int] {
        guard let start = calendar.date(byAdding: .day, value: -days, to: now) else { return levels }
        let first = dayKey(start, calendar: calendar)
        return levels.filter { $0.key >= first }
    }
}

/// The cached statuses, by normalized username, as one JSON file in the App Group.
enum GitHubStatusStorage {
    static let fileName = "github-status.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [String: GitHubStatus] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: GitHubStatus].self, from: data)) ?? [:]
    }

    static func save(_ statuses: [String: GitHubStatus], to url: URL = defaultURL) throws {
        try JSONEncoder().encode(statuses).write(to: url, options: .atomic)
    }
}

/// Decides which users to check again and does it. Used by the app, the widget and a tap on
/// a GitHub habit on the home screen.
enum GitHubUpdater {
    /// Checked too long ago (the refresh interval in Settings), failed last time, or never.
    static func needsUpdate(_ status: GitHubStatus?, now: Date, refreshMinutes: Int) -> Bool {
        guard let status, let checkedAt = status.checkedAt, !status.lastCheckFailed else { return true }
        return now.timeIntervalSince(checkedAt) >= TimeInterval(refreshMinutes * 60) - 60
    }

    /// Checks what's due (everything with `force`). On errors the last known days stay.
    static func update(
        _ usernames: [String], in cache: [String: GitHubStatus], force: Bool = false, now: Date = .now,
        fetch: (String) async throws -> [String: Int] = { try await GitHubContributions.fetch(username: $0) }
    ) async -> [String: GitHubStatus] {
        var result = cache
        let minutes = WeatherSettings.refreshMinutes()
        for name in Set(usernames.map(GitHubContributions.normalized)) where !name.isEmpty {
            guard force || needsUpdate(cache[name], now: now, refreshMinutes: minutes) else { continue }
            var status = cache[name] ?? GitHubStatus()
            do {
                let levels = try await fetch(name)
                status.levels = GitHubContributions.recent(status.levels.merging(levels) { _, new in new }, now: now)
                status.checkedAt = now
                status.lastCheckFailed = false
            } catch {
                status.lastCheckFailed = true
            }
            result[name] = status
        }
        return result
    }

    /// One check right now, saved to the App Group (a tap on the home screen).
    static func checkNow(_ username: String) async {
        let updated = await update([username], in: GitHubStatusStorage.load(), force: true)
        try? GitHubStatusStorage.save(updated)
    }
}

/// "Checked 14:32", "Not reachable · last checked 14:32" or "Not checked yet".
enum GitHubCheckText {
    static func text(_ status: GitHubStatus?, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let status else { return "Not checked yet" }
        return text(checkedAt: status.checkedAt, failed: status.lastCheckFailed, now: now, calendar: calendar)
    }

    static func text(_ status: DuolingoStatus?, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let status else { return "Not checked yet" }
        return text(checkedAt: status.checkedAt, failed: status.lastCheckFailed, now: now, calendar: calendar)
    }

    static func text(checkedAt: Date?, failed: Bool, now: Date = .now, calendar: Calendar = .current) -> String {
        let time = checkedAt.map { checked in
            calendar.isDate(checked, inSameDayAs: now)
                ? checked.formatted(date: .omitted, time: .shortened)
                : checked.formatted(date: .abbreviated, time: .shortened)
        }
        switch (failed, time) {
        case (false, let time?): return "Checked \(time)"
        case (true, let time?): return "Not reachable · last checked \(time)"
        case (true, nil): return "Not reachable"
        case (false, nil): return "Not checked yet"
        }
    }
}
