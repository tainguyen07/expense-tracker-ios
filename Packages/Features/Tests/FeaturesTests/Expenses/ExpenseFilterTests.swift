import Domain
import Foundation
import Testing

@testable import Features

struct ExpenseFilterTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.firstWeekday = 2
        return calendar
    }

    private func day(_ text: String) throws -> CalendarDay {
        try #require(CalendarDay(text))
    }

    @Test func startsWithTheWholeCurrentMonthNewestFirst() throws {
        let query = try ExpenseFilter().query(today: day("2026-12-22"), calendar: calendar)

        #expect(try query == ExpenseQuery(days: day("2026-12-01")...day("2026-12-31")))
    }

    @Test func aWeekStartsWhereTheCalendarSaysAndMayCrossTwoYears() throws {
        var sundayFirst = calendar
        sundayFirst.firstWeekday = 1
        let filter = ExpenseFilter(period: .week)

        #expect(
            try filter.query(today: day("2027-01-01"), calendar: calendar).days
                == day("2026-12-28")...day("2027-01-03"))
        #expect(
            try filter.query(today: day("2027-01-01"), calendar: sundayFirst).days
                == day("2026-12-27")...day("2027-01-02"))
    }

    @Test func aMonthStartsOnTheRightDayInATimeZoneFarFromGMT() throws {
        var kiritimati = calendar
        kiritimati.timeZone = try #require(TimeZone(identifier: "Pacific/Kiritimati"))

        #expect(
            try ExpenseFilter().query(today: day("2026-12-01"), calendar: kiritimati).days
                == day("2026-12-01")...day("2026-12-31"))
    }

    @Test func allTimeHasNoDaysAndCustomKeepsItsOwn() throws {
        let days = try day("2026-11-05")...day("2026-11-09")

        #expect(ExpenseFilter(period: .all).query(today: .tuesday).days == nil)
        #expect(ExpenseFilter(period: .custom(days)).query(today: .tuesday).days == days)
    }

    @Test func countsEveryChangeForTheBadge() {
        var filter = ExpenseFilter()
        #expect(filter.changeCount == 0)

        filter.toggle(ExpenseCategory.food.id)
        filter.toggle(ExpenseCategory.utilities.id)
        filter.order = .highestAmount
        #expect(filter.changeCount == 3)

        filter.period = .week
        #expect(filter.changeCount == 4)
    }

    @Test func onlyADateOrderHasASectionForEachDay() {
        #expect(ExpenseOrder.allCases.filter(\.isByDay) == [.newestFirst, .oldestFirst])
    }

    @Test func choosingACategoryAgainRemovesIt() {
        var filter = ExpenseFilter()

        filter.toggle(ExpenseCategory.food.id)
        #expect(filter.categories == [ExpenseCategory.food.id])

        filter.toggle(ExpenseCategory.food.id)
        #expect(filter == ExpenseFilter())
    }

    @Test func movingOneEndOfACustomPeriodPastTheOtherMovesBoth() throws {
        let days = try day("2026-11-05")...day("2026-11-09")
        let later = try day("2026-11-20")
        let earlier = try day("2026-11-01")

        #expect(days.starting(on: earlier) == earlier...days.upperBound)
        #expect(days.starting(on: later) == later...later)
        #expect(days.ending(on: later) == days.lowerBound...later)
        #expect(days.ending(on: earlier) == earlier...earlier)
    }

    @Test func namesThePeriodItShows() throws {
        let english = Locale(identifier: "en_US")
        let month = try day("2026-12-01")...day("2026-12-31")
        let week = try day("2026-12-28")...day("2027-01-03")

        #expect(ExpenseFilter().title(of: month, locale: english) == "December 2026")
        #expect(ExpenseFilter(period: .all).title(of: nil, locale: english) == "All expenses")
        let title = ExpenseFilter(period: .week).title(of: week, locale: english)
        #expect(title.contains("Dec 28, 2026"))
        #expect(title.contains("Jan 3, 2027"))
        let oneDay = try ExpenseFilter(period: .custom(week)).title(
            of: day("2026-12-22")...day("2026-12-22"), locale: english)
        #expect(oneDay == "Dec 22, 2026")
    }

    @Test(arguments: [
        (ExpenseFilter(period: .all), "No expenses yet"),
        (ExpenseFilter(), "No expenses this month"),
        (ExpenseFilter(order: .highestAmount), "No expenses this month"),
        (ExpenseFilter(period: .week), "No matching expenses"),
        (ExpenseFilter(period: .all, categories: [ExpenseCategory.food.id]), "No matching expenses"),
    ])
    func explainsAnEmptyList(filter: ExpenseFilter, title: String) {
        #expect(String(localized: filter.emptyTitle) == title)
        #expect(filter.showsEverything == (title == "No expenses yet"))
    }
}
