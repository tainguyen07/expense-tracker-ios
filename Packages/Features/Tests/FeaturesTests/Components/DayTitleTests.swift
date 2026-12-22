import Domain
import Testing

@testable import Features

struct DayTitleTests {
    @Test func namesTodayAndYesterday() {
        #expect(CalendarDay.tuesday.title(today: .tuesday) == "Today")
        #expect(CalendarDay.monday.title(today: .tuesday) == "Yesterday")
    }

    @Test func showsTheYearOnlyWhenItIsAnotherOne() throws {
        let january = try #require(CalendarDay("2027-01-02"))
        let december = try #require(CalendarDay("2026-12-20"))

        #expect(!december.title(today: .tuesday).contains("2026"))
        #expect(december.title(today: january).contains("2026"))
    }

    @Test func theShortTitleLeavesOutTheWeekday() throws {
        let december = try #require(CalendarDay("2026-12-20"))
        let january = try #require(CalendarDay("2027-01-02"))

        #expect(CalendarDay.tuesday.shortTitle(today: .tuesday) == "Today")
        #expect(december.shortTitle(today: .tuesday).contains("20"))
        #expect(!december.shortTitle(today: .tuesday).contains("2026"))
        #expect(december.shortTitle(today: january).contains("2026"))
    }
}
