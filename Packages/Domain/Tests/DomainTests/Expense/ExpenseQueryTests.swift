import Domain
import Foundation
import Testing

struct ExpenseQueryTests {
    private let lunch: Expense
    private let monday: CalendarDay
    private let tuesday: CalendarDay

    init() throws {
        monday = try #require(CalendarDay("2026-12-21"))
        tuesday = try #require(CalendarDay("2026-12-22"))
        lunch = try Expense(
            id: UUID(), title: "Lunch", amount: Money(minorUnits: 85_000), category: .food, day: tuesday,
            location: "", notes: "")
    }

    @Test func anEmptyQueryMatchesEveryExpense() {
        #expect(ExpenseQuery().matches(lunch))
    }

    @Test func matchesTheFirstAndLastDay() {
        #expect(ExpenseQuery(days: monday...tuesday).matches(lunch))
        #expect(ExpenseQuery(days: tuesday...tuesday).matches(lunch))
        #expect(!ExpenseQuery(days: monday...monday).matches(lunch))
    }

    @Test func matchesAnyChosenCategory() {
        let food = ExpenseCategory.food.id
        let health = ExpenseCategory.health.id

        #expect(ExpenseQuery(categories: [food, health]).matches(lunch))
        #expect(!ExpenseQuery(categories: [health]).matches(lunch))
        #expect(!ExpenseQuery(days: monday...monday, categories: [food]).matches(lunch))
    }
}
