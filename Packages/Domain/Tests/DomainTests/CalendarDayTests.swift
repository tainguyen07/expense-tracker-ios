import Domain
import Foundation
import Testing

struct CalendarDayTests {
    @Test(arguments: ["2026-12-22", "2024-02-29", "1969-12-31", "0001-01-01"])
    func readsAndWritesTheSameText(text: String) throws {
        #expect(try #require(CalendarDay(text)).description == text)
    }

    @Test(arguments: [
        "", "2026-02-30", "2025-02-29", "2026-13-01", "2026-1-1", "22/12/2026", "2026-12-22T10:00:00Z",
    ])
    func rejectsTextThatIsNotADay(text: String) {
        #expect(CalendarDay(text) == nil)
    }

    @Test func dependsOnWhereTheUserIs() throws {
        let instant = try Date("2026-12-21T18:00:00Z", strategy: .iso8601)
        let hoChiMinhCity = try #require(TimeZone(identifier: "Asia/Ho_Chi_Minh"))
        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))

        #expect(CalendarDay(instant, in: hoChiMinhCity).description == "2026-12-22")
        #expect(CalendarDay(instant, in: losAngeles).description == "2026-12-21")
    }

    @Test func countsDaysAcrossAYear() throws {
        let newYear = try #require(CalendarDay("2027-01-01"))
        let newYearsEve = try #require(CalendarDay("2026-12-31"))

        #expect(newYear.advanced(by: -1) == newYearsEve)
        #expect(newYearsEve < newYear)
    }

    @Test(arguments: ["Asia/Ho_Chi_Minh", "America/Los_Angeles", "Pacific/Kiritimati", "Africa/Cairo"])
    func isTheSameDayAtNoonEverywhere(identifier: String) throws {
        let timeZone = try #require(TimeZone(identifier: identifier))
        let dayWithoutMidnightInCairo = try #require(CalendarDay("2026-04-24"))

        let noon = dayWithoutMidnightInCairo.noon(in: timeZone)

        #expect(CalendarDay(noon, in: timeZone) == dayWithoutMidnightInCairo)
    }
}
