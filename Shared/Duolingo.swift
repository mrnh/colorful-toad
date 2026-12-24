import Foundation

/// The services whose habits check themselves online instead of being tapped.
enum OnlineService: String, CaseIterable, Sendable {
    case github, duolingo

    var name: String {
        switch self {
        case .github: "GitHub"
        case .duolingo: "Duolingo"
        }
    }
}

/// What the app knows about one Duolingo user's streak, cached in the App Group.
struct DuolingoStatus: Codable, Equatable, Sendable {
    /// Last successful check; `nil` before the first one.
    var checkedAt: Date?
    /// The most recent check failed (offline, unknown user, Duolingo changed its interface).
    var lastCheckFailed = false
    /// The last day the streak was extended ("yyyy-MM-dd"); `nil` without a running streak.
    var lastPracticeDay: String?
    /// Length of the current streak in days.
    var streak = 0

    /// Done if the streak was extended on `date`'s day.
    func didPractice(on date: Date, calendar: Calendar = .current) -> Bool {
        lastPracticeDay == GitHubContributions.dayKey(date, calendar: calendar)
    }
}

/// Reads a user's streak from Duolingo's unofficial, undocumented user interface (the one its
/// website uses). It answers without a login for public profiles but may change without notice.
enum DuolingoStreak {
    /// "@Some_User " → "Some_User" (Duolingo usernames keep their case).
    static func normalized(_ username: String) -> String {
        var name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        while name.hasPrefix("@") { name.removeFirst() }
        return name
    }

    /// Cache key: the same user however it was typed.
    static func key(_ username: String) -> String { normalized(username).lowercased() }

    /// Letters, digits, "_", "-" and ".", at most 64 characters.
    static func isValid(_ username: String) -> Bool {
        let name = normalized(username)
        guard !name.isEmpty, name.count <= 64 else { return false }
        return name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "_-.".contains($0)) }
    }

    static func profileURL(for username: String) -> URL? {
        guard isValid(username) else { return nil }
        var components = URLComponents(string: "https://www.duolingo.com/2017-06-30/users")
        // No `fields` filter: Duolingo answers it with an empty object.
        components?.queryItems = [URLQueryItem(name: "username", value: normalized(username))]
        return components?.url
    }

    struct Streak: Equatable {
        var lastPracticeDay: String?
        var length: Int
    }

    enum FetchError: Error { case invalidUsername, badResponse, unknownUser }

    /// `{"users": [{"streak": 12, "streakData": {"currentStreak": {"endDate": "2026-12-24", …}}}]}`.
    /// No current streak (`null`) means not practiced today.
    static func parse(json data: Data) throws -> Streak {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let users = root["users"] as? [[String: Any]] else { throw FetchError.badResponse }
        guard let user = users.first else { throw FetchError.unknownUser }
        let current = (user["streakData"] as? [String: Any])?["currentStreak"] as? [String: Any]
        let day = [current?["lastExtendedDate"], current?["endDate"]]
            .compactMap { $0 as? String }
            .map { String($0.prefix(10)) }
            .filter { $0.count == 10 }
            .max()
        let length = (current?["length"] as? Int) ?? (user["streak"] as? Int) ?? 0
        return Streak(lastPracticeDay: day, length: current == nil ? 0 : length)
    }

    static func fetch(username: String, session: URLSession = .shared) async throws -> Streak {
        guard let url = profileURL(for: username) else { throw FetchError.invalidUsername }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw FetchError.badResponse }
        return try parse(json: data)
    }
}

/// The cached statuses, by `DuolingoStreak.key`, as one JSON file in the App Group.
enum DuolingoStatusStorage {
    static let fileName = "duolingo-status.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [String: DuolingoStatus] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: DuolingoStatus].self, from: data)) ?? [:]
    }

    static func save(_ statuses: [String: DuolingoStatus], to url: URL = defaultURL) throws {
        try JSONEncoder().encode(statuses).write(to: url, options: .atomic)
    }
}

/// Decides which users to check again and does it, like `GitHubUpdater`.
enum DuolingoUpdater {
    static func needsUpdate(_ status: DuolingoStatus?, now: Date, refreshMinutes: Int) -> Bool {
        guard let status, let checkedAt = status.checkedAt, !status.lastCheckFailed else { return true }
        return now.timeIntervalSince(checkedAt) >= TimeInterval(refreshMinutes * 60) - 60
    }

    /// Checks what's due (everything with `force`). On errors the last known streak stays.
    static func update(
        _ usernames: [String], in cache: [String: DuolingoStatus], force: Bool = false, now: Date = .now,
        fetch: (String) async throws -> DuolingoStreak.Streak = { try await DuolingoStreak.fetch(username: $0) }
    ) async -> [String: DuolingoStatus] {
        var result = cache
        let minutes = WeatherSettings.refreshMinutes()
        var seen = Set<String>()
        for username in usernames.map(DuolingoStreak.normalized) where !username.isEmpty {
            let key = DuolingoStreak.key(username)
            guard seen.insert(key).inserted else { continue }
            guard force || needsUpdate(cache[key], now: now, refreshMinutes: minutes) else { continue }
            var status = cache[key] ?? DuolingoStatus()
            do {
                let streak = try await fetch(username)
                status.lastPracticeDay = streak.lastPracticeDay
                status.streak = streak.length
                status.checkedAt = now
                status.lastCheckFailed = false
            } catch {
                status.lastCheckFailed = true
            }
            result[key] = status
        }
        return result
    }

    /// One check right now, saved to the App Group (a tap on the home screen).
    static func checkNow(_ username: String) async {
        let updated = await update([username], in: DuolingoStatusStorage.load(), force: true)
        try? DuolingoStatusStorage.save(updated)
    }
}

extension OnlineService: Identifiable {
    var id: String { rawValue }
}
