import Foundation
import Testing
@testable import ColorfulToad

/// The Duolingo component: reading the streak and deciding done/open.
struct DuolingoTests {
    /// Shortened answer of https://www.duolingo.com/2017-06-30/users?username=<name>.
    let practiced = Data("""
    {"users":[{"username":"Me","streak":12,"totalXp":5000,
    "streakData":{"currentStreak":{"startDate":"2026-12-13","endDate":"2026-12-24","length":12,"lastExtendedDate":"2026-12-24"},
    "previousStreak":null}}]}
    """.utf8)
    let noStreak = Data(#"{"users":[{"username":"Me","streak":0,"streakData":{"currentStreak":null}}]}"#.utf8)

    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ day: Int, hour: Int = 12) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    @Test func parsesTheCurrentStreak() throws {
        let streak = try DuolingoStreak.parse(json: practiced)
        #expect(streak == DuolingoStreak.Streak(lastPracticeDay: "2026-12-24", length: 12))
        #expect(try DuolingoStreak.parse(json: noStreak) == DuolingoStreak.Streak(lastPracticeDay: nil, length: 0))
        // Only an end date is enough.
        let endOnly = Data(#"{"users":[{"streakData":{"currentStreak":{"endDate":"2026-12-23","length":3}}}]}"#.utf8)
        #expect(try DuolingoStreak.parse(json: endOnly) == DuolingoStreak.Streak(lastPracticeDay: "2026-12-23", length: 3))
    }

    @Test func unknownUserAndBrokenAnswersFail() {
        #expect(throws: DuolingoStreak.FetchError.unknownUser) { try DuolingoStreak.parse(json: Data(#"{"users":[]}"#.utf8)) }
        #expect(throws: DuolingoStreak.FetchError.badResponse) { try DuolingoStreak.parse(json: Data("{}".utf8)) }
        #expect(throws: DuolingoStreak.FetchError.badResponse) { try DuolingoStreak.parse(json: Data("<html>".utf8)) }
    }

    @Test func doneOnlyOnTheDayTheStreakWasExtended() {
        let status = DuolingoStatus(checkedAt: day(24), lastPracticeDay: "2026-12-24", streak: 12)
        #expect(status.didPractice(on: day(24, hour: 23), calendar: utc))
        #expect(!status.didPractice(on: day(23), calendar: utc))
        // Midnight: open again until Duolingo reports the new day.
        #expect(!status.didPractice(on: day(25, hour: 0), calendar: utc))
        #expect(!DuolingoStatus(checkedAt: day(24)).didPractice(on: day(24), calendar: utc))
    }

    @Test func usernames() {
        #expect(DuolingoStreak.normalized(" @Some_User ") == "Some_User")
        #expect(DuolingoStreak.key("@Some_User") == "some_user")
        #expect(DuolingoStreak.isValid("Some_User.2"))
        #expect(!DuolingoStreak.isValid("bad name"))
        #expect(!DuolingoStreak.isValid("a/b"))
        #expect(!DuolingoStreak.isValid(""))
        #expect(DuolingoStreak.profileURL(for: "@Me")?.absoluteString == "https://www.duolingo.com/2017-06-30/users?username=Me")
        #expect(DuolingoStreak.profileURL(for: "a&b") == nil)
    }

    @Test func failedCheckKeepsTheLastKnownStreak() async {
        let known = DuolingoStatus(checkedAt: day(24, hour: 8), lastPracticeDay: "2026-12-24", streak: 12)
        struct Offline: Error {}
        let result = await DuolingoUpdater.update(["Me"], in: ["me": known], force: true, now: day(24),
                                                  fetch: { _ in throw Offline() })
        #expect(result["me"]?.lastPracticeDay == "2026-12-24")
        #expect(result["me"]?.streak == 12)
        #expect(result["me"]?.lastCheckFailed == true)
        #expect(result["me"]?.checkedAt == day(24, hour: 8))
    }

    @Test func successfulCheckStoresStreakAndTime() async {
        var asked: [String] = []
        let result = await DuolingoUpdater.update(["Me", "@me"], in: [:], force: true, now: day(24), fetch: { name in
            asked.append(name)
            return DuolingoStreak.Streak(lastPracticeDay: "2026-12-24", length: 5)
        })
        #expect(asked == ["Me"]) // the same user once
        #expect(result["me"] == DuolingoStatus(checkedAt: day(24), lastPracticeDay: "2026-12-24", streak: 5))
    }

    @Test func duolingoHabitIsDoneFromDuolingoNotFromTaps() {
        let habit = HabitSnapshot(id: UUID(), title: "Duolingo", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 2, height: 2, duolingoUsername: "Me")
        #expect(habit.isOnline && habit.isDuolingo && !habit.isGitHub)
        let today = Date.now
        var components = WidgetComponents(habits: [habit.id: habit], lastDone: [habit.id: today], date: today)
        #expect(!components.isDone(habit.id)) // a tap doesn't count
        components.duolingo = ["me": DuolingoStatus(checkedAt: today, lastPracticeDay: GitHubContributions.dayKey(today), streak: 1)]
        #expect(components.isDone(habit.id))
    }

    @Test func usernameSurvivesTheAppGroupFile() throws {
        let habit = HabitSnapshot(id: UUID(), title: "Duolingo", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 2, height: 2, duolingoUsername: "Me")
        let decoded = try JSONDecoder().decode(HabitSnapshot.self, from: JSONEncoder().encode(habit))
        #expect(decoded.duolingoUsername == "Me")
    }

    @Test func listEntryResetsDailyAtMidnight() {
        let entry = ListEntry(title: "Duolingo", sortIndex: 0)
        entry.duolingoUsername = "Me"
        entry.resetMinutes = 300
        #expect(entry.onlineService == .duolingo)
        #expect(entry.snapshot.resetMinutes == 0)
        #expect(entry.snapshot.duolingoUsername == "Me")
        #expect(entry.snapshot.githubUsername == nil)
    }
}
