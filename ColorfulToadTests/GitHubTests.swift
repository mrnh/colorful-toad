import Foundation
import Testing
@testable import ColorfulToad

/// The GitHub component: reading the contribution calendar and deciding done/open.
struct GitHubTests {
    /// Shortened from the calendar page (https://github.com/users/<name>/contributions).
    let sampleHTML = """
    <table><tbody><tr>
    <td tabindex="0" data-ix="0" aria-selected="false" style="width: 10px" data-date="2026-12-21" id="contribution-day-component-1-51" data-level="0" role="gridcell" class="ContributionCalendar-day"></td>
    <td tabindex="0" data-ix="1" data-date="2026-12-22" id="contribution-day-component-2-51" data-level="2" role="gridcell" class="ContributionCalendar-day"></td>
    <td data-level="1" data-date="2026-12-23" class="ContributionCalendar-day"></td>
    </tr></tbody></table>
    <tool-tip for="contribution-day-component-2-51">3 contributions on December 22nd.</tool-tip>
    """

    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ day: Int, hour: Int = 12) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    @Test func parsesDaysInAnyAttributeOrder() {
        let levels = GitHubContributions.parse(html: sampleHTML)
        #expect(levels == ["2026-12-21": 0, "2026-12-22": 2, "2026-12-23": 1])
        #expect(GitHubContributions.parse(html: "<html>Not found</html>").isEmpty)
    }

    @Test func doneOnlyOnDaysWithContributions() {
        let status = GitHubStatus(checkedAt: day(23), levels: GitHubContributions.parse(html: sampleHTML))
        #expect(!status.didContribute(on: day(21), calendar: utc))
        #expect(status.didContribute(on: day(22, hour: 23), calendar: utc))
        // Midnight: a new day without data is open again.
        #expect(!status.didContribute(on: day(24, hour: 0), calendar: utc))
    }

    @Test func usernames() {
        #expect(GitHubContributions.normalized(" @Octo-Cat ") == "octo-cat")
        #expect(GitHubContributions.isValid("mrnh"))
        #expect(GitHubContributions.isValid("@octo-cat"))
        #expect(!GitHubContributions.isValid("bad name"))
        #expect(!GitHubContributions.isValid("-dash"))
        #expect(!GitHubContributions.isValid("a--b"))
        #expect(!GitHubContributions.isValid(""))
        #expect(GitHubContributions.calendarURL(for: "Octo")?.absoluteString == "https://github.com/users/octo/contributions")
        #expect(GitHubContributions.calendarURL(for: "../x") == nil)
    }

    @Test func checksAgainWhenOldOrFailed() {
        let now = day(23)
        let fresh = GitHubStatus(checkedAt: now.addingTimeInterval(-600))
        #expect(!GitHubUpdater.needsUpdate(fresh, now: now, refreshMinutes: 30))
        #expect(GitHubUpdater.needsUpdate(GitHubStatus(checkedAt: now.addingTimeInterval(-1800)), now: now, refreshMinutes: 30))
        #expect(GitHubUpdater.needsUpdate(GitHubStatus(checkedAt: now, lastCheckFailed: true), now: now, refreshMinutes: 30))
        #expect(GitHubUpdater.needsUpdate(nil, now: now, refreshMinutes: 30))
    }

    @Test func failedCheckKeepsTheLastKnownDays() async {
        let known = GitHubStatus(checkedAt: day(23, hour: 8), levels: ["2026-12-23": 1])
        struct Offline: Error {}
        let result = await GitHubUpdater.update(["Me"], in: ["me": known], force: true, now: day(23),
                                                fetch: { _ in throw Offline() })
        #expect(result["me"]?.levels == ["2026-12-23": 1])
        #expect(result["me"]?.lastCheckFailed == true)
        #expect(result["me"]?.checkedAt == day(23, hour: 8))
    }

    @Test func successfulCheckStoresDaysAndTime() async {
        let result = await GitHubUpdater.update(["me"], in: [:], force: true, now: day(23),
                                                fetch: { _ in ["2026-12-23": 3, "2025-01-01": 1] })
        #expect(result["me"]?.levels == ["2026-12-23": 3]) // older than two weeks is dropped
        #expect(result["me"]?.checkedAt == day(23))
        #expect(result["me"]?.lastCheckFailed == false)
    }

    @Test func gitHubHabitIsDoneFromGitHubNotFromTaps() {
        let habit = HabitSnapshot(id: UUID(), title: "GitHub", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 2, height: 2, githubUsername: "me")
        let today = Date.now
        let key = GitHubContributions.dayKey(today)
        var components = WidgetComponents(habits: [habit.id: habit], lastDone: [habit.id: today], date: today)
        #expect(!components.isDone(habit.id)) // a tap doesn't count
        components.github = ["me": GitHubStatus(checkedAt: today, levels: [key: 1])]
        #expect(components.isDone(habit.id))
    }

    @Test func checkTimeText() {
        #expect(GitHubCheckText.text(nil as GitHubStatus?) == "Not checked yet")
        #expect(GitHubCheckText.text(GitHubStatus(lastCheckFailed: true)) == "Not reachable")
        #expect(GitHubCheckText.text(GitHubStatus(checkedAt: .now)).hasPrefix("Checked "))
        #expect(GitHubCheckText.text(GitHubStatus(checkedAt: .now, lastCheckFailed: true)).hasPrefix("Not reachable · last checked"))
    }
}
